extends Node3D
## Armario eléctrico 3D de la cinta 1 (didáctico).
## Solo representa: el estado llega del PLC + modelo eléctrico (bloque "electrical"
## del JSON de la pasarela). Referencias IEC 81346 como en electrical/conveyor_01.

# Colores normativos de conductores
const C_L1 := Color(0.45, 0.25, 0.1)    # marrón
const C_L2 := Color(0.08, 0.08, 0.08)   # negro
const C_L3 := Color(0.55, 0.55, 0.55)   # gris
const C_N := Color(0.15, 0.35, 0.9)     # azul
const C_PE := Color(0.55, 0.75, 0.1)    # verde-amarillo
const C_24P := Color(0.9, 0.1, 0.1)     # rojo, L+ 24 V
const C_24M := Color(0.05, 0.1, 0.5)    # azul oscuro, M (0 V)

const PLATE_Z := -0.2
const DEV_Z := -0.13

var _groups := {}                 # nombre -> Array[StandardMaterial3D] (cables)
var _km1_armature: MeshInstance3D
var _km1_closed := false
var _plc_leds := {}               # clave del estado -> StandardMaterial3D
var _psu_led: StandardMaterial3D
var _clack: AudioStreamPlayer3D
var _motor_world := Vector3.ZERO
var _post_world := Vector3.ZERO


func build(motor_world_pos: Vector3, post_world_pos: Vector3) -> void:
	_motor_world = motor_world_pos
	_post_world = post_world_pos
	_build_enclosure()
	_build_devices()
	_build_wires()
	_build_sound()


func camera_target() -> Dictionary:
	return {"position": to_global(Vector3(0.45, 1.05, 2.4)), "look_at": to_global(Vector3(0.45, 0.98, PLATE_Z))}


