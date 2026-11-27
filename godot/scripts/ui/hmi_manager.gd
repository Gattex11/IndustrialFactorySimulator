extends CanvasLayer
## HMIManager: selector de misiones + briefing, panel de misión con checklist,
## historial de eventos, variables, pistas, solución y pantalla "Misión superada".

const CL := preload("res://scripts/core/checklist_manager.gd")
const Catalog := preload("res://scripts/core/mission_catalog.gd")
const EditorLauncher := preload("res://scripts/core/editor_launcher.gd")
const EnvReader := preload("res://scripts/core/env_reader.gd")
const Lab := preload("res://scripts/core/lab_launcher.gd")

## Modo aprendizaje: todas las misiones se pueden elegir (las no desbloqueadas muestran 🔒 como aviso).
const LEARNING_MODE := true

const ICON := {CL.Status.PENDING: "○", CL.Status.RUNNING: "◐", CL.Status.PASSED: "✔", CL.Status.FAILED: "✘"}
const COLOR := {
	CL.Status.PENDING: Color(0.7, 0.7, 0.7), CL.Status.RUNNING: Color(1.0, 0.75, 0.2),
	CL.Status.PASSED: Color(0.35, 1.0, 0.45), CL.Status.FAILED: Color(1.0, 0.4, 0.35),
}
const LEVEL_COLOR := {"info": "#d0d0d0", "ok": "#6cff7a", "warn": "#ffc040", "alarm": "#ff6a5a"}

var _mission_title: Label
var _online_badge: Label
var _program_line: Label
var _rows_box: VBoxContainer
var _item_rows := {}
var _btn_retry_failed: Button
var _log: RichTextLabel
var _log_panel: PanelContainer

var _select_panel: PanelContainer
var _select_list: VBoxContainer
var _select_text: RichTextLabel
var _select_id := ""

var _done_panel: PanelContainer
var _done_text: Label
var _btn_next: Button

var _dlg_vars: AcceptDialog
var _dlg_editor: AcceptDialog
var _cred_panel: PanelContainer
var _cred_box: VBoxContainer
var _cred_status: Label
var _pw_label: Label
var _pw_value := ""
var _pw_visible := false
var _dlg_hint: AcceptDialog
var _dlg_solution: AcceptDialog
var _confirm_restart: ConfirmationDialog
var _ask_fresh: ConfirmationDialog
var _lab_panel: PanelContainer
var _lab_rows: VBoxContainer
var _lab_msg: Label
var _lab_check_t := 0.0
var _lab_dismissed := false
var _startup_t := 0.0


func _ready() -> void:
	_build_mission_panel()
	_build_log_panel()
	_build_select_panel()
	_build_done_panel()
	_build_dialogs()
	_build_credentials_panel()
	_build_lab_panel()
	MissionManager.lab_problem.connect(func(_r: String) -> void: _open_lab_panel())
	PLCBridge.login_result.connect(_on_login_result)
	ChecklistManager.item_changed.connect(_on_item_changed)
	ChecklistManager.list_reset.connect(_rebuild_rows)
	AlarmManager.event_added.connect(_on_event)
	PLCBridge.online_changed.connect(_on_online)
	MissionManager.mission_completed.connect(_on_completed)
	MissionManager.mission_reset.connect(func() -> void: _done_panel.visible = false)
	MissionManager.program_state.connect(_on_program_state)
	for e in AlarmManager.events:
		_on_event(e)
	_on_online(PLCBridge.online)
	PLCBridge.online_changed.connect(_on_online_lab)
	_open_selector()   # lo primero al entrar: la misión. El acceso al PLC está en 🛠️ Abrir OpenPLC Editor
	for arg in OS.get_cmdline_user_args():   # p. ej.: Godot.exe --path . -- --mission=m01b_find_bug
		if arg == "--editor-panel":   # solo para capturas/pruebas: muestra el panel sin lanzar el Editor
			_select_id = Catalog.MISSIONS[0]["id"]
			_open_credentials.call_deferred(_project_path(), {"already_running": true})
		if arg.begins_with("--mission="):
			_select(arg.trim_prefix("--mission="))
			_start_selected.call_deferred()


func set_cabinet_view(on: bool) -> void:
	_log_panel.visible = not on


# ------------------------------------------------------------------ helpers
func _panel_at(preset: int) -> VBoxContainer:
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


