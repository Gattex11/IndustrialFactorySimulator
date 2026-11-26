extends Node3D
## Escena demo: cinta transportadora conectada al PLC (01_start_stop).
## Toda la geometría se crea con primitivas (sin assets externos).
## La cinta SOLO se mueve si el PLC informa motor = true.

const BELT_LENGTH := 8.0
const BELT_WIDTH := 1.2
const BELT_HEIGHT := 0.9
const BELT_SPEED := 1.2          # m/s cuando el motor está en marcha
const ROLLER_COUNT := 9
const PIECE_COUNT := 3

@onready var plc: Node = PLCBridge   # autoload (scripts/core/plc_bridge.gd)

var motor_on := false
var lamp_on := false
var horn_on := false            # Warning_Horn (%QX10.3), solo en 02_start_warning
var warning_ms := 0
var _horn_mat: StandardMaterial3D
var _lbl_warning: Label
var _blink_t := 0.0
var plc_connected := false
var gateway_connected := false

var _rollers: Array[MeshInstance3D] = []
var _pieces: Array[MeshInstance3D] = []
var _motor_shaft: MeshInstance3D
var _lamp_mat: StandardMaterial3D
var _belt_mat: StandardMaterial3D
var _belt_offset := 0.0

var _lbl_conn: Label
var _hold_buttons := {}         # acción -> Button (START/STOP mantenidos)
var _keepalive_t := 0.0
var _hmi: CanvasLayer             # HMIManager: misión, checklist, historial
var _lamp_text: Label3D           # piloto con texto además de color
# Capa eléctrica (armario + panel)
const CabinetScript := preload("res://scripts/cabinet.gd")
var _cabinet: Node3D
var _cam_main: Camera3D
var _cam_cab: Camera3D
var _view_cab := false
var _btn_view: Button
var _lbl_el_dc: Label
var _bar_dc: ProgressBar
var _lbl_el_motor: Label
var _bar_motor: ProgressBar
var _lbl_el_total: Label
var _lbl_el_km1: Label
var _legend_panel: PanelContainer
var _hud_compact: Array[Control] = []   # se ocultan en la vista del cuadro
var _lbl_motor: Label
var _lbl_detail: Label


func _ready() -> void:
	_build_environment()
	_build_floor()
	_build_conveyor()
	_build_motor()
	_build_run_lamp()
	_build_pieces()
	_build_cabinet()
	_build_camera()
	_build_hud()
	plc.state_received.connect(_on_state)
	plc.connection_changed.connect(_on_gateway)
	PLCBridge.online_changed.connect(func(_o: bool) -> void: _refresh_hud())
	_hmi = preload("res://scripts/ui/hmi_manager.gd").new()
	add_child(_hmi)
	_refresh_hud()
	if "--cabinet" in OS.get_cmdline_user_args():   # p. ej. Godot.exe --path . -- --cabinet
		_toggle_view()


# ------------------------------------------------------------------ materiales
func _mat(color: Color, metallic := 0.0, roughness := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------------ escena
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.15, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.62)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4, 1.5)
	lamp.omni_range = 9.0
	lamp.light_energy = 0.8
	add_child(lamp)


func _build_floor() -> void:
	var floor_mat := _mat(Color(0.32, 0.33, 0.35), 0.0, 0.9)
	_box(Vector3(20, 0.1, 12), Vector3(0, -0.05, 0), floor_mat)
	# Líneas de seguridad amarillas alrededor de la cinta
	var yellow := _mat(Color(0.95, 0.78, 0.1))
	for z in [-1.4, 1.4]:
		_box(Vector3(BELT_LENGTH + 2.4, 0.012, 0.08), Vector3(0, 0.006, z), yellow)
	for x in [-(BELT_LENGTH / 2 + 1.2), BELT_LENGTH / 2 + 1.2]:
		_box(Vector3(0.08, 0.012, 2.8), Vector3(x, 0.006, 0), yellow)


