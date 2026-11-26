extends Node
## MissionManager (autoload): Misión 01 "Puesta en marcha de la línea 01 — Fase 1".
## Valida cada prueba OBSERVANDO señales reales del PLC (no por pulsar botones):
## si el programa está mal hecho, la prueba falla con una explicación.

signal mission_completed(mission_id: String, restored: bool)
signal mission_reset

const CL := preload("res://scripts/core/checklist_manager.gd")
const MISSION_ID := "m01_line01_phase1"
const TITLE := "Misión 01 — Puesta en marcha de la línea 01 · Fase 1"
const GOAL := "Programa cargado: 01_start_stop (o 02_start_warning). Arranca y para la cinta para validar cada prueba."

const ITEMS := [
	{"id": "plc_online", "title": "PLC online",
		"hint": "La pasarela recibe datos frescos del PLC"},
	{"id": "no_autostart", "title": "La cinta no arranca sola",
		"hint": "3 s tras conectar: Motor = FALSE sin orden de marcha"},
	{"id": "start_detected", "title": "START detectado",
		"hint": "CMD_Start pasa de 0 a 1"},
	{"id": "seal_in", "title": "Autorretención",
		"hint": "Tras soltar START, Motor sigue TRUE ≥ 1 s"},
	{"id": "stop_stops", "title": "STOP detiene la cinta",
		"hint": "Con Motor TRUE, CMD_Stop = 1 → Motor FALSE en < 1 s"},
	{"id": "lamp_mirrors", "title": "Piloto verde = estado real",
		"hint": "Run_Lamp = Motor: 2 s ON y 2 s OFF, sin discrepancias > 0,5 s"},
]

const NOAUTO_S := 3.0
const SEAL_S := 1.0
const START_TIMEOUT_S := 5.0   # admite el aviso de 3 s del programa 02
const STOP_TIMEOUT_S := 1.0
const LAMP_OK_S := 2.0
const LAMP_MISMATCH_S := 0.5

var completed := false
var restored := false
var checkpoint_time := ""

var _noauto_t := 0.0
var _start_t := -1.0          # tiempo desde START, esperando a que arranque el motor
var _release_t := -1.0        # tiempo desde que se soltó START con el motor en marcha
var _stop_t := -1.0
var _lamp_on_t := 0.0
var _lamp_off_t := 0.0
var _mismatch_t := 0.0


func _ready() -> void:
	ChecklistManager.setup(ITEMS)
	SignalManager.signal_changed.connect(_on_signal)
	var cp := CheckpointManager.get_checkpoint(MISSION_ID)
	if bool(cp.get("completed", false)):
		completed = true
		restored = true
		checkpoint_time = str(cp.get("saved_at", ""))
		for it in ITEMS:
			ChecklistManager.set_status(it["id"], CL.Status.PASSED, "restaurado del checkpoint")
		AlarmManager.log_event("Checkpoint cargado: %s (superada el %s)" % [TITLE, checkpoint_time], "ok")
		mission_completed.emit.call_deferred(MISSION_ID, true)
	else:
		AlarmManager.log_event("Misión cargada: %s" % TITLE)


func _st(id: String) -> int:
	return ChecklistManager.status_of(id)


func _mark(id: String, status: int, detail := "") -> void:
	ChecklistManager.set_status(id, status, detail)


func _on_signal(sig: String, v: Variant, old: Variant) -> void:
	if completed:
		return
	match sig:
		"plc_online":
			if v:
				_mark("plc_online", CL.Status.PASSED, "datos del PLC recibidos")
				if _st("no_autostart") == CL.Status.PENDING:
					if SignalManager.is_on("motor"):
						_mark("no_autostart", CL.Status.FAILED, "la cinta ya estaba en marcha al cargar: pulsa STOP y 'Repetir pruebas fallidas'")
					else:
						_noauto_t = 0.0
						_mark("no_autostart", CL.Status.RUNNING, "observando 3 s…")
			else:
				if _st("no_autostart") == CL.Status.RUNNING:
					_mark("no_autostart", CL.Status.PENDING)
				if _st("plc_online") == CL.Status.PASSED:
					_mark("plc_online", CL.Status.FAILED, "se perdió la comunicación con el PLC")
		"cmd_start":
			if old == 0 and v == 1 and PLCBridge.online:
				_mark("start_detected", CL.Status.PASSED, "CMD_Start 0 → 1")
				if _st("seal_in") != CL.Status.PASSED:
					_start_t = 0.0
					_release_t = -1.0
					_mark("seal_in", CL.Status.RUNNING, "esperando a que el PLC active Motor…")
			elif old == 1 and v == 0 and _st("seal_in") == CL.Status.RUNNING and SignalManager.is_on("motor"):
				_release_t = 0.0
				_mark("seal_in", CL.Status.RUNNING, "START soltado: ¿sigue el motor en marcha?")
		"cmd_stop":
			if old == 0 and v == 1:
				if SignalManager.is_on("motor"):
					_stop_t = 0.0
					_mark("stop_stops", CL.Status.RUNNING, "STOP pulsado con la cinta en marcha…")
				elif _st("stop_stops") != CL.Status.PASSED:
					_mark("stop_stops", CL.Status.PENDING, "pulsa STOP con la cinta en marcha")
		"motor":
			if v and _st("no_autostart") == CL.Status.RUNNING and _start_t < 0.0:
				_mark("no_autostart", CL.Status.FAILED, "Motor se activó sin orden de marcha")
			if v and _st("seal_in") == CL.Status.RUNNING and _start_t >= 0.0:
				_start_t = -1.0
				if int(SignalManager.get_value("cmd_start", 0)) == 0:
					_release_t = 0.0
				_mark("seal_in", CL.Status.RUNNING, "Motor ON: suelta START…" if _release_t < 0.0 else "START soltado: ¿sigue el motor en marcha?")
			if not v and _release_t >= 0.0 and int(SignalManager.get_value("cmd_stop", 0)) == 0:
				_release_t = -1.0
				_mark("seal_in", CL.Status.FAILED, "el motor se paró al soltar START: falta la autorretención (OR Motor)")
			if not v and _st("stop_stops") == CL.Status.RUNNING:
				_stop_t = -1.0
				_mark("stop_stops", CL.Status.PASSED, "Motor OFF tras STOP")