func _button(parent: Node, text: String, cb: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _rich(parent: Node, size: Vector2) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.custom_minimum_size = size
	r.add_theme_font_size_override("normal_font_size", 15)
	r.add_theme_font_size_override("bold_font_size", 15)
	r.add_theme_font_size_override("mono_font_size", 14)
	parent.add_child(r)
	return r


func _dialog(title: String, size: Vector2i) -> AcceptDialog:
	var d := AcceptDialog.new()
	d.title = title
	d.size = size
	d.ok_button_text = "Cerrar"
	add_child(d)
	return d


# ------------------------------------------------------------------ panel de misión
func _build_mission_panel() -> void:
	var box := _panel_at(Control.PRESET_TOP_LEFT)
	box.custom_minimum_size = Vector2(380, 0)
	var head := HBoxContainer.new()
	box.add_child(head)
	_mission_title = _label(head, "Elige una misión", 17, Color(1, 0.85, 0.4))
	_online_badge = _label(head, "", 14)
	_online_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_online_badge.tooltip_text = "Estado del laboratorio (Runtime, pasarela, PLC) — haz clic"
	_online_badge.gui_input.connect(_on_badge_input)
	_program_line = _label(box, "", 12, Color(0.75, 0.85, 1.0))
	_program_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_program_line.custom_minimum_size = Vector2(380, 0)
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 0)
	box.add_child(_rows_box)
	_btn_retry_failed = _button(box, "↻ Repetir pruebas fallidas", func() -> void: MissionManager.retry_tests(true))
	_btn_retry_failed.visible = false
	var row1 := HBoxContainer.new()
	box.add_child(row1)
	_button(row1, "☰ Misiones", _open_selector, "Elegir otra misión")
	_button(row1, "📋 Misión", func() -> void: _open_selector(MissionManager.mission_id), "Ver el encargo y los pasos")
	_button(row1, "📋 Variables", _show_vars, "Variables que hay que usar y por qué PB_ y CMD_ van separados")
	var row2 := HBoxContainer.new()
	box.add_child(row2)
	_button(row2, "💡 Pista", _show_hint, "Pistas progresivas (3 niveles)")
	_button(row2, "📖 Solución", _show_solution, "Código solución explicado línea a línea")
	_button(row2, "⟲ Reiniciar", _ask_restart, "Reiniciar la misión desde cero")
	var row3 := HBoxContainer.new()
	box.add_child(row3)
	_button(row3, "🛠️ Abrir OpenPLC Editor", _open_editor, "Abre el Editor y muestra la ruta del proyecto y el usuario/contraseña del Runtime")


func _rebuild_rows() -> void:
	for c in _rows_box.get_children():
		c.queue_free()
	_item_rows.clear()
	for it in ChecklistManager.items:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		_rows_box.add_child(row)
		var l := _label(row, "", 15)
		l.tooltip_text = it["hint"]
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		var d := _label(row, "", 11, Color(0.65, 0.65, 0.65))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(380, 0)
		_item_rows[it["id"]] = {"label": l, "detail": d}
		_on_item_changed(it["id"])
	_update_retry_button()


func _on_item_changed(id: String) -> void:
	var it := ChecklistManager.get_item(id)
	var row: Dictionary = _item_rows.get(id, {})
	if row.is_empty() or it.is_empty():
		return
	var st: int = it["status"]
	row["label"].text = "%s  %s  [%s]" % [ICON[st], it["title"], CL.STATUS_TEXT[st]]
	row["label"].add_theme_color_override("font_color", COLOR[st])
	row["detail"].text = "     " + (it["detail"] if it["detail"] != "" else it["hint"])
	_update_retry_button()


func _update_retry_button() -> void:
	var any_failed := false
	for i in ChecklistManager.items:
		if i["status"] == CL.Status.FAILED:
			any_failed = true
	_btn_retry_failed.visible = any_failed


func _on_online(online: bool) -> void:
	_online_badge.text = "   ● PLC ONLINE" if online else "   ● PLC OFFLINE  ⓘ"
	_online_badge.add_theme_color_override("font_color", Color(0.35, 1, 0.45) if online else Color(1, 0.35, 0.3))


func _on_program_state(state: String, detail: String) -> void:
	var icon: String = {"loading": "⏳", "ok": "✔", "error": "⚠", "waiting": "🔌"}.get(state, "")
	_program_line.text = "%s %s" % [icon, detail.left(200)]
	_program_line.add_theme_color_override("font_color", {"loading": Color(1, 0.8, 0.3), "ok": Color(0.5, 1, 0.6)}.get(state, Color(1, 0.5, 0.4)))