func _build_conveyor() -> void:
	var frame := _mat(Color(0.2, 0.35, 0.6), 0.6, 0.4)
	# Bastidores laterales
	for z in [-(BELT_WIDTH / 2 + 0.06), BELT_WIDTH / 2 + 0.06]:
		_box(Vector3(BELT_LENGTH, 0.18, 0.08), Vector3(0, BELT_HEIGHT, z), frame)
	# Patas
	for x in [-BELT_LENGTH / 2 + 0.3, 0.0, BELT_LENGTH / 2 - 0.3]:
		for z in [-(BELT_WIDTH / 2), BELT_WIDTH / 2]:
			_box(Vector3(0.1, BELT_HEIGHT, 0.1), Vector3(x, BELT_HEIGHT / 2, z), frame)
	# Banda con textura de franjas (se desplaza con el UV)
	_belt_mat = _mat(Color(0.12, 0.12, 0.13), 0.0, 0.95)
	var img := Image.create(64, 8, false, Image.FORMAT_RGB8)
	img.fill(Color(0.12, 0.12, 0.13))
	for y in 8:
		for x in range(0, 8):
			img.set_pixel(x, y, Color(0.28, 0.28, 0.3))
	_belt_mat.albedo_texture = ImageTexture.create_from_image(img)
	_belt_mat.uv1_scale = Vector3(BELT_LENGTH * 1.5, 1, 1)
	_belt_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_box(Vector3(BELT_LENGTH, 0.05, BELT_WIDTH), Vector3(0, BELT_HEIGHT + 0.07, 0), _belt_mat)
	# Rodillos visibles en los extremos y bajo la banda
	var steel := _mat(Color(0.75, 0.76, 0.78), 0.9, 0.3)
	for i in ROLLER_COUNT:
		var r := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = BELT_WIDTH + 0.1
		r.mesh = cyl
		r.material_override = steel
		r.rotation_degrees = Vector3(90, 0, 0)
		r.position = Vector3(-BELT_LENGTH / 2 + i * BELT_LENGTH / (ROLLER_COUNT - 1), BELT_HEIGHT - 0.02, 0)
		add_child(r)
		_rollers.append(r)


func _build_motor() -> void:
	var motor_mat := _mat(Color(0.15, 0.45, 0.25), 0.5, 0.5)
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.22
	cyl.height = 0.55
	body.mesh = cyl
	body.material_override = motor_mat
	body.rotation_degrees = Vector3(90, 0, 0)
	body.position = Vector3(BELT_LENGTH / 2 - 0.1, BELT_HEIGHT - 0.1, BELT_WIDTH / 2 + 0.45)
	add_child(body)
	# Eje con una marca para ver el giro
	_motor_shaft = MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.06
	shaft.bottom_radius = 0.06
	shaft.height = 0.2
	_motor_shaft.mesh = shaft
	_motor_shaft.material_override = _mat(Color(0.8, 0.8, 0.8), 0.9, 0.3)
	_motor_shaft.rotation_degrees = Vector3(90, 0, 0)
	_motor_shaft.position = body.position + Vector3(0, 0, 0.35)
	add_child(_motor_shaft)
	_box(Vector3(0.3, 0.04, 0.04), Vector3(0.12, 0, 0), _mat(Color(0.9, 0.2, 0.1)), _motor_shaft)
	var label := Label3D.new()
	label.text = "Motor (%QX10.0)"
	label.font_size = 48
	label.pixel_size = 0.004
	label.position = body.position + Vector3(0, 0.45, 0.1)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)


func _build_run_lamp() -> void:
	var post := _mat(Color(0.25, 0.25, 0.27), 0.5, 0.5)
	var base_pos := Vector3(-BELT_LENGTH / 2 - 0.6, 0, BELT_WIDTH / 2 + 0.6)
	_box(Vector3(0.08, 1.6, 0.08), base_pos + Vector3(0, 0.8, 0), post)
	_lamp_mat = _mat(Color(0.05, 0.25, 0.05))
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(0.1, 1.0, 0.2)
	_lamp_mat.emission_energy_multiplier = 0.0
	var lamp := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.14
	sph.height = 0.28
	lamp.mesh = sph
	lamp.material_override = _lamp_mat
	lamp.position = base_pos + Vector3(0, 1.72, 0)
	add_child(lamp)
	var label := Label3D.new()
	label.text = "Run_Lamp (%QX10.1)"
	label.font_size = 48
	label.pixel_size = 0.004
	label.position = base_pos + Vector3(0.45, 1.72, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	_lamp_text = Label3D.new()
	_lamp_text.font_size = 56
	_lamp_text.pixel_size = 0.004
	_lamp_text.outline_size = 10
	_lamp_text.position = base_pos + Vector3(0.45, 1.5, 0)
	_lamp_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_lamp_text)
	# Baliza naranja de aviso de arranque (Warning_Horn). La baliza real parpadea
	# por sí sola: el PLC solo la enciende; el parpadeo es parte del dibujo.
	_horn_mat = _mat(Color(0.3, 0.15, 0.02))
	_horn_mat.emission_enabled = true
	_horn_mat.emission = Color(1.0, 0.55, 0.0)
	_horn_mat.emission_energy_multiplier = 0.0
	var beacon := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.1
	cyl.bottom_radius = 0.13
	cyl.height = 0.22
	beacon.mesh = cyl
	beacon.material_override = _horn_mat
	beacon.position = base_pos + Vector3(0, 2.0, 0)
	add_child(beacon)
	var hlabel := Label3D.new()
	hlabel.text = "Warning_Horn (%QX10.3)"
	hlabel.font_size = 48
	hlabel.pixel_size = 0.004
	hlabel.position = base_pos + Vector3(0, 2.35, 0)
	hlabel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(hlabel)


