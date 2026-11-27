extends Node
## MissionManager (autoload): misiones del "modo técnico".
## El jugador programa / arregla el PLC en el OpenPLC Editor. Cada prueba se valida
## OBSERVANDO señales reales del PLC (no por pulsar botones): si el programa está
## mal, la prueba falla con una explicación.

signal mission_started(mission_id: String)
signal mission_completed(mission_id: String, restored: bool)
signal mission_reset
signal program_state(state: String, detail: String)   # loading | ok | error | waiting
signal lab_problem(reason: String)                     # falta la pasarela / el Runtime: mostrar "Estado del laboratorio"

const LOAD_TIMEOUT_S := 40.0

const CL := preload("res://scripts/core/checklist_manager.gd")
const Catalog := preload("res://scripts/core/mission_catalog.gd")

## Estrellas preparadas para el futuro "modo desafío". Ahora NADA quita estrellas:
## al superar una misión siempre son 3 (ni fallos, ni pistas, ni ver la solución).
const STARS_ENABLED := false

const CHECKLISTS := {
	"m01": [
		{"id": "plc_online", "title": "PLC online", "hint": "La pasarela recibe datos frescos del PLC"},
		{"id": "no_autostart", "title": "La cinta no arranca sola", "hint": "3 s tras conectar/cargar: Motor = FALSE sin orden de marcha"},
		{"id": "start_detected", "title": "START detectado", "hint": "CMD_Start pasa de 0 a 1"},
		{"id": "seal_in", "title": "Autorretención", "hint": "Tras soltar START, Motor sigue TRUE ≥ 1 s"},
		{"id": "stop_stops", "title": "STOP detiene la cinta", "hint": "Con Motor TRUE, CMD_Stop = 1 → Motor FALSE en < 1 s"},
		{"id": "lamp_mirrors", "title": "Piloto verde = estado real", "hint": "Run_Lamp = Motor: 2 s ON y 2 s OFF, sin discrepancias > 0,5 s"},
	],
	"m02": [
		{"id": "plc_online", "title": "PLC online", "hint": "La pasarela recibe datos frescos del PLC"},
		{"id": "start_detected", "title": "START detectado", "hint": "CMD_Start pasa de 0 a 1"},
		{"id": "horn_on", "title": "Suena el aviso", "hint": "Tras START, Warning_Horn = TRUE con el motor parado"},
		{"id": "no_early_start", "title": "No arranca antes de tiempo", "hint": "Motor sigue FALSE al menos 2,5 s tras START"},
		{"id": "starts_after_3s", "title": "Arranca a los 3 s", "hint": "Motor pasa a TRUE entre 2,5 y 4 s tras START, y el aviso se apaga"},
		{"id": "stop_cancels", "title": "STOP durante el aviso cancela", "hint": "STOP con el aviso sonando → aviso OFF y el motor no arranca (4 s)"},
		{"id": "stop_stops", "title": "STOP detiene la cinta", "hint": "Con Motor TRUE, CMD_Stop = 1 → Motor FALSE en < 1 s"},
	],
}

enum Phase { IDLE, LOADING, ACTIVE, COMPLETED }

var phase := Phase.IDLE
var mission: Dictionary = {}
var mission_id := ""
var checkpoint_time := ""
var hints_used := 0
var solution_seen := false
var stars := 0

# temporizadores de las pruebas (s; -1 = inactivo)
var _noauto_t := 0.0
var _start_t := -1.0
var _release_t := -1.0
var _stop_t := -1.0
var _lamp_on_t := 0.0
var _lamp_off_t := 0.0
var _mismatch_t := 0.0
var _cancel_t := -1.0
var _settle_t := -1.0          # espera tras cargar un programa para tener datos frescos del PLC
var _wait_stop_t := -1.0       # esperando a que la cinta quede parada antes de empezar
var _pending_load := ""        # "starter"/"solution" pendiente de enviar cuando conecte la pasarela


func _ready() -> void:
	SignalManager.signal_changed.connect(_on_signal)
	PLCBridge.program_status.connect(_on_program_status)
	PLCBridge.connection_changed.connect(_on_gateway)


func _on_gateway(connected: bool) -> void:
	if connected and _pending_load != "":
		var which := _pending_load
		_pending_load = ""
		if PLCBridge.load_program(mission_id, which):
			phase = Phase.LOADING
			_loading_since = Time.get_ticks_msec() / 1000.0


