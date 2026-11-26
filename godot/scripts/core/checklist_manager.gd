extends Node
## ChecklistManager (autoload): lista de pruebas funcionales de la misión.
## Un elemento no se valida por estar colocado: se valida por funcionar.

enum Status { PENDING, RUNNING, PASSED, FAILED }

signal item_changed(id: String)
signal list_reset

const STATUS_TEXT := {
	Status.PENDING: "pendiente", Status.RUNNING: "en curso",
	Status.PASSED: "correcto", Status.FAILED: "fallido",
}

var items: Array = []   # [{id, title, hint, status, detail}]


func setup(defs: Array) -> void:
	items.clear()
	for d in defs:
		items.append({"id": d["id"], "title": d["title"], "hint": d.get("hint", ""),
			"status": Status.PENDING, "detail": ""})
	list_reset.emit()


func get_item(id: String) -> Dictionary:
	for it in items:
		if it["id"] == id:
			return it
	return {}


func status_of(id: String) -> int:
	return int(get_item(id).get("status", Status.PENDING))


func set_status(id: String, status: int, detail := "") -> void:
	var it := get_item(id)
	if it.is_empty():
		return
	if it["status"] == status and it["detail"] == detail:
		return
	it["status"] = status
	it["detail"] = detail
	item_changed.emit(id)
	if status == Status.PASSED:
		AlarmManager.log_event("✔ Prueba superada: %s" % it["title"], "ok")
	elif status == Status.FAILED:
		AlarmManager.log_event("✘ Prueba fallida: %s — %s" % [it["title"], detail], "alarm")


func reset(only_failed := false) -> void:
	for it in items:
		if not only_failed or it["status"] == Status.FAILED:
			it["status"] = Status.PENDING
			it["detail"] = ""
	list_reset.emit()


func all_passed() -> bool:
	for it in items:
		if it["status"] != Status.PASSED:
			return false
	return not items.is_empty()


func snapshot() -> Dictionary:
	var out := {}
	for it in items:
		out[it["id"]] = STATUS_TEXT[it["status"]]
	return out