func _build_pieces() -> void:
	var colors := [Color(0.9, 0.5, 0.1), Color(0.8, 0.15, 0.15), Color(0.2, 0.5, 0.9)]
	for i in PIECE_COUNT:
		var p := _box(Vector3(0.45, 0.35, 0.45),
			Vector3(-BELT_LENGTH / 2 + 0.6 + i * BELT_LENGTH / PIECE_COUNT, BELT_HEIGHT + 0.27, 0),
			_mat(colors[i % colors.size()], 0.1, 0.6))
		_pieces.append(p)


func _build_cabinet() -> void:
	_cabinet = CabinetScript.new()
	add_child(_cabinet)
	_cabinet.position = Vector3(-7.0, 0, -0.6)
	_cabinet.rotation_degrees = Vector3(0, 30, 0)
	var motor_pos := Vector3(BELT_LENGTH / 2 - 0.1, BELT_HEIGHT - 0.1, BELT_WIDTH / 2 + 0.45)
	var post_pos := Vector3(-BELT_LENGTH / 2 - 0.6, 0, BELT_WIDTH / 2 + 0.6)
	_cabinet.build(motor_pos, post_pos)


func _build_camera() -> void:
	_cam_main = Camera3D.new()
	_cam_main.position = Vector3(-0.8, 3.7, 7.6)
	add_child(_cam_main)
	_cam_main.look_at(Vector3(-2.0, 0.9, -0.5))
	_cam_main.current = true
	_cam_cab = Camera3D.new()
	add_child(_cam_cab)
	var t: Dictionary = _cabinet.camera_target()
	_cam_cab.global_position = t["position"]
	_cam_cab.look_at(t["look_at"])
	_cam_cab.fov = 60.0


func _toggle_view() -> void:
	_view_cab = not _view_cab
	_cam_cab.current = _view_cab
	_cam_main.current = not _view_cab
	_btn_view.text = "VIEW: CABINET" if _view_cab else "VIEW: CONVEYOR"
	_legend_panel.visible = _view_cab
	for c in _hud_compact:
		c.visible = not _view_cab
	_hmi.set_cabinet_view(_view_cab)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C or event.keycode == KEY_TAB:
			_toggle_view()


# ------------------------------------------------------------------ HUD
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	# Abajo en el centro: así no se solapa con el panel de misión (arriba a la izquierda)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE, 16)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Conveyor 1 — PLC demo (01_start_stop / 02_start_warning)"
	title.visible = false
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	_lbl_conn = Label.new()
	_lbl_conn.visible = false   # el estado PLC ONLINE/OFFLINE ya está en el panel de misión
	box.add_child(_lbl_conn)
	_lbl_motor = Label.new()
	_lbl_motor.add_theme_font_size_override("font_size", 22)
	box.add_child(_lbl_motor)
	_lbl_warning = Label.new()
	_lbl_warning.add_theme_font_size_override("font_size", 22)
	_lbl_warning.add_theme_color_override("font_color", Color(1.0, 0.65, 0.1))
	box.add_child(_lbl_warning)
	_lbl_detail = Label.new()
	_hud_compact.append(_lbl_detail)
	_lbl_detail.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	box.add_child(_lbl_detail)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	row.add_child(_make_button("START", Color(0.1, 0.6, 0.2), "start"))
	row.add_child(_make_button("STOP", Color(0.75, 0.1, 0.1), "stop"))
	_btn_view = Button.new()
	_btn_view.text = "VIEW: CONVEYOR"
	_btn_view.tooltip_text = "Cambiar vista cinta / cuadro eléctrico (tecla C o Tab)"
	_btn_view.custom_minimum_size = Vector2(170, 56)
	_btn_view.pressed.connect(_toggle_view)
	row.add_child(_btn_view)
	_build_electrical_hud(layer)

	var note := Label.new()
	_hud_compact.append(note)
	note.text = "Godot only displays: the belt moves only when the PLC says Motor = TRUE."
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	box.add_child(note)