# ------------------------------------------------------------------ API
func is_completed(id: String) -> bool:
	return bool(CheckpointManager.get_checkpoint(id).get("completed", false))


func stars_of(id: String) -> int:
	return int(CheckpointManager.get_checkpoint(id).get("stars", 0))


func select_mission(id: String) -> void:
	## Prepara la misión (briefing) sin empezar las pruebas.
	mission = Catalog.get_mission(id)
	mission_id = id
	hints_used = 0
	solution_seen = false
	phase = Phase.IDLE
	_reset_timers()
	ChecklistManager.setup(CHECKLISTS[mission["checklist"]])
	var cp := CheckpointManager.get_checkpoint(id)
	checkpoint_time = str(cp.get("saved_at", ""))


func start_mission(load_starter := true) -> void:
	## "▶ Comenzar misión": carga el programa de partida en el PLC y empieza a validar.
	_reset_timers()
	ChecklistManager.reset(false)
	Catalog.ensure_workspace(mission)        # crea tu copia de trabajo la primera vez
	AlarmManager.log_event("▶ Misión %s — %s" % [mission["code"], mission["title"]], "ok")
	mission_started.emit(mission_id)
	if load_starter:
		if PLCBridge.load_program(mission_id, "starter"):
			phase = Phase.LOADING
			_loading_since = Time.get_ticks_msec() / 1000.0
		else:
			# Sin pasarela no se puede cargar: no se bloquea nada ni se cuenta tiempo.
			# Se cargará sola en cuanto la pasarela conecte.
			phase = Phase.ACTIVE
			_pending_load = "starter"
			program_state.emit("waiting", "Falta la pasarela: el programa de partida se cargará en cuanto conecte (pulsa ● PLC OFFLINE para ver qué falta).")
			lab_problem.emit("gateway")
	else:
		phase = Phase.ACTIVE
		_begin_tests()


var _loading_since := 0.0


func is_loading() -> bool:
	## True mientras se carga un programa en el PLC o se esperan datos frescos tras cargarlo.
	return phase == Phase.LOADING or _settle_t >= 0.0


func loading_seconds() -> int:
	return int(Time.get_ticks_msec() / 1000.0 - _loading_since)


func use_hint() -> String:
	var hints: Array = mission.get("hints", [])
	if hints.is_empty():
		return ""
	hints_used = mini(hints_used + 1, hints.size())
	AlarmManager.log_event("💡 Pista %d/%d consultada" % [hints_used, hints.size()])
	return hints[hints_used - 1]


func see_solution() -> void:
	solution_seen = true
	AlarmManager.log_event("📖 Solución consultada")


func load_solution_into_plc() -> void:
	if PLCBridge.load_program(mission_id, "solution"):
		_loading_since = Time.get_ticks_msec() / 1000.0
		phase = Phase.LOADING if phase != Phase.COMPLETED else phase


func retry_tests(only_failed := false) -> void:
	## "Repetir prueba": vuelve a ejecutar las comprobaciones (el checkpoint se conserva).
	if phase == Phase.COMPLETED or phase == Phase.IDLE:
		phase = Phase.ACTIVE
	_reset_timers()
	ChecklistManager.reset(only_failed)
	AlarmManager.log_event("↻ Repetir %s" % ("pruebas fallidas" if only_failed else "todas las pruebas"))
	mission_reset.emit()
	_begin_tests()


func restart_mission() -> void:
	## "Reiniciar misión": borra el checkpoint de esta misión y vuelve a cargar el programa de partida.
	if mission.is_empty():
		return   # sin misión elegida no hay nada que reiniciar
	CheckpointManager.clear(mission_id)
	Catalog.ensure_workspace(mission, true)   # tu proyecto del Editor vuelve al programa de partida
	checkpoint_time = ""
	AlarmManager.log_event("⟲ Misión %s reiniciada: checkpoint borrado" % mission["code"], "warn")
	mission_reset.emit()
	select_mission(mission_id)
	start_mission(true)


