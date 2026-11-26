extends CanvasLayer
## HMIManager: misión + checklist (arriba izquierda), historial de eventos
## (arriba derecha), indicador PLC ONLINE/OFFLINE y pantalla "Misión superada".

const CL := preload("res://scripts/core/checklist_manager.gd")
const ICON := {CL.Status.PENDING: "○", CL.Status.RUNNING: "◐", CL.Status.PASSED: "✔", CL.Status.FAILED: "✘"}
const COLOR := {
	CL.Status.PENDING: Color(0.7, 0.7, 0.7), CL.Status.RUNNING: Color(1.0, 0.75, 0.2),
	CL.Status.PASSED: Color(0.35, 1.0, 0.45), CL.Status.FAILED: Color(1.0, 0.4, 0.35),
}
const LEVEL_COLOR := {"info": "#d0d0d0", "ok": "#6cff7a", "warn": "#ffc040", "alarm": "#ff6a5a"}

var _online_badge: Label
var _item_rows := {}            # id -> {"label": Label, "detail": Label}
var _log: RichTextLabel
var _log_panel: PanelContainer
var _done_panel: PanelContainer
var _done_text: Label
var _btn_retry_failed: Button
var _confirm: ConfirmationDialog


func _ready() -> void:
	_build_mission_panel()
	_build_log_panel()
	_build_done_panel()
	ChecklistManager.item_changed.connect(_on_item_changed)
	ChecklistManager.list_reset.connect(_refresh_all)
	AlarmManager.event_added.connect(_on_event)
	PLCBridge.online_changed.connect(_on_online)
	MissionManager.mission_completed.connect(_on_completed)
	MissionManager.mission_reset.connect(func() -> void: _done_panel.visible = false)
	for e in AlarmManager.events:
		_on_event(e)
	_refresh_all()
	_on_online(PLCBridge.online)


func set_cabinet_view(on: bool) -> void:
	_log_panel.visible = not on


# ------------------------------------------------------------------ paneles
func _panel(preset: int) -> VBoxContainer:
	var p := PanelContainer.new()
	add_child(p)
	p.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_KEEP_SIZE, 16)
	if preset == Control.PRESET_TOP_RIGHT:
		p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	p.add_child(box)
	return box


func _label(parent: Node, text := "", size := 14, color := Color(0.9, 0.9, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _build_mission_panel() -> void:
	var box := _panel(Control.PRESET_TOP_LEFT)
	box.custom_minimum_size = Vector2(360, 0)
	var head := HBoxContainer.new()
	box.add_child(head)
	_label(head, "MISIÓN 01 · Fase 1", 17, Color(1, 0.85, 0.4))
	_online_badge = _label(head, "", 15)
	_label(box, "Puesta en marcha de la línea 01", 13, Color(0.8, 0.8, 0.8))
	for it in ChecklistManager.items:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		box.add_child(row)
		var l := _label(row, "", 15)
		l.tooltip_text = it["hint"]
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		var d := _label(row, "", 11, Color(0.65, 0.65, 0.65))
		_item_rows[it["id"]] = {"label": l, "detail": d}
	_btn_retry_failed = Button.new()
	_btn_retry_failed.text = "↻ Repetir pruebas fallidas"
	_btn_retry_failed.pressed.connect(func() -> void: MissionManager.retry_tests(true))
	box.add_child(_btn_retry_failed)


func _build_log_panel() -> void:
	var box := _panel(Control.PRESET_TOP_RIGHT)
	_log_panel = box.get_parent() as PanelContainer
	_label(box, "HISTORIAL DE EVENTOS", 15, Color(1, 0.85, 0.4))
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(400, 230)
	_log.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_log)


func _build_done_panel() -> void:
	_done_panel = PanelContainer.new()
	add_child(_done_panel)
	_done_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_done_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_done_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.08, 0.95)
	sb.border_color = Color(0.35, 1.0, 0.45)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(20)
	_done_panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_done_panel.add_child(box)
	var t := _label(box, "★ MISIÓN SUPERADA ★", 30, Color(0.4, 1, 0.5))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_done_text = _label(box, "", 15)
	_done_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var b_close := Button.new()
	b_close.text = "Seguir"
	b_close.pressed.connect(func() -> void: _done_panel.visible = false)
	row.add_child(b_close)
	var b_retry := Button.new()
	b_retry.text = "↻ Repetir prueba"
	b_retry.tooltip_text = "Vuelve a ejecutar todas las comprobaciones. El checkpoint se conserva."
	b_retry.pressed.connect(func() -> void: MissionManager.retry_tests(false))
	row.add_child(b_retry)
	var b_restart := Button.new()
	b_restart.text = "⟲ Reiniciar misión"
	b_restart.pressed.connect(func() -> void: _confirm.popup_centered())
	row.add_child(b_restart)
	_done_panel.visible = false

	_confirm = ConfirmationDialog.new()
	_confirm.title = "Reiniciar misión"
	_confirm.dialog_text = "Se perderá:\n • el checkpoint \"Misión 01 superada\"\n • el estado del checklist (todo vuelve a pendiente)\n\nEl programa del PLC y el cableado no cambian.\n¿Reiniciar la misión?"
	_confirm.ok_button_text = "Reiniciar"
	_confirm.cancel_button_text = "Cancelar"
	_confirm.confirmed.connect(func() -> void: MissionManager.restart_mission())
	add_child(_confirm)


# ------------------------------------------------------------------ eventos
func _on_item_changed(id: String) -> void:
	var it := ChecklistManager.get_item(id)
	var row: Dictionary = _item_rows.get(id, {})
	if row.is_empty():
		return
	var st: int = it["status"]
	row["label"].text = "%s  %s  [%s]" % [ICON[st], it["title"], CL.STATUS_TEXT[st]]
	row["label"].add_theme_color_override("font_color", COLOR[st])
	row["detail"].text = "     " + (it["detail"] if it["detail"] != "" else it["hint"])
	var any_failed := false
	for i in ChecklistManager.items:
		if i["status"] == CL.Status.FAILED:
			any_failed = true
	_btn_retry_failed.visible = any_failed


func _refresh_all() -> void:
	for it in ChecklistManager.items:
		_on_item_changed(it["id"])


func _on_event(e: Dictionary) -> void:
	var col: String = LEVEL_COLOR.get(e["level"], "#d0d0d0")
	_log.append_text("[color=#8a8a8a]%s[/color] [color=%s]%s[/color]\n" % [e["time"], col, e["text"]])


func _on_online(online: bool) -> void:
	_online_badge.text = "   ● PLC ONLINE" if online else "   ● PLC OFFLINE"
	_online_badge.add_theme_color_override("font_color", Color(0.35, 1, 0.45) if online else Color(1, 0.35, 0.3))


func _on_completed(_id: String, restored: bool) -> void:
	_done_text.text = ("Restaurada desde el checkpoint del %s" if restored else "Checkpoint guardado (%s)") % MissionManager.checkpoint_time
	_done_text.text += "\nTodas las pruebas funcionales superadas: la línea 01 arranca, se mantiene, para y señaliza bien."
	_done_panel.visible = true