# ------------------------------------------------------------------ historial
func _build_log_panel() -> void:
	var box := _panel_at(Control.PRESET_TOP_RIGHT)
	_log_panel = box.get_parent() as PanelContainer
	_label(box, "HISTORIAL DE EVENTOS", 15, Color(1, 0.85, 0.4))
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(400, 230)
	_log.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_log)


func _on_event(e: Dictionary) -> void:
	var col: String = LEVEL_COLOR.get(e["level"], "#d0d0d0")
	_log.append_text("[color=#8a8a8a]%s[/color] [color=%s]%s[/color]\n" % [e["time"], col, e["text"]])


# ------------------------------------------------------------------ selector + briefing
func _build_select_panel() -> void:
	_select_panel = PanelContainer.new()
	add_child(_select_panel)
	_select_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_select_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_select_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.1, 0.13, 0.97)
	sb.border_color = Color(1, 0.8, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(16)
	_select_panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_select_panel.add_child(v)
	_label(v, "MODO TÉCNICO — elige tu encargo", 22, Color(1, 0.85, 0.4))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_select_list = VBoxContainer.new()
	_select_list.custom_minimum_size = Vector2(260, 0)
	h.add_child(_select_list)
	_select_text = _rich(h, Vector2(640, 430))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_button(row, "🛠️ Abrir OpenPLC Editor", _open_editor)
	_button(row, "📋 Variables", _show_vars)
	_button(row, "Cerrar", func() -> void: _select_panel.visible = false)
	var go := _button(row, "▶ Comenzar misión", _start_selected)
	go.add_theme_font_size_override("font_size", 18)


func _open_selector(preselect := "") -> void:
	for c in _select_list.get_children():
		c.queue_free()
	var first_open := ""
	var prev_done := true
	for m in Catalog.MISSIONS:
		var done := MissionManager.is_completed(m["id"])
		var locked := not prev_done
		var stars := "⭐".repeat(MissionManager.stars_of(m["id"])) if done else ""
		var b := Button.new()
		b.text = "Misión %s · %s  %s%s" % [m["code"], m["title"], stars, "  🔒" if locked else ""]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = locked and not LEARNING_MODE
		b.pressed.connect(_select.bind(m["id"]))
		_select_list.add_child(b)
		if first_open == "" and not done:
			first_open = m["id"]
		prev_done = done
	_select(preselect if preselect != "" else (first_open if first_open != "" else Catalog.MISSIONS[0]["id"]))
	_select_panel.visible = true


func _select(id: String) -> void:
	_select_id = id
	var m := Catalog.get_mission(id)
	var t := "[font_size=20][b]Misión %s — %s[/b][/font_size]\n\n" % [m["code"], m["title"]]
	t += "[b]📨 Encargo[/b]\n%s\n\n[b]🎯 Objetivo[/b]\n%s\n\n" % [m["brief"], m["goal"]]
	t += Catalog.STEPS % Catalog.relative_path(m)
	t += "\n\n[b]✅ Pruebas que validará el juego[/b]\n"
	for it in MissionManager.CHECKLISTS[m["checklist"]]:
		t += "• %s — [color=#9a9a9a]%s[/color]\n" % [it["title"], it["hint"]]
	if MissionManager.is_completed(id):
		t += "\n[color=#6cff7a]★ Ya superada (%s). Puedes repetirla cuando quieras.[/color]" % CheckpointManager.get_checkpoint(id).get("saved_at", "")
	t += "\n\n[i]Pulsa 📋 Variables para ver qué variables usar y por qué PB_ y CMD_ van separados.[/i]"
	_select_text.clear()
	_select_text.append_text(t)


func _start_selected() -> void:
	var m := Catalog.get_mission(_select_id)
	if Catalog.workspace_modified(m):   # también en misiones ya superadas
		_ask_fresh.dialog_text = "Tu copia de la Misión %s tiene cambios de un intento anterior.

¿Quieres empezar de cero (código de partida, con el bug) o continuar con tu código?
Si eliges empezar de cero y el OpenPLC Editor está abierto, se cerrará SIN guardar y se volverá a abrir.

(En los dos casos el PLC empieza con el programa de partida; tu código llega al PLC cuando hagas Upload.)" % m["code"]
		_ask_fresh.popup_centered()
		return
	_really_start(false)


func _really_start(reset_code: bool) -> void:
	var editor_was_open := false
	if reset_code:
		editor_was_open = await _close_editor_for_reset()
		Catalog.ensure_workspace(Catalog.get_mission(_select_id), true)
		AlarmManager.log_event("Copia de trabajo devuelta al código de partida")
	MissionManager.select_mission(_select_id)
	var m := MissionManager.mission
	_mission_title.text = "MISIÓN %s · %s" % [m["code"], m["title"]]
	_select_panel.visible = false
	_done_panel.visible = false
	MissionManager.start_mission(true)
	if editor_was_open:
		_open_editor()   # se vuelve a abrir el Editor (limpio) y se copia la ruta


# ------------------------------------------------------------------ variables / pista / solución
func _build_dialogs() -> void:
	_dlg_vars = _dialog("📋 Variables de la misión", Vector2i(900, 600))
	_rich(_dlg_vars, Vector2(860, 520)).name = "Text"
	_dlg_editor = _dialog("🛠️ OpenPLC Editor", Vector2i(760, 360))
	_rich(_dlg_editor, Vector2(720, 280)).name = "Text"
	_dlg_hint = _dialog("💡 Pista", Vector2i(640, 260))
	_rich(_dlg_hint, Vector2(600, 180)).name = "Text"
	_dlg_solution = _dialog("📖 Solución", Vector2i(980, 620))
	_rich(_dlg_solution, Vector2(940, 500)).name = "Text"
	_dlg_solution.add_button("Cargar esta solución en el PLC", true, "load_solution")
	_dlg_solution.custom_action.connect(_on_solution_action)
	_confirm_restart = ConfirmationDialog.new()
	_confirm_restart.title = "Reiniciar misión"
	_confirm_restart.dialog_text = "Se perderá:\n • el checkpoint de esta misión (si estaba superada)\n • el estado del checklist (todo vuelve a pendiente)\n • el programa del PLC: se vuelve a cargar el programa de PARTIDA\n • tu proyecto del Editor (workspace/missions/…) vuelve al código de partida:\n   si el OpenPLC Editor está abierto, se cerrará SIN guardar y se volverá a abrir\n\n¿Reiniciar la misión?"
	_confirm_restart.ok_button_text = "Reiniciar"
	_confirm_restart.cancel_button_text = "Cancelar"
	_confirm_restart.confirmed.connect(_do_restart)
	add_child(_confirm_restart)
	_ask_fresh = ConfirmationDialog.new()
	_ask_fresh.title = "¿Empezar de cero?"
	_ask_fresh.ok_button_text = "Empezar de cero"
	_ask_fresh.cancel_button_text = "Continuar con mi código"
	_ask_fresh.confirmed.connect(_really_start.bind(true))
	_ask_fresh.canceled.connect(_really_start.bind(false))
	add_child(_ask_fresh)


func _mission_or_selected() -> Dictionary:
	if not MissionManager.mission.is_empty():
		return MissionManager.mission
	return Catalog.get_mission(_select_id)


func _show_vars() -> void:
	var m := _mission_or_selected()
	var t := "[b]Variables declaradas en el programa (%s)[/b]\n\n" % m.get("code", "")
	t += "[table=4][cell][b]Nombre[/b]  [/cell][cell][b]Tipo[/b]  [/cell][cell][b]Dirección[/b]  [/cell][cell][b]Para qué sirve[/b][/cell]"
	for v in Catalog.vars_for(m):
		t += "[cell][code]%s[/code]  [/cell][cell]%s  [/cell][cell][code]%s[/code]  [/cell][cell]%s[/cell]" % v
	t += "[/table]\n\n" + Catalog.PB_VS_CMD
	var r: RichTextLabel = _dlg_vars.get_node("Text")
	r.clear()
	r.append_text(t)
	_dlg_vars.popup_centered()


func _show_hint() -> void:
	if MissionManager.mission.is_empty():
		return
	_dlg_hint.title = "💡 Pista"
	var h := MissionManager.use_hint()
	var r: RichTextLabel = _dlg_hint.get_node("Text")
	r.clear()
	r.append_text("[b]Pista %d de %d[/b]\n\n%s" % [MissionManager.hints_used, MissionManager.mission["hints"].size(), h])
	_dlg_hint.popup_centered()


func _show_solution() -> void:
	var m := _mission_or_selected()
	if m.is_empty():
		return
	MissionManager.see_solution()
	var t := "[b]%s — %s: solución[/b]\n\n[b]Explicación línea a línea[/b]\n" % [m["code"], m["title"]]
	for line in m["explain"]:
		t += "• %s\n" % line
	t += "\n[b]Código completo[/b] ([code]plc/missions/%s/solution.st[/code])\n[code]%s[/code]" % [m["id"], Catalog.solution_code(m).replace("[", "[lb]")]
	var r: RichTextLabel = _dlg_solution.get_node("Text")
	r.clear()
	r.append_text(t)
	_dlg_solution.popup_centered()


# ------------------------------------------------------------------ misión superada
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
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_button(row, "Seguir aquí", func() -> void: _done_panel.visible = false)
	_btn_next = _button(row, "▶ Siguiente misión", _next_mission)
	_button(row, "↻ Repetir prueba", func() -> void: MissionManager.retry_tests(false), "Vuelve a validar todo; el checkpoint se conserva")
	_button(row, "⟲ Reiniciar misión", _ask_restart)
	_button(row, "☰ Misiones", _done_to_selector)
	_done_panel.visible = false


func _on_completed(id: String, _restored: bool) -> void:
	var m := Catalog.get_mission(id)
	_done_text.text = "%s — %s\n%s\nCheckpoint guardado (%s)" % [m["code"], m["title"], "⭐".repeat(MissionManager.stars), MissionManager.checkpoint_time]
	var idx := _index_of(id)
	_btn_next.visible = idx >= 0 and idx < Catalog.MISSIONS.size() - 1
	_done_panel.visible = true


func _next_mission() -> void:
	var idx := _index_of(MissionManager.mission_id)
	_done_panel.visible = false
	if idx >= 0 and idx < Catalog.MISSIONS.size() - 1:
		_open_selector(Catalog.MISSIONS[idx + 1]["id"])


func _index_of(id: String) -> int:
	for i in Catalog.MISSIONS.size():
		if Catalog.MISSIONS[i]["id"] == id:
			return i
	return -1


func _done_to_selector() -> void:
	_done_panel.visible = false
	_open_selector()


func _on_solution_action(action: StringName) -> void:
	if action == &"load_solution":
		MissionManager.load_solution_into_plc()
		_dlg_solution.hide()


# ------------------------------------------------------------------ atajos al Editor
func _project_path() -> String:
	var m := _mission_or_selected()
	return Catalog.editor_path(m) if not m.is_empty() else ""


func _open_editor() -> void:
	## Una sola opción: abre (o enfoca) el Editor, copia la ruta del proyecto y muestra
	## en la misma nota la ruta + el usuario y la contraseña del Runtime.
	var path := _project_path()
	var r: Dictionary = EditorLauncher.open_editor(path) if path != "" else {}
	_open_credentials(path, r)
	AlarmManager.log_event("🛠️ OpenPLC Editor %s" % ("ya abierto" if bool(r.get("already_running", false)) else "abierto"))


func _open_folder() -> void:
	var path := _project_path()
	if path != "":
		EditorLauncher.open_folder(path)


# ------------------------------------------------------------------ acceso al PLC (nota del técnico anterior)
func _build_credentials_panel() -> void:
	_cred_panel = PanelContainer.new()
	add_child(_cred_panel)
	_cred_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_cred_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cred_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.93, 0.62)          # papel de nota
	sb.border_color = Color(0.75, 0.6, 0.2)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 10
	_cred_panel.add_theme_stylebox_override("panel", sb)
	_cred_box = VBoxContainer.new()
	_cred_box.add_theme_constant_override("separation", 8)
	_cred_box.custom_minimum_size = Vector2(640, 0)
	_cred_panel.add_child(_cred_box)
	_cred_panel.visible = false