# ------------------------------------------------------------------ carga de programa
func _on_program_status(info: Dictionary) -> void:
	if str(info.get("mission", "")) != mission_id:
		return
	var st := str(info.get("state", ""))
	var which := "la solución" if str(info.get("which", "")) == "solution" else "el programa de partida"
	match st:
		"loading":
			program_state.emit("loading", "Compilando y cargando %s en el PLC…" % which)
			AlarmManager.log_event("Cargando %s en el PLC (STruC++ → Runtime)…" % which)
		"ok":
			if str(info.get("which", "")) == "solution":
				program_state.emit("ok", "Solución cargada y en RUN")
			else:
				program_state.emit("ok", "Programa de partida cargado y en RUN. ➜ Paso siguiente: 🛠️ ábrelo en el OpenPLC Editor, arréglalo y haz Upload.")
			AlarmManager.log_event("Programa cargado: %s" % which, "ok")
			if phase == Phase.LOADING:
				phase = Phase.ACTIVE
			_reset_timers()
			ChecklistManager.reset(false)
			_settle_t = 1.2   # el PLC acaba de reiniciarse: esperar datos frescos antes de evaluar
		"error":
			program_state.emit("error", str(info.get("detail", "")))
			AlarmManager.log_event("Error cargando %s" % which, "alarm")
			lab_problem.emit("runtime")
			if phase == Phase.LOADING:
				phase = Phase.ACTIVE
				_begin_tests()


# ------------------------------------------------------------------ pruebas
func _st(id: String) -> int:
	return ChecklistManager.status_of(id)


func _has(id: String) -> bool:
	return not ChecklistManager.get_item(id).is_empty()


func _mark(id: String, status: int, detail := "") -> void:
	if _has(id):
		ChecklistManager.set_status(id, status, detail)


func _begin_tests() -> void:
	if phase != Phase.ACTIVE:
		return
	if PLCBridge.online:
		_on_signal("plc_online", true, false)


func _reset_timers() -> void:
	_noauto_t = 0.0
	_start_t = -1.0
	_release_t = -1.0
	_stop_t = -1.0
	_lamp_on_t = 0.0
	_lamp_off_t = 0.0
	_mismatch_t = 0.0
	_cancel_t = -1.0
	_settle_t = -1.0
	_wait_stop_t = -1.0


func _on_signal(sig: String, v: Variant, old: Variant) -> void:
	if phase != Phase.ACTIVE:
		return
	var motor := SignalManager.is_on("motor")
	match sig:
		"plc_online":
			if v:
				if old == false:
					# El PLC vuelve tras un corte (p. ej. un Upload desde el Editor): programa nuevo,
					# así que las pruebas fallidas se vuelven a ejecutar solas.
					var any_failed := false
					for it in ChecklistManager.items:
						if it["status"] == CL.Status.FAILED:
							any_failed = true
					if any_failed:
						_reset_timers()
						ChecklistManager.reset(true)
						AlarmManager.log_event("PLC reconectado (¿programa nuevo?): pruebas fallidas reiniciadas")
				_mark("plc_online", CL.Status.PASSED, "datos del PLC recibidos")
				if _has("no_autostart") and _st("no_autostart") == CL.Status.PENDING:
					if motor:
						# Estado heredado de antes: se para la cinta y la prueba empieza desde parado.
						PLCBridge.send_command("stop")
						_wait_stop_t = 0.0
						_mark("no_autostart", CL.Status.RUNNING, "parando la cinta para empezar desde parado…")
					else:
						_noauto_t = 0.0
						_mark("no_autostart", CL.Status.RUNNING, "observando 3 s…")
			else:
				if _has("no_autostart") and _st("no_autostart") == CL.Status.RUNNING:
					_mark("no_autostart", CL.Status.PENDING)
				if _st("plc_online") == CL.Status.PASSED:
					_mark("plc_online", CL.Status.FAILED, "se perdió la comunicación (¿Upload en curso? al volver se reinician las pruebas)")
		"cmd_start":
			if old == 0 and v == 1 and PLCBridge.online:
				_mark("start_detected", CL.Status.PASSED, "CMD_Start 0 → 1")
				if mission.get("checklist") == "m02":
					_on_start_m02(motor)
				elif _st("seal_in") != CL.Status.PASSED:
					_start_t = 0.0
					_release_t = -1.0
					_mark("seal_in", CL.Status.RUNNING, "esperando a que el PLC active Motor…")
			elif old == 1 and v == 0 and _st("seal_in") == CL.Status.RUNNING and motor:
				_release_t = 0.0
				_mark("seal_in", CL.Status.RUNNING, "START soltado: ¿sigue el motor en marcha?")
		"cmd_stop":
			if old == 0 and v == 1:
				if SignalManager.is_on("warning_horn") and not motor and _has("stop_cancels"):
					_cancel_t = 0.0
					_start_t = -1.0
					_mark("stop_cancels", CL.Status.RUNNING, "STOP durante el aviso: ¿se cancela?")
				elif motor:
					_stop_t = 0.0
					_mark("stop_stops", CL.Status.RUNNING, "STOP pulsado con la cinta en marcha…")
				elif _st("stop_stops") != CL.Status.PASSED:
					_mark("stop_stops", CL.Status.PENDING, "pulsa STOP con la cinta en marcha")
		"warning_horn":
			if v and _start_t >= 0.0 and not motor:
				_mark("horn_on", CL.Status.PASSED, "baliza ámbar ON con el motor parado")
		"motor":
			_on_motor(bool(v))