# ------------------------------------------------------------------ helpers
func _mat(color: Color, metallic := 0.0, roughness := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _label(text: String, pos: Vector3, size := 28) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0022
	l.outline_size = 6
	l.position = pos
	add_child(l)


func _led(pos: Vector3, color: Color) -> StandardMaterial3D:
	var m := _mat(color.darkened(0.7))
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.0
	_box(Vector3(0.018, 0.018, 0.01), pos, m)
	return m


## Cable como polilínea (coordenadas locales del armario). Devuelve su material.
func _wire(points: Array, color: Color, group: String, thickness := 0.012) -> void:
	var m := _mat(color, 0.0, 0.5)
	m.emission_enabled = true
	m.emission = color.lightened(0.3)
	m.emission_energy_multiplier = 0.0
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var d := b - a
		var length := d.length()
		if length < 0.001:
			continue
		var up := Vector3.UP if absf(d.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(thickness, thickness, length + thickness)
		mi.mesh = mesh
		mi.material_override = m
		mi.transform = Transform3D(Basis.looking_at(d, up), (a + b) * 0.5)
		add_child(mi)
	if not _groups.has(group):
		_groups[group] = []
	_groups[group].append(m)


# ------------------------------------------------------------------ armario
func _build_enclosure() -> void:
	var steel := _mat(Color(0.82, 0.83, 0.85), 0.3, 0.5)
	_box(Vector3(1.4, 2.0, 0.04), Vector3(0, 1.0, -0.25), steel)          # fondo
	_box(Vector3(0.04, 2.0, 0.5), Vector3(-0.7, 1.0, 0.0), steel)         # lateral izq.
	_box(Vector3(0.04, 2.0, 0.5), Vector3(0.7, 1.0, 0.0), steel)          # lateral dcho.
	_box(Vector3(1.4, 0.04, 0.5), Vector3(0, 2.0, 0.0), steel)            # techo
	_box(Vector3(1.4, 0.04, 0.5), Vector3(0, 0.02, 0.0), steel)           # suelo
	var door := _box(Vector3(1.4, 2.0, 0.03), Vector3(0, 0, 0), steel)    # puerta abierta 100°
	door.position = Vector3(-0.7 - 0.7 * cos(deg_to_rad(80.0)), 1.0, 0.25 + 0.7 * sin(deg_to_rad(80.0)))
	door.rotation_degrees = Vector3(0, 80, 0)
	# Placa de montaje (naranja típica) y carriles DIN
	_box(Vector3(1.25, 1.8, 0.02), Vector3(0, 1.0, PLATE_Z), _mat(Color(0.85, 0.5, 0.2), 0.1, 0.6))
	var rail := _mat(Color(0.75, 0.75, 0.78), 0.9, 0.3)
	for y in [1.6, 1.15, 0.55]:
		_box(Vector3(1.15, 0.035, 0.012), Vector3(0, y, PLATE_Z + 0.015), rail)
	_label("Cuadro eléctrico — cinta 1", Vector3(0, 2.1, 0.1), 40)


func _device(ref: String, desc: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := _box(size, Vector3(pos.x, pos.y, DEV_Z + size.z * 0.5 - 0.04), _mat(color, 0.1, 0.6))
	_label(ref, Vector3(pos.x, pos.y + size.y * 0.5 + 0.035, DEV_Z + 0.05), 34)
	_label(desc, Vector3(pos.x, pos.y - size.y * 0.5 - 0.03, DEV_Z + 0.05), 13)
	return mi


func _build_devices() -> void:
	# Fila 1: potencia
	_device("Q0", "Int. general", Vector3(0.18, 0.24, 0.09), Vector3(-0.45, 1.6, 0), Color(0.55, 0.55, 0.58))
	_box(Vector3(0.04, 0.1, 0.03), Vector3(-0.45, 1.6, DEV_Z + 0.07), _mat(Color(0.85, 0.1, 0.1)))   # maneta roja
	_device("F0", "Diferencial", Vector3(0.14, 0.2, 0.08), Vector3(-0.2, 1.6, 0), Color(0.93, 0.93, 0.93))
	_box(Vector3(0.025, 0.025, 0.02), Vector3(-0.17, 1.55, DEV_Z + 0.05), _mat(Color(0.2, 0.4, 0.9)))  # botón test
	_device("F1", "Guardamotor", Vector3(0.11, 0.2, 0.09), Vector3(0.05, 1.6, 0), Color(0.15, 0.15, 0.16))
	_box(Vector3(0.05, 0.05, 0.02), Vector3(0.05, 1.62, DEV_Z + 0.06), _mat(Color(0.1, 0.1, 0.1)))
	_device("KM1", "Contactor", Vector3(0.14, 0.2, 0.09), Vector3(0.32, 1.6, 0), Color(0.6, 0.6, 0.62))
	_km1_armature = _box(Vector3(0.08, 0.06, 0.03), Vector3(0.32, 1.62, DEV_Z + 0.06), _mat(Color(0.95, 0.75, 0.1)))
	# Fila 2: mando
	_device("T1", "Fuente 24 V DC", Vector3(0.22, 0.25, 0.1), Vector3(-0.38, 1.15, 0), Color(0.7, 0.72, 0.75))
	_psu_led = _led(Vector3(-0.3, 1.22, DEV_Z + 0.065), Color(0.1, 1.0, 0.2))
	_device("K0", "Relé seg.", Vector3(0.06, 0.2, 0.09), Vector3(-0.14, 1.15, 0), Color(0.95, 0.8, 0.1))
	_device("A1", "PLC (OpenPLC)", Vector3(0.36, 0.22, 0.09), Vector3(0.22, 1.15, 0), Color(0.2, 0.22, 0.25))
	var names := ["motor", "run_lamp", "run_permit", "warning_horn"]
	for i in names.size():
		var x := 0.1 + i * 0.07
		_plc_leds[names[i]] = _led(Vector3(x, 1.2, DEV_Z + 0.055), Color(0.1, 1.0, 0.2))
		_label("Q%d" % i, Vector3(x, 1.235, DEV_Z + 0.06), 16)
	_label("%QX10.0 … 10.3", Vector3(0.22, 1.1, DEV_Z + 0.06), 16)
	# Fila 3: bornero
	var tcolors := [C_L1, C_L2, C_L3, C_PE, C_24P, C_24M, C_24P, C_24M]
	var tlabels := ["U", "V", "W", "PE", "H1+", "H1-", "H2+", "H2-"]
	for i in tcolors.size():
		var x := -0.42 + i * 0.07
		var base_color: Color = Color(0.25, 0.35, 0.8) if i >= 4 else Color(0.6, 0.6, 0.6)
		if tlabels[i] == "PE":
			base_color = Color(0.4, 0.65, 0.15)
		_box(Vector3(0.055, 0.1, 0.06), Vector3(x, 0.55, DEV_Z + 0.0), _mat(base_color))
		_label(tlabels[i], Vector3(x, 0.62, DEV_Z + 0.04), 16)
	_label("X1 — bornero (salidas a motor y pilotos)", Vector3(0, 0.45, DEV_Z + 0.04), 20)


func _build_wires() -> void:
	var z := DEV_Z + 0.01
	var top := 1.98
	# Acometida 400 V 3~ + N + PE -> Q0 (siempre con tensión si Q0 cerrado)
	var phase_cols := [C_L1, C_L2, C_L3]
	for i in 3:
		var dx := -0.5 + i * 0.03
		_wire([Vector3(dx, top, z), Vector3(dx, 1.73, z)], phase_cols[i], "supply")
		# Q0 -> F0 -> F1 -> KM1 (barra superior)
		_wire([Vector3(dx + 0.05, 1.47, z), Vector3(dx + 0.05, 1.43, z), Vector3(-0.23 + i * 0.03, 1.43, z), Vector3(-0.23 + i * 0.03, 1.48, z)], phase_cols[i], "supply")
		_wire([Vector3(-0.2 + i * 0.03, 1.73, z), Vector3(-0.2 + i * 0.03, 1.76, z), Vector3(0.02 + i * 0.03, 1.76, z), Vector3(0.02 + i * 0.03, 1.72, z)], phase_cols[i], "supply")
		_wire([Vector3(0.02 + i * 0.03, 1.48, z), Vector3(0.02 + i * 0.03, 1.44, z), Vector3(0.29 + i * 0.03, 1.44, z), Vector3(0.29 + i * 0.03, 1.48, z)], phase_cols[i], "supply")
		# KM1 -> X1 (U V W) -> motor: solo con KM1 cerrado
		var tx := -0.42 + i * 0.07
		_wire([Vector3(0.3 + i * 0.03, 1.72, z + 0.02), Vector3(0.3 + i * 0.03, 1.78, z + 0.02), Vector3(0.58 - i * 0.02, 1.78, z + 0.02),
			Vector3(0.58 - i * 0.02, 0.7, z + 0.02), Vector3(tx, 0.7, z + 0.02), Vector3(tx, 0.6, z + 0.02)], phase_cols[i], "motor")
	_wire([Vector3(-0.56, top, z), Vector3(-0.56, 0.75, z), Vector3(-0.21, 0.75, z), Vector3(-0.21, 0.6, z)], C_PE, "supply")
	_wire([Vector3(-0.59, top, z), Vector3(-0.59, 1.35, z), Vector3(-0.45, 1.35, z), Vector3(-0.45, 1.28, z)], C_N, "supply")
	# 230 V a la fuente T1
	_wire([Vector3(-0.47, 1.47, z), Vector3(-0.47, 1.3, z)], C_L1, "supply", 0.008)
	# 24 V DC: T1 -> PLC (L+ rojo, M azul)
	_wire([Vector3(-0.3, 1.02, z), Vector3(-0.3, 0.98, z), Vector3(0.1, 0.98, z), Vector3(0.1, 1.04, z)], C_24P, "dc", 0.008)
	_wire([Vector3(-0.33, 1.02, z), Vector3(-0.33, 0.96, z), Vector3(0.13, 0.96, z), Vector3(0.13, 1.04, z)], C_24M, "dc", 0.008)
	_wire([Vector3(-0.27, 1.02, z), Vector3(-0.27, 0.99, z), Vector3(-0.14, 0.99, z), Vector3(-0.14, 1.05, z)], C_24P, "dc", 0.008)
	# Salida Q0 (Motor) -> K0 -> bobina KM1 (A1-A2)
	_wire([Vector3(0.1, 1.27, z + 0.03), Vector3(0.1, 1.33, z + 0.03), Vector3(-0.12, 1.33, z + 0.03), Vector3(-0.12, 1.27, z + 0.03)], C_24P, "coil", 0.008)
	_wire([Vector3(-0.16, 1.27, z + 0.03), Vector3(-0.16, 1.36, z + 0.03), Vector3(0.36, 1.36, z + 0.03), Vector3(0.36, 1.5, z + 0.03)], C_24P, "coil", 0.008)
	# Salidas Q1 (H1) y Q3 (H2) -> X1
	_wire([Vector3(0.17, 1.04, z + 0.02), Vector3(0.17, 0.85, z + 0.02), Vector3(-0.14, 0.85, z + 0.02), Vector3(-0.14, 0.6, z + 0.02)], C_24P, "h1", 0.008)
	_wire([Vector3(0.31, 1.04, z + 0.02), Vector3(0.31, 0.82, z + 0.02), Vector3(0.0, 0.82, z + 0.02), Vector3(0.0, 0.6, z + 0.02)], C_24P, "h2", 0.008)

	# Cables de campo (fuera del armario), en coordenadas locales
	var exit_m := Vector3(-0.35, 0.03, 0.0)
	var motor_l := to_local(_motor_world)
	_wire([Vector3(-0.35, 0.5, z), exit_m, Vector3(-0.35, 0.03, 0.6), Vector3(motor_l.x, 0.03, 0.6),
		Vector3(motor_l.x, 0.03, motor_l.z), Vector3(motor_l.x, motor_l.y - 0.15, motor_l.z)], Color(0.15, 0.15, 0.15), "motor", 0.035)
	var post_l := to_local(_post_world)
	_wire([Vector3(-0.07, 0.5, z), Vector3(-0.07, 0.03, 0.0), Vector3(-0.07, 0.03, post_l.z),
		Vector3(post_l.x, 0.03, post_l.z), Vector3(post_l.x, 1.55, post_l.z)], C_24P, "h1", 0.02)
	_wire([Vector3(0.0, 0.5, z), Vector3(0.0, 0.03, 0.05), Vector3(0.0, 0.03, post_l.z + 0.05),
		Vector3(post_l.x + 0.05, 0.03, post_l.z + 0.05), Vector3(post_l.x + 0.05, 1.85, post_l.z + 0.05)], Color(0.9, 0.5, 0.05), "h2", 0.02)


func _build_sound() -> void:
	# "Clac" del contactor: ráfaga corta de ruido generada en código (sin assets).
	var rate := 22050
	var n := int(rate * 0.05)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in n:
		var env := exp(-float(i) / (rate * 0.008))
		var v := int(clampf(rng.randf_range(-1.0, 1.0) * env, -1.0, 1.0) * 30000.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	_clack = AudioStreamPlayer3D.new()
	_clack.stream = wav
	_clack.position = Vector3(0.32, 1.6, 0.2)
	add_child(_clack)


# ------------------------------------------------------------------ estado
func _set_group(group: String, on: bool, energy := 1.6) -> void:
	for m in _groups.get(group, []):
		m.emission_energy_multiplier = energy if on else 0.0


func apply_state(s: Dictionary) -> void:
	var plc_ok := bool(s.get("plc_connected", false))
	var el: Dictionary = s.get("electrical", {})
	var dev: Dictionary = el.get("devices", {})
	var supply := bool(dev.get("Q0", plc_ok))
	_set_group("supply", supply, 0.6)
	_set_group("dc", supply, 0.6)
	var km1_closed := bool(dev.get("KM1_closed", plc_ok and bool(s.get("motor", false))))
	_set_group("motor", km1_closed, 1.0)
	_set_group("coil", bool(dev.get("KM1_coil", km1_closed)))
	_set_group("h1", bool(dev.get("H1", plc_ok and bool(s.get("run_lamp", false)))))
	_set_group("h2", bool(dev.get("H2", plc_ok and bool(s.get("warning_horn", false)))))
	_psu_led.emission_energy_multiplier = 2.5 if supply else 0.0
	for key in _plc_leds:
		_plc_leds[key].emission_energy_multiplier = 3.0 if (plc_ok and bool(s.get(key, false))) else 0.0
	if km1_closed != _km1_closed:
		_km1_closed = km1_closed
		_km1_armature.position.z = DEV_Z + (0.035 if km1_closed else 0.06)   # la armadura "entra" al cerrar
		if _clack.is_inside_tree():
			_clack.play()
