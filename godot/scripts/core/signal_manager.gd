extends Node
## SignalManager (autoload): convierte el JSON del PLC en señales con nombre y
## detecta cambios (flancos). Distingue:
##   - señales del PLC (motor, run_lamp, cmd_start…) -> vienen de OpenPLC
##   - estado eléctrico calculado (km1_closed)        -> modelo eléctrico
##   - plc_online                                     -> estado de la comunicación

signal signal_changed(name: String, value: Variant, old: Variant)

const BOOLS := ["motor", "run_lamp", "run_permit", "warning_horn"]
const INTS := ["cmd_start", "cmd_stop"]

var values: Dictionary = {}


func _ready() -> void:
	PLCBridge.state_received.connect(_on_state)
	PLCBridge.online_changed.connect(func(o: bool) -> void: _update("plc_online", o))


func _on_state(s: Dictionary) -> void:
	# Primero las órdenes (causa) y luego las salidas (efecto): si en el mismo ciclo
	# llegan CMD_Start = 1 y Motor = TRUE, el historial y la misión ven el orden lógico.
	for k in INTS:
		_update(k, int(s.get(k, 0)))
	for k in BOOLS:
		_update(k, bool(s.get(k, false)))
	var el: Dictionary = s.get("electrical", {})
	var dev: Dictionary = el.get("devices", {})
	_update("km1_closed", bool(dev.get("KM1_closed", false)))


func _update(key: String, value: Variant) -> void:
	var old: Variant = values.get(key, null)
	if old == value:
		return
	values[key] = value
	signal_changed.emit(key, value, old)


func get_value(key: String, default: Variant = null) -> Variant:
	return values.get(key, default)


func is_on(key: String) -> bool:
	return bool(values.get(key, false))