func _on_start_m02(motor: bool) -> void:
	if motor:
		return
	_start_t = 0.0
	_cancel_t = -1.0
	if _st("horn_on") != CL.Status.PASSED:
		_mark("horn_on", CL.Status.RUNNING, "¿suena el aviso?")
	if _st("no_early_start") != CL.Status.PASSED:
		_mark("no_early_start", CL.Status.RUNNING, "el motor no debe arrancar todavía…")
	if _st("starts_after_3s") != CL.Status.PASSED:
		_mark("starts_after_3s", CL.Status.RUNNING, "esperando 3 s…")


func _on_motor(on: bool) -> void:
	if mission.get("checklist") == "m02":
		if on and _start_t >= 0.0:
			var t := _start_t
			_start_t = -1.0
			if t < 2.5:
				_mark("no_early_start", CL.Status.FAILED, "el motor arrancó a los %.1f s: falta el aviso de 3 s (¿arrancas con START en vez de con T_Warning.Q?)" % t)
				_mark("starts_after_3s", CL.Status.FAILED, "arrancó demasiado pronto (%.1f s)" % t)
			else:
				_mark("no_early_start", CL.Status.PASSED, "motor parado durante el aviso")
				_mark("starts_after_3s", CL.Status.PASSED, "arrancó a los %.1f s" % t)
		if on and _cancel_t >= 0.0:
			_cancel_t = -1.0
			_mark("stop_cancels", CL.Status.FAILED, "el motor arrancó aunque se pulsó STOP durante el aviso")
	else:
		if on and _has("no_autostart") and _st("no_autostart") == CL.Status.RUNNING and _start_t < 0.0:
			_mark("no_autostart", CL.Status.FAILED, "Motor se activó sin orden de marcha")
		if on and _st("seal_in") == CL.Status.RUNNING and _start_t >= 0.0:
			_start_t = -1.0
			if int(SignalManager.get_value("cmd_start", 0)) == 0:
				_release_t = 0.0
			_mark("seal_in", CL.Status.RUNNING, "Motor ON: suelta START…" if _release_t < 0.0 else "START soltado: ¿sigue el motor en marcha?")
		if not on and _release_t >= 0.0 and int(SignalManager.get_value("cmd_stop", 0)) == 0:
			_release_t = -1.0
			_mark("seal_in", CL.Status.FAILED, "el motor se paró al soltar START: falta la autorretención (OR Motor)")
	if not on and _st("stop_stops") == CL.Status.RUNNING:
		_stop_t = -1.0
		_mark("stop_stops", CL.Status.PASSED, "Motor OFF tras STOP")


func _process(delta: float) -> void:
	if phase == Phase.LOADING and Time.get_ticks_msec() / 1000.0 - _loading_since > LOAD_TIMEOUT_S:
		# Nunca esperar indefinidamente: se desbloquea y se explica qué falla.
		phase = Phase.ACTIVE
		_settle_t = -1.0
		program_state.emit("error", "La carga del programa no terminó en %d s (¿OpenPLC Runtime apagado?). Revisa ● PLC OFFLINE y pulsa ⟲ Reiniciar." % int(LOAD_TIMEOUT_S))
		AlarmManager.log_event("La carga del programa no terminó a tiempo", "alarm")
		lab_problem.emit("runtime")
		return
	if phase != Phase.ACTIVE or not PLCBridge.online:
		return
	var motor := SignalManager.is_on("motor")
	if _settle_t >= 0.0:
		_settle_t -= delta
		if _settle_t < 0.0:
			_begin_tests()
		return
	if _wait_stop_t >= 0.0:
		_wait_stop_t += delta
		if not motor:
			_wait_stop_t = -1.0
			_noauto_t = 0.0
			_mark("no_autostart", CL.Status.RUNNING, "cinta parada: observando 3 s…")
		elif _wait_stop_t > 3.0:
			_wait_stop_t = -1.0
			_mark("no_autostart", CL.Status.FAILED, "no se consiguió parar la cinta con STOP (¿falta AND Run_Permit?)")
		return
	if mission.get("checklist") == "m02":
		_process_m02(delta, motor)
	else:
		_process_m01(delta, motor)
	if _stop_t >= 0.0:
		_stop_t += delta
		if _stop_t > 1.0 and motor:
			_stop_t = -1.0
			_mark("stop_stops", CL.Status.FAILED, "STOP no detuvo la cinta en 1 s (¿falta AND Run_Permit?)")
	if ChecklistManager.all_passed():
		_complete()