func _el_label(parent: Node, size := 15) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


func _bar(parent: Node) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(300, 14)
	b.show_percentage = false
	parent.add_child(b)
	return b


func _build_electrical_hud(layer: CanvasLayer) -> void:
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title := _el_label(box, 18)
	title.text = "ELECTRICAL (live · orientative values)"
	_lbl_el_dc = _el_label(box)
	_bar_dc = _bar(box)
	_lbl_el_motor = _el_label(box)
	_bar_motor = _bar(box)
	_bar_motor.max_value = 8.0
	_lbl_el_total = _el_label(box)
	_lbl_el_km1 = _el_label(box, 17)
	_update_electrical({})

	_legend_panel = PanelContainer.new()
	layer.add_child(_legend_panel)
	_legend_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_legend_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var legend := _el_label(_legend_panel, 14)
	legend.text = """Q0  Interruptor general: corta todo el cuadro
F0  Diferencial 30 mA: protege a las personas
F1  Guardamotor: protege el motor (ajuste 1,1 A)
KM1 Contactor: bobina 24 V del PLC -> cierra 400 V al motor
T1  Fuente: 230 V AC -> 24 V DC para el mando
K0  Relé de seguridad: la seta corta KM1 por hardware
A1  PLC: LEDs = salidas %QX10.0..10.3
X1  Bornero: salidas a motor (U V W PE) y pilotos
Cables: marrón/negro/gris = fases · azul = N · verde-amarillo = PE
        rojo = +24 V · azul oscuro = 0 V · brillan con tensión"""
	_legend_panel.visible = false


func _update_electrical(el: Dictionary) -> void:
	if el.is_empty():
		_lbl_el_dc.text = "24 V DC: — (no data from gateway)"
		_lbl_el_motor.text = "Motor M1: —"
		_lbl_el_total.text = "Total power: —"
		_lbl_el_km1.text = "KM1: —"
		return
	var dc_a := float(el.get("dc_a", 0.0))
	var cap := float(el.get("psu_capacity_a", 2.5))
	_lbl_el_dc.text = "24 V DC (T1): %.1f W · %.2f A of %.1f A (%d %%)" % [float(el.get("dc_w", 0.0)), dc_a, cap, int(el.get("psu_load_pct", 0))]
	_bar_dc.max_value = cap
	_bar_dc.value = dc_a
	var ma := float(el.get("motor_a", 0.0))
	_lbl_el_motor.text = "Motor M1: %.2f A / phase  (In %.2f A)%s" % [ma, float(el.get("motor_in_a", 0.0)), "  ← inrush!" if ma > 1.5 * float(el.get("motor_in_a", 1.0)) else ""]
	_bar_motor.value = ma
	_lbl_el_total.text = "Total power from grid: %.3f kW" % float(el.get("total_kw", 0.0))
	var dev: Dictionary = el.get("devices", {})
	var closed := bool(dev.get("KM1_closed", false))
	_lbl_el_km1.text = "KM1 contactor: %s  (coil 24 V %s)" % ["CLOSED" if closed else "OPEN", "ON" if bool(dev.get("KM1_coil", false)) else "OFF"]
	_lbl_el_km1.add_theme_color_override("font_color", Color(0.3, 1, 0.4) if closed else Color(0.8, 0.8, 0.8))


func _make_button(text: String, color: Color, action: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 56)
	b.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	var sbh: StyleBoxFlat = sb.duplicate()
	sbh.bg_color = color.lightened(0.2)
	b.add_theme_stylebox_override("hover", sbh)
	var sbp: StyleBoxFlat = sb.duplicate()
	sbp.bg_color = color.darkened(0.3)
	b.add_theme_stylebox_override("pressed", sbp)
	# Pulsador momentáneo real: CMD = 1 mientras se mantiene pulsado y 0 al soltar.
	# Mientras está pulsado se repite cada 0,5 s (keepalive para el watchdog de la pasarela).
	b.button_down.connect(func(): plc.send_command(action + "_down"))
	b.button_up.connect(func(): plc.send_command(action + "_up"))
	_hold_buttons[action] = b
	return b


