extends Node
## AlarmManager (autoload): historial de eventos con hora (herramienta de diagnóstico).
## Formato: "10:32:04 - S1 detecta una caja". Niveles: info, ok, warn, alarm.

signal event_added(entry: Dictionary)

const MAX_EVENTS := 200

var events: Array = []


func _ready() -> void:
	SignalManager.signal_changed.connect(_on_signal)


func log_event(text: String, level := "info") -> void:
	var entry := {"time": Time.get_time_string_from_system(), "text": text, "level": level}
	events.append(entry)
	if events.size() > MAX_EVENTS:
		events.pop_front()
	print("[EVENT] %s - %s" % [entry["time"], text])
	event_added.emit(entry)


func _on_signal(sig: String, v: Variant, old: Variant) -> void:
	if sig == "plc_online":
		if v:
			log_event("PLC ONLINE (Modbus TCP 502)", "ok")
		else:
			log_event("PLC OFFLINE: sin datos frescos de la pasarela", "alarm")
		return
	if old == null:
		return   # primer valor recibido: no es un evento
	match sig:
		"cmd_start":
			log_event("CMD_Start = %d (%s)" % [v, "START pulsado" if v == 1 else "START soltado"])
		"cmd_stop":
			log_event("CMD_Stop = %d (%s)" % [v, "STOP pulsado" if v == 1 else "STOP soltado"])
		"motor":
			log_event("Motor M1 %s (%%QX10.0)" % ("ON" if v else "OFF"), "ok" if v else "info")
		"km1_closed":
			log_event("KM1 %s" % ("cerrado (clac)" if v else "abierto"))
		"run_lamp":
			log_event("H1 piloto verde %s" % ("ON" if v else "OFF"))
		"warning_horn":
			log_event("H2 aviso de arranque %s" % ("ON" if v else "OFF"), "warn" if v else "info")
		"run_permit":
			log_event("Run_Permit = %s" % ("TRUE" if v else "FALSE (paro activo)"))
