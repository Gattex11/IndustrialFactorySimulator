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

@onready var plc: Node = $PlcClient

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
var _lbl_motor: Label
var _lbl_detail: Label


func _ready() -> void:
	_build_environment()
	_build_floor()
	_build_conveyor()
	_build_motor()
	_build_run_lamp()
	_build_pieces()
	_build_camera()
	_build_hud()
	plc.state_received.connect(_on_state)
	plc.connection_changed.connect(_on_gateway)
	_refresh_hud()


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


func _build_camera() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(2.5, 4.2, 7.0)
	add_child(cam)
	cam.look_at(Vector3(0, BELT_HEIGHT, 0))
	cam.current = true


# ------------------------------------------------------------------ HUD
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Conveyor 1 — PLC demo (01_start_stop / 02_start_warning)"
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	_lbl_conn = Label.new()
	box.add_child(_lbl_conn)
	_lbl_motor = Label.new()
	_lbl_motor.add_theme_font_size_override("font_size", 22)
	box.add_child(_lbl_motor)
	_lbl_warning = Label.new()
	_lbl_warning.add_theme_font_size_override("font_size", 22)
	_lbl_warning.add_theme_color_override("font_color", Color(1.0, 0.65, 0.1))
	box.add_child(_lbl_warning)
	_lbl_detail = Label.new()
	_lbl_detail.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	box.add_child(_lbl_detail)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	row.add_child(_make_button("START", Color(0.1, 0.6, 0.2), "start"))
	row.add_child(_make_button("STOP", Color(0.75, 0.1, 0.1), "stop"))

	var note := Label.new()
	note.text = "Godot only displays: the belt moves only when the PLC says Motor = TRUE."
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	box.add_child(note)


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
	b.pressed.connect(func(): plc.send_command(action))
	return b


func _refresh_hud() -> void:
	if not gateway_connected:
		_lbl_conn.text = "● Gateway disconnected (is gateway.py running?)"
	elif not plc_connected:
		_lbl_conn.text = "● Gateway OK, PLC not connected (is the Runtime running?)"
	else:
		_lbl_conn.text = "● PLC connected (Modbus TCP 502)"
	_lbl_motor.text = "Motor: RUNNING" if motor_on else "Motor: STOPPED"
	_lbl_motor.add_theme_color_override("font_color", Color(0.3, 1, 0.4) if motor_on else Color(1, 0.45, 0.4))
	if horn_on:
		var left := maxf(0.0, 3.0 - warning_ms / 1000.0)
		_lbl_warning.text = "WARNING: starting in %d…" % ceili(left)
	else:
		_lbl_warning.text = ""


# ------------------------------------------------------------------ datos PLC
func _on_gateway(connected: bool) -> void:
	gateway_connected = connected
	if not connected:
		plc_connected = false
		motor_on = false
		lamp_on = false
		horn_on = false
	_refresh_hud()


func _on_state(s: Dictionary) -> void:
	plc_connected = bool(s.get("plc_connected", false))
	motor_on = plc_connected and bool(s.get("motor", false))
	lamp_on = plc_connected and bool(s.get("run_lamp", false))
	horn_on = plc_connected and bool(s.get("warning_horn", false))   # no existe en 01 -> false
	warning_ms = int(s.get("warning_ms", 0))
	_lbl_detail.text = "CMD_Start=%d  CMD_Stop=%d  Run_Permit=%s" % [
		int(s.get("cmd_start", 0)), int(s.get("cmd_stop", 0)), str(bool(s.get("run_permit", false))).to_upper()]
	_refresh_hud()


# ------------------------------------------------------------------ animación
func _process(delta: float) -> void:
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