func _refresh_hud() -> void:
	if PLCBridge.online:
		_lbl_conn.text = "● PLC ONLINE (Modbus TCP 502)"
	elif not gateway_connected:
		_lbl_conn.text = "● PLC OFFLINE — gateway disconnected (is gateway.py running?)"
	else:
		_lbl_conn.text = "● PLC OFFLINE — no fresh data (is the Runtime running?)"
	_lbl_conn.add_theme_color_override("font_color", Color(0.35, 1, 0.45) if PLCBridge.online else Color(1, 0.35, 0.3))
	if _lamp_text:
		if horn_on:
			_lamp_text.text = "H2 WARNING: ON (amber)"
			_lamp_text.modulate = Color(1, 0.7, 0.2)
		elif lamp_on:
			_lamp_text.text = "H1 RUN: ON (green)"
			_lamp_text.modulate = Color(0.4, 1, 0.5)
		else:
			_lamp_text.text = "H1 RUN: OFF"
			_lamp_text.modulate = Color(0.8, 0.8, 0.8)
	_lbl_motor.text = "Motor: RUNNING" if motor_on else "Motor: STOPPED"
	_lbl_motor.add_theme_color_override("font_color", Color(0.3, 1, 0.4) if motor_on else Color(1, 0.45, 0.4))
	if horn_on:
		var left := maxf(0.0, 3.0 - warning_ms / 1000.0)
		_lbl_warning.text = "WARNING: starting in %d…" % ceili(left)
	else:
		_lbl_warning.text = "⏳ Cargando programa en el PLC, espera… (%d s)" % MissionManager.loading_seconds() if MissionManager.is_loading() else ""


# ------------------------------------------------------------------ datos PLC
func _on_gateway(connected: bool) -> void:
	gateway_connected = connected
	if not connected:
		plc_connected = false
		motor_on = false
		lamp_on = false
		horn_on = false
		_cabinet.apply_state({})
		_update_electrical({})
	_refresh_hud()


func _on_state(s: Dictionary) -> void:
	plc_connected = bool(s.get("plc_connected", false))
	motor_on = plc_connected and bool(s.get("motor", false))
	lamp_on = plc_connected and bool(s.get("run_lamp", false))
	horn_on = plc_connected and bool(s.get("warning_horn", false))   # no existe en 01 -> false
	warning_ms = int(s.get("warning_ms", 0))
	_lbl_detail.text = "CMD_Start=%d  CMD_Stop=%d  Run_Permit=%s" % [
		int(s.get("cmd_start", 0)), int(s.get("cmd_stop", 0)), str(bool(s.get("run_permit", false))).to_upper()]
	_cabinet.apply_state(s)
	_update_electrical(s.get("electrical", {}))
	_refresh_hud()


# ------------------------------------------------------------------ animación
func _process(delta: float) -> void:
	# Mientras se carga un programa en el PLC, START/STOP quedan bloqueados (evita líos).
	var loading := MissionManager.is_loading()
	for action in _hold_buttons:
		var btn: Button = _hold_buttons[action]
		if loading and not btn.disabled and btn.button_pressed:
			plc.send_command(action + "_up")
		btn.disabled = loading
	if loading:
		_lbl_warning.text = "⏳ Cargando programa en el PLC, espera… (%d s)" % MissionManager.loading_seconds()
	_keepalive_t += delta
	if _keepalive_t >= 0.5:
		_keepalive_t = 0.0
		for action in _hold_buttons:
			if _hold_buttons[action].button_pressed:
				plc.send_command(action + "_down")
	_lamp_mat.emission_energy_multiplier = 3.0 if lamp_on else 0.0
	_lamp_mat.albedo_color = Color(0.2, 0.9, 0.3) if lamp_on else Color(0.05, 0.25, 0.05)
	_blink_t += delta
	var flash := horn_on and fmod(_blink_t, 0.5) < 0.25
	_horn_mat.emission_energy_multiplier = 4.0 if flash else 0.0
	_horn_mat.albedo_color = Color(1.0, 0.6, 0.1) if flash else Color(0.3, 0.15, 0.02)
	if not motor_on:
		return
	var dx := BELT_SPEED * delta
	_belt_offset -= dx / BELT_LENGTH * _belt_mat.uv1_scale.x
	_belt_mat.uv1_offset = Vector3(_belt_offset, 0, 0)
	for r in _rollers:
		r.rotate_object_local(Vector3.UP, -dx / 0.07)
	_motor_shaft.rotate_object_local(Vector3.UP, -dx * 12.0)
	for p in _pieces:
		p.position.x += dx
		if p.position.x > BELT_LENGTH / 2 - 0.25:
			p.position.x = -BELT_LENGTH / 2 + 0.25


func _notification(what: int) -> void:
	# Si la ventana pierde el foco con un botón pulsado, se suelta (seguridad).
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		for action in _hold_buttons:
			plc.send_command(action + "_up")