func _process_m01(delta: float, motor: bool) -> void:
	if _st("no_autostart") == CL.Status.RUNNING:
		_noauto_t += delta
		if _noauto_t >= 3.0:
			_mark("no_autostart", CL.Status.PASSED, "Motor = FALSE durante 3 s")
	if _start_t >= 0.0:
		_start_t += delta
		if _start_t > 5.0 and not motor:
			_start_t = -1.0
			_mark("seal_in", CL.Status.FAILED, "el PLC no activó Motor tras START (¿falta la lógica del motor?)")
	if _release_t >= 0.0:
		_release_t += delta
		if _release_t >= 1.0 and motor:
			_release_t = -1.0
			_mark("seal_in", CL.Status.PASSED, "Motor sigue ON tras soltar START")
	if _st("lamp_mirrors") != CL.Status.PASSED and _st("lamp_mirrors") != CL.Status.FAILED:
		if SignalManager.is_on("run_lamp") == motor:
			_mismatch_t = 0.0
			if motor:
				_lamp_on_t += delta
			else:
				_lamp_off_t += delta
			if _lamp_on_t >= 2.0 and _lamp_off_t >= 2.0:
				_mark("lamp_mirrors", CL.Status.PASSED, "H1 coincide con Motor (ON y OFF)")
			elif _lamp_on_t > 0.0:
				_mark("lamp_mirrors", CL.Status.RUNNING, "ON %.1f s / OFF %.1f s" % [minf(_lamp_on_t, 2.0), minf(_lamp_off_t, 2.0)])
		else:
			_mismatch_t += delta
			if _mismatch_t > 0.5:
				_mark("lamp_mirrors", CL.Status.FAILED, "Run_Lamp = %s pero Motor = %s: el piloto miente" % [str(not motor).to_upper(), str(motor).to_upper()])


func _process_m02(delta: float, motor: bool) -> void:
	if _start_t >= 0.0:
		_start_t += delta
		if _start_t > 1.0 and _st("horn_on") == CL.Status.RUNNING and not SignalManager.is_on("warning_horn"):
			_mark("horn_on", CL.Status.FAILED, "tras START no se activó Warning_Horn (¿Warning_Horn := Start_Request AND NOT Motor?)")
		if _start_t > 5.0 and not motor:
			_start_t = -1.0
			_mark("starts_after_3s", CL.Status.FAILED, "el motor no arrancó tras el aviso (¿Motor := (T_Warning.Q OR Motor) AND Run_Permit?)")
			if _st("no_early_start") == CL.Status.RUNNING:
				_mark("no_early_start", CL.Status.PASSED, "motor parado durante el aviso")
	if _cancel_t >= 0.0:
		_cancel_t += delta
		if _cancel_t > 0.5 and SignalManager.is_on("warning_horn"):
			_cancel_t = -1.0
			_mark("stop_cancels", CL.Status.FAILED, "el aviso siguió sonando tras STOP (¿Start_Request ... AND Run_Permit?)")
		elif _cancel_t >= 4.0:
			_cancel_t = -1.0
			_mark("stop_cancels", CL.Status.PASSED, "aviso cancelado y el motor no arrancó")


func _complete() -> void:
	phase = Phase.COMPLETED
	stars = 3
	if STARS_ENABLED:
		stars = 1 if solution_seen else (2 if hints_used > 0 else 3)
	CheckpointManager.save_checkpoint(mission_id, {
		"completed": true, "title": "%s %s" % [mission["code"], mission["title"]], "stars": stars,
		"hints_used": hints_used, "solution_seen": solution_seen, "checklist": ChecklistManager.snapshot()})
	checkpoint_time = str(CheckpointManager.get_checkpoint(mission_id).get("saved_at", ""))
	AlarmManager.log_event("★ MISIÓN %s SUPERADA — checkpoint guardado" % mission["code"], "ok")
	mission_completed.emit(mission_id, false)