func _ink(parent: Node, text: String, size := 15, color := Color(0.15, 0.12, 0.05)) -> Label:
	var l := _label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _open_credentials(project_path := "", launch: Dictionary = {}) -> void:
	for c in _cred_box.get_children():
		c.queue_free()
	_pw_visible = false
	var env := EnvReader.read_env()
	var editor_mode := project_path != ""
	if editor_mode:
		# Panel único "🛠️ Abrir OpenPLC Editor": pasos + ruta del proyecto + acceso al Runtime
		_ink(_cred_box, "🛠️ OpenPLC Editor", 20, Color(0.45, 0.25, 0.0))
		var err := str(launch.get("error", ""))
		var state := "⚠ " + err if err != "" else ("El Editor ya está abierto: cámbiate a su ventana (Alt+Tab)." if bool(launch.get("already_running", false)) else "Abriendo el Editor…")
		_ink(_cred_box, state, 13, Color(0.6, 0.1, 0.05) if err != "" else Color(0.15, 0.12, 0.05))
		_ink(_cred_box, "1. Inicia sesión en el Runtime con el usuario y la contraseña (abajo).
2. Open → barra de dirección → Ctrl+V (ruta ya copiada) → Enter → Seleccionar carpeta.
3. Para el Debug si está activo → arregla main → Upload → vuelve al juego.", 13)
		_ink(_cred_box, "ℹ En el OpenPLC Editor, «Upload» envía el programa del PC al PLC. En Siemens, Rockwell y casi todo el software industrial eso se llama «Download» (y su «Upload» es al revés: leer el programa del PLC al PC).", 11, Color(0.35, 0.3, 0.2))
		var rowp := HBoxContainer.new()
		rowp.add_theme_constant_override("separation", 8)
		_cred_box.add_child(rowp)
		var t := _ink(rowp, "Proyecto:", 14, Color(0.35, 0.25, 0.05))
		t.custom_minimum_size = Vector2(110, 0)
		var rel := Catalog.relative_path(_mission_or_selected())
		var v := _ink(rowp, rel, 14, Color(0.05, 0.05, 0.05))
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.tooltip_text = project_path
		v.mouse_filter = Control.MOUSE_FILTER_STOP
		_button(rowp, "📋 Copiar ruta", _copy_value.bind("Ruta completa del proyecto", project_path), project_path)
		_button(rowp, "📂 Carpeta", _open_folder, "Abre la carpeta del proyecto en el Explorador")
		_ink(_cred_box, "────────  Acceso al Runtime (configurado por el técnico anterior)  ────────", 12, Color(0.5, 0.4, 0.2))
	else:
		_ink(_cred_box, "📌 Nota del técnico anterior", 22, Color(0.45, 0.25, 0.0))
		_ink(_cred_box, "\"Te dejo configurado el acceso al PLC de la línea 01 (OpenPLC Runtime). Lo primero: entra con estos datos desde el OpenPLC Editor (Device → Configuration, o cuando te los pida al hacer Upload). ¡Suerte con la puesta en marcha!\"", 15)
	if env.is_empty() or str(env.get("OPENPLC_PASSWORD", "")) == "":
		_ink(_cred_box, "⚠ No encuentro el archivo .env (o le falta OPENPLC_PASSWORD).
Copia .env.example como .env en la raíz del proyecto y rellena OPENPLC_URL, OPENPLC_USER y OPENPLC_PASSWORD.", 15, Color(0.6, 0.1, 0.05))
		_ink(_cred_box, "Ruta esperada: %s" % EnvReader.env_path(), 12, Color(0.35, 0.3, 0.2))
		var rowm := HBoxContainer.new()
		_cred_box.add_child(rowm)
		_button(rowm, "📂 Abrir carpeta del proyecto", func() -> void: OS.shell_open(EnvReader.env_path().get_base_dir()))
	else:
		_cred_field("Runtime (dirección)", str(env.get("OPENPLC_URL", "https://localhost:8443")), false)
		_cred_field("Usuario", str(env.get("OPENPLC_USER", "")), false)
		_cred_field("Contraseña", str(env.get("OPENPLC_PASSWORD", "")), true)
		var others: Array = []
		for k in env.keys():
			if not str(k).begins_with("OPENPLC_"):
				others.append(k)
		if not others.is_empty() and not editor_mode:
			_ink(_cred_box, "Otras variables del .env (no se muestran sus valores): " + ", ".join(PackedStringArray(others)), 11, Color(0.4, 0.35, 0.25))
	_cred_status = _ink(_cred_box, "", 14, Color(0.2, 0.35, 0.1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_cred_box.add_child(row)
	_button(row, "🔎 Verificar acceso", _check_login, "Comprueba usuario y contraseña contra el Runtime (vía la pasarela)")
	_button(row, "📄 Abrir .env", func() -> void: OS.create_process("notepad.exe", [EnvReader.env_path()]), "Abre el archivo .env en el Bloc de notas")
	var go := _button(row, "Volver al juego ✅" if editor_mode else "Entrar — ya he iniciado sesión ✅", _close_credentials)
	go.add_theme_font_size_override("font_size", 17)
	if not editor_mode:
		_ink(_cred_box, "Nota: el Runtime v4 no tiene web; estos datos se usan desde el OpenPLC Editor.", 11, Color(0.4, 0.35, 0.25))
	_select_panel.visible = false
	_cred_panel.visible = true


func _cred_field(title: String, value: String, secret: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_cred_box.add_child(row)
	var t := _ink(row, title + ":", 15, Color(0.35, 0.25, 0.05))
	t.custom_minimum_size = Vector2(170, 0)
	var v := _ink(row, ("•".repeat(12) if secret else value), 18, Color(0.05, 0.05, 0.05))
	v.custom_minimum_size = Vector2(280, 0)
	if secret:
		_pw_label = v
		_pw_value = value
		_button(row, "👁", _toggle_pw, "Mostrar / ocultar")
	_button(row, "📋 Copiar", _copy_value.bind(title, value), "Copiar al portapapeles")


func _copy_value(title: String, value: String) -> void:
	DisplayServer.clipboard_set(value)
	_cred_status.text = "✔ %s copiado al portapapeles" % title


func _toggle_pw() -> void:
	_pw_visible = not _pw_visible
	_pw_label.text = _pw_value if _pw_visible else "•".repeat(12)


func _check_login() -> void:
	_cred_status.text = "⏳ Comprobando con el Runtime…"
	if not PLCBridge.is_gateway_connected():
		_cred_status.text = "⚠ La pasarela no está conectada (¿lanzar_demo.bat?)"
		return
	PLCBridge.send_command("check_login")


func _on_login_result(info: Dictionary) -> void:
	if _cred_status == null:
		return
	if bool(info.get("ok", false)):
		_cred_status.text = "✔ Acceso correcto: el Runtime acepta el usuario '%s' (PLC: %s)" % [info.get("user", ""), info.get("plc", "")]
	else:
		_cred_status.text = "✘ El Runtime rechaza las credenciales: revisa el .env"


func _close_credentials() -> void:
	_cred_panel.visible = false
	if MissionManager.mission.is_empty():
		_open_selector()


func _ask_restart() -> void:
	if MissionManager.mission.is_empty():
		_open_selector()   # todavía no hay misión en curso: primero hay que elegir una
		return
	_confirm_restart.popup_centered()


func _close_editor_for_reset() -> bool:
	## El Editor guarda su versión en memoria al depurar o subir: hay que cerrarlo SIN guardar
	## antes de restaurar los archivos, o volvería a escribir el código viejo encima.
	if not EditorLauncher.close_editor():
		return false
	AlarmManager.log_event("OpenPLC Editor cerrado sin guardar (para restaurar el código de partida)", "warn")
	await get_tree().create_timer(1.5).timeout
	return true


func _do_restart() -> void:
	if MissionManager.mission.is_empty():
		return
	var editor_was_open := await _close_editor_for_reset()
	MissionManager.restart_mission()
	if editor_was_open:
		_open_editor()
	var r: RichTextLabel = _dlg_hint.get_node("Text")
	r.clear()
	r.append_text("[b]⟲ Misión reiniciada[/b]

• Tu copia del proyecto ([code]%s[/code]) ha vuelto al código de partida.
• El PLC está recibiendo otra vez el programa de partida.

[color=#ffb040][b]OpenPLC Editor:[/b][/color] si estaba abierto, se ha cerrado [b]sin guardar[/b] y se ha vuelto a abrir. Abre el proyecto con [b]Open[/b] (o desde Recientes) y pega la ruta (ya copiada): verás el código de partida." % Catalog.relative_path(MissionManager.mission))
	_dlg_hint.title = "⟲ Misión reiniciada"
	_dlg_hint.popup_centered()


# ------------------------------------------------------------------ estado del laboratorio
func _build_lab_panel() -> void:
	_lab_panel = PanelContainer.new()
	add_child(_lab_panel)
	_lab_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_lab_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lab_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.11, 0.14, 0.97)
	sb.border_color = Color(1, 0.45, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(18)
	_lab_panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(700, 0)
	_lab_panel.add_child(v)
	_label(v, "🔌 Estado del laboratorio", 22, Color(1, 0.85, 0.4))
	var intro := _label(v, "Para jugar hacen falta 3 piezas encendidas en tu PC. Si reinicias el ordenador, se apagan: arráncalas aquí (primero el Runtime, luego la pasarela).", 13, Color(0.8, 0.8, 0.8))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lab_rows = VBoxContainer.new()
	_lab_rows.add_theme_constant_override("separation", 6)
	v.add_child(_lab_rows)
	_lab_msg = _label(v, "", 13, Color(1, 0.8, 0.4))
	_lab_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_button(row, "▶ Arrancar OpenPLC Runtime", _start_runtime)
	_button(row, "▶ Arrancar pasarela", _start_gateway)
	_button(row, "🔄 Reintentar", _refresh_lab)
	_button(row, "Cerrar", _close_lab_panel)
	_lab_panel.visible = false


func _open_lab_panel() -> void:
	_refresh_lab()
	_lab_panel.visible = true


func _lab_line(ok: bool, title: String, what: String) -> void:
	var h := VBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	_lab_rows.add_child(h)
	_label(h, "%s  %s" % ["✅" if ok else "❌", title], 16, Color(0.4, 1, 0.5) if ok else Color(1, 0.45, 0.35))
	var d := _label(h, "      " + what, 12, Color(0.7, 0.7, 0.7))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _refresh_lab() -> void:
	for c in _lab_rows.get_children():
		c.queue_free()
	var rt := Lab.is_port_open(Lab.PORT_RUNTIME)
	var gw := PLCBridge.is_gateway_connected() or Lab.is_port_open(Lab.PORT_GATEWAY)
	var plc := PLCBridge.online
	_lab_line(rt, "OpenPLC Runtime (el PLC virtual) — puerto 8443",
		"Ejecuta tu programa. Se arranca con «▶ Arrancar OpenPLC Runtime» (o menú Inicio → Start OpenPLC Runtime). Abre una consola: no la cierres. Solo uno a la vez.")
	_lab_line(gw, "Pasarela Python — ws://localhost:8765",
		"Une el juego con el PLC (Modbus) y carga los programas de las misiones. Se arranca con «▶ Arrancar pasarela» (lanzar_demo.bat): abre una ventana que no debes cerrar.")
	_lab_line(plc, "PLC respondiendo (Modbus 502, datos en vivo)",
		"Se pone en verde solo cuando las dos piezas de arriba funcionan y hay un programa cargado. Al cargar una misión tarda ~20 s.")
	if rt and gw and plc:
		_lab_msg.text = "✔ Todo listo. Si la misión estaba esperando, el programa se carga solo."
		_lab_msg.add_theme_color_override("font_color", Color(0.5, 1, 0.6))
	elif not rt:
		_lab_msg.text = "Primero arranca el OpenPLC Runtime (tarda unos segundos en abrir el puerto 8443)."
	elif not gw:
		_lab_msg.text = "Ahora arranca la pasarela."
	else:
		_lab_msg.text = "Runtime y pasarela en marcha: esperando a que el PLC responda… (si acabas de arrancar, espera unos segundos o empieza/reinicia la misión)."


func _start_runtime() -> void:
	var r := Lab.start_runtime()
	_lab_msg.text = r if r != "" else "⏳ Arrancando el OpenPLC Runtime… (se abre una consola, tarda unos segundos)"
	if r.begins_with("No encuentro"):
		_lab_msg.text += "
Hazlo a mano: menú Inicio → OpenPLC Runtime → Start OpenPLC Runtime (o define OPENPLC_RUNTIME_DIR)."
	AlarmManager.log_event("▶ Arranque del OpenPLC Runtime solicitado")


func _start_gateway() -> void:
	var r := Lab.start_gateway()
	_lab_msg.text = r if r != "" else "⏳ Arrancando la pasarela… (se abre una ventana: no la cierres)"
	AlarmManager.log_event("▶ Arranque de la pasarela solicitado")


func _process(delta: float) -> void:
	_startup_t += delta
	# Aviso automático solo cuando algo falla: al arrancar el juego sin pasarela.
	if not _lab_panel.visible and not _lab_dismissed and _startup_t > 4.0 and not PLCBridge.is_gateway_connected():
		_open_lab_panel()
	if _lab_panel.visible:
		_lab_check_t += delta
		if _lab_check_t > 1.5:
			_lab_check_t = 0.0
			_refresh_lab()


func _on_badge_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		_open_lab_panel()


func _on_online_lab(o: bool) -> void:
	if o:
		_lab_dismissed = false


func _close_lab_panel() -> void:
	_lab_dismissed = true
	_lab_panel.visible = false