func _process(delta: float) -> void:
	if completed or not PLCBridge.online:
		return
	var motor := SignalManager.is_on("motor")
	# 1. La cinta no arranca sola
	if _st("no_autostart") == CL.Status.RUNNING:
		_noauto_t += delta
		if _noauto_t >= NOAUTO_S:
			_mark("no_autostart", CL.Status.PASSED, "Motor = FALSE durante 3 s")
	# 2. START -> el PLC debe activar Motor
	if _start_t >= 0.0:
		_start_t += delta
		if _start_t > START_TIMEOUT_S and not motor:
			_start_t = -1.0
			_mark("seal_in", CL.Status.FAILED, "el PLC no activó Motor tras START (¿salida equivocada o falta la lógica?)")
	# 3. Autorretención: motor sigue ON tras soltar START
	if _release_t >= 0.0:
		_release_t += delta
		if _release_t >= SEAL_S and motor:
			_release_t = -1.0
			_mark("seal_in", CL.Status.PASSED, "Motor sigue ON tras soltar START")
	# 4. STOP debe parar en < 1 s
	if _stop_t >= 0.0:
		_stop_t += delta
		if _stop_t > STOP_TIMEOUT_S and motor:
			_stop_t = -1.0
			_mark("stop_stops", CL.Status.FAILED, "STOP no detuvo la cinta en 1 s")
	# 5. Piloto verde = estado real
	if _st("lamp_mirrors") != CL.Status.PASSED and _st("lamp_mirrors") != CL.Status.FAILED:
		if SignalManager.is_on("run_lamp") == motor:
			_mismatch_t = 0.0
			if motor:
				_lamp_on_t += delta
			else:
				_lamp_off_t += delta
			if _lamp_on_t >= LAMP_OK_S and _lamp_off_t >= LAMP_OK_S:
				_mark("lamp_mirrors", CL.Status.PASSED, "H1 coincide con Motor (ON y OFF)")
			elif _lamp_on_t > 0.0:
				_mark("lamp_mirrors", CL.Status.RUNNING, "ON %.1f s / OFF %.1f s" % [minf(_lamp_on_t, LAMP_OK_S), minf(_lamp_off_t, LAMP_OK_S)])
		else:
			_mismatch_t += delta
			if _mismatch_t > LAMP_MISMATCH_S:
				_mark("lamp_mirrors", CL.Status.FAILED, "Run_Lamp = %s pero Motor = %s" % [str(not motor).to_upper(), str(motor).to_upper()])
	# 6. ¿Todo correcto?
	if ChecklistManager.all_passed():
		_complete()


func _complete() -> void:
	completed = true
	CheckpointManager.save_checkpoint(MISSION_ID, {"completed": true, "title": TITLE, "checklist": ChecklistManager.snapshot()})
	checkpoint_time = str(CheckpointManager.get_checkpoint(MISSION_ID).get("saved_at", ""))
	AlarmManager.log_event("★ MISIÓN SUPERADA — checkpoint guardado", "ok")
	mission_completed.emit(MISSION_ID, false)


func _reset_timers() -> void:
	_noauto_t = 0.0
	_start_t = -1.0
	_release_t = -1.0
	_stop_t = -1.0
	_lamp_on_t = 0.0
	_lamp_off_t = 0.0
	_mismatch_t = 0.0


func retry_tests(only_failed := false) -> void:
	## "Repetir prueba": vuelve a ejecutar las comprobaciones. El checkpoint se conserva.
	completed = false
	restored = false
	_reset_timers()
	ChecklistManager.reset(only_failed)
	AlarmManager.log_event("Repetir %s" % ("pruebas fallidas" if only_failed else "todas las pruebas (checkpoint conservado)"))
	mission_reset.emit()
	if PLCBridge.online:
		_on_signal("plc_online", true, false)


func restart_mission() -> void:
	## "Reiniciar misión": borra el checkpoint y empieza de cero.
	CheckpointManager.clear(MISSION_ID)
	checkpoint_time = ""
	AlarmManager.log_event("Misión reiniciada: checkpoint borrado", "warn")
	retry_tests(false)
