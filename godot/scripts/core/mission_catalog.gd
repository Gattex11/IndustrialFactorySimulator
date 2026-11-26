extends RefCounted
## Catálogo de misiones del "modo técnico": el jugador programa / arregla el PLC
## en el OpenPLC Editor y el checklist valida observando el PLC real.
## Carpetas: plc/missions/<id>/ (editor_project de partida + solution.st).

const VARS_01 := [
	["PB_Start", "BOOL", "— (real: %IX)", "Pulsador físico de MARCHA (NO). Sin cable en el laboratorio → siempre FALSE"],
	["PB_Stop", "BOOL", "— (real: %IX)", "Pulsador físico de PARO. Laboratorio: NO (TRUE = pulsado). Real: NC cableado (fail-safe)"],
	["CMD_Start", "INT", "%MW100", "Orden remota de MARCHA (Godot / MCP / SCADA): 1 = marcha"],
	["CMD_Stop", "INT", "%MW101", "Orden remota de PARO: 1 = paro"],
	["Motor", "BOOL", "%QX10.0", "Salida: bobina del contactor KM1 → motor de la cinta"],
	["Run_Lamp", "BOOL", "%QX10.1", "Salida: piloto verde H1 'en marcha'"],
	["Run_Permit", "BOOL", "%QX10.2", "TRUE mientras no hay ningún paro activo (se publica al HMI)"],
]

const VARS_02_EXTRA := [
	["Warning_Horn", "BOOL", "%QX10.3", "Salida: baliza ámbar + sirena de aviso de arranque H2"],
	["Warning_ET_ms", "INT", "%MW110", "Tiempo de aviso transcurrido (ms) para la cuenta atrás del HMI"],
	["Start_Request", "BOOL", "interna", "Petición de marcha enclavada mientras suena el aviso"],
	["T_Warning", "TON", "interna", "Temporizador de aviso: IN, PT (T#3s), Q, ET"],
]

const PB_VS_CMD := """[b]¿Por qué PB_ y CMD_ separados?[/b]

• [b]PB_ = pulsador físico[/b] en el cuadro de la máquina, cableado a una entrada [code]%IX[/code]. Lo pulsa una persona que está [i]delante[/i] de la máquina.
• [b]CMD_ = orden remota[/b] que llega por la red (HMI, Godot, MCP, SCADA) a la memoria [code]%MW[/code]. ¿Por qué [code]%MW[/code]? Porque las entradas [code]%IX[/code] [b]no se pueden escribir por Modbus[/b]: solo las escribe el cable.
• [b]Pueden coexistir[/b]: en la lógica se combinan. Marcha: [code]PB_Start OR (CMD_Start = 1)[/code]. Paro: [code]NOT PB_Stop AND (CMD_Stop = 0)[/code] (cualquiera de los dos para).
• [b]Prioridad[/b]: en una máquina real el STOP físico debe ganar SIEMPRE y es cableado; el remoto es comodidad del operario o del SCADA. Por eso no se mezclan en una sola variable: así sabes [i]quién[/i] dio la orden y puedes tratarlas distinto.
• [b]Paro NC (fail-safe)[/b]: con hardware real, PB_Stop se cablea normalmente cerrado: en reposo vale TRUE y si se corta el cable vale FALSE → la máquina para. En el laboratorio no hay cable, por eso lo tratamos como NO (TRUE = pulsado).
• [b]Sin cable[/b] (nuestro caso): los PB_ se quedan en FALSE sin molestar y la máquina se maneja con los CMD_."""

const STEPS := """[b]Cómo se juega[/b]
1. Pulsa [b]▶ Comenzar misión[/b]: el juego carga en el PLC el programa de partida.
2. En el OpenPLC Editor: [b]Open[/b] → carpeta [code]%s[/code] del proyecto (el botón [b]🛠️ Abrir OpenPLC Editor[/b] copia la ruta y te da usuario y contraseña)
3. Lee el código, arréglalo / escríbelo y pulsa [b]Upload[/b] (sobrescribe el programa del PLC).
4. Vuelve al juego y prueba con START / STOP: el checklist se valida solo mirando el PLC.
5. Si algo falla, lee el motivo, corrige, Upload y [b]↻ Repetir pruebas fallidas[/b]."""

const MISSIONS := [
	{
		"id": "m01b_find_bug", "code": "1", "title": "La cinta se para al soltar START", "checklist": "m01",
		"brief": "Los operarios se quejan: [i]\"la cinta solo funciona mientras mantengo pulsado START\"[/i]. El programa del PLC tiene un fallo. Encuéntralo y arréglalo.",
		"goal": "La cinta arranca con START, [b]sigue en marcha al soltarlo[/b], para con STOP y el piloto verde dice la verdad.",
		"vars": "01",
		"hints": [
			"Fíjate en la línea del Motor. ¿Qué pasa con el motor en el ciclo siguiente a soltar START (CMD_Start vuelve a 0)?",
			"Falta que el motor 'se acuerde' de que estaba en marcha: se llama autorretención o seal-in.",
			"Añade [code]OR Motor[/code] dentro del paréntesis: [code]Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;[/code]",
		],
		"explain": [
			"[code]Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);[/code] → hay permiso mientras nadie pulsa ningún paro.",
			"[code]Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;[/code] → el [b]OR Motor[/b] es la autorretención: en cuanto Motor es TRUE, se mantiene a sí mismo aunque START vuelva a 0. El [b]AND Run_Permit[/b] hace que el paro gane.",
			"[code]Run_Lamp := Motor;[/code] → el piloto copia el estado real del motor.",
		],
	},
	{
		"id": "m01c_lying_lamp", "code": "2", "title": "El piloto mentiroso", "checklist": "m01",
		"brief": "Parte de mantenimiento: [i]\"el piloto verde está encendido cuando la cinta está parada\"[/i]. Un operario se ha confiado y ha metido la mano. Arregla la señalización.",
		"goal": "El piloto verde H1 debe estar encendido [b]solo[/b] cuando el motor está en marcha.",
		"vars": "01",
		"hints": [
			"Mira la última línea: ¿qué valor toma Run_Lamp cuando Motor = FALSE?",
			"El NOT invierte la señal: el piloto hace justo lo contrario del motor.",
			"Debe ser [code]Run_Lamp := Motor;[/code]",
		],
		"explain": [
			"[code]Run_Lamp := Motor;[/code] → la señalización tiene que representar el estado real. Un piloto que miente es peligroso: el operario confía en él.",
		],
	},
	{
		"id": "m01d_stop_ignored", "code": "3", "title": "STOP no para", "checklist": "m01",
		"brief": "Informe de seguridad: [i]\"¡pulsamos STOP y la cinta sigue!\"[/i]. Esto es grave. Encuentra por qué el paro no actúa.",
		"goal": "Cualquier STOP debe parar la cinta en menos de 1 s, y el paro debe ganar a la marcha.",
		"vars": "01",
		"hints": [
			"Run_Permit se calcula bien… pero ¿se usa en algún sitio?",
			"El motor tiene autorretención (OR Motor), así que una vez en marcha nada lo apaga si no hay una condición AND.",
			"Añade [code]AND Run_Permit[/code]: [code]Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;[/code]",
		],
		"explain": [
			"[code]Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;[/code] → sin el AND Run_Permit, la autorretención mantiene el motor para siempre. El paréntesis importa: el AND se aplica a todo, por eso el paro gana a la marcha.",
		],
	},
	{
		"id": "m01a_from_scratch", "code": "4", "title": "Desde cero", "checklist": "m01",
		"brief": "Te entregan un PLC con las variables ya declaradas, pero [b]sin lógica[/b]. Escribe tú el programa de marcha / paro de la cinta.",
		"goal": "START arranca, la cinta se mantiene sola, cualquier STOP la para (y gana a START) y el piloto verde refleja el motor.",
		"vars": "01",
		"hints": [
			"Empieza por el permiso: ¿cuándo puede funcionar la cinta? Cuando NO hay paro físico Y NO hay paro remoto.",
			"El motor se enciende con cualquier marcha (física OR remota), se mantiene con OR Motor, y todo eso AND el permiso.",
			"Son 3 líneas: [code]Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);[/code] · [code]Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;[/code] · [code]Run_Lamp := Motor;[/code]",
		],
		"explain": [
			"[code]Run_Permit := NOT PB_Stop AND (CMD_Stop = 0);[/code] → permiso de marcha: ningún paro activo.",
			"[code]Motor := (PB_Start OR (CMD_Start = 1) OR Motor) AND Run_Permit;[/code] → marcha física o remota, autorretención (OR Motor) y paro prioritario (AND Run_Permit).",
			"[code]Run_Lamp := Motor;[/code] → el piloto refleja el estado real.",
		],
	},
	{
		"id": "m02_add_ton", "code": "5", "title": "Añade el aviso de arranque (TON)", "checklist": "m02",
		"brief": "Nueva norma de seguridad: antes de que la cinta se mueva, la baliza ámbar debe avisar [b]3 segundos[/b]. Si alguien pulsa STOP durante el aviso, se cancela el arranque.",
		"goal": "START → baliza 3 s → la cinta arranca. STOP durante el aviso cancela. STOP en marcha para.",
		"vars": "02",
		"hints": [
			"No arranques el motor directamente con START: guarda la petición en Start_Request (otro enclavamiento) mientras el motor esté parado.",
			"El temporizador cuenta mientras haya petición: [code]T_Warning(IN := Start_Request, PT := T#3s);[/code] y el motor arranca con [code]T_Warning.Q[/code].",
			"[code]Start_Request := (PB_Start OR (CMD_Start = 1) OR Start_Request) AND Run_Permit AND NOT Motor;[/code] · [code]T_Warning(IN := Start_Request, PT := T#3s);[/code] · [code]Motor := (T_Warning.Q OR Motor) AND Run_Permit;[/code] · [code]Warning_Horn := Start_Request AND NOT Motor;[/code]",
		],
		"explain": [
			"[code]Start_Request := (PB_Start OR (CMD_Start = 1) OR Start_Request) AND Run_Permit AND NOT Motor;[/code] → recuerda la petición; STOP la cancela; se apaga sola cuando arranca el motor.",
			"[code]T_Warning(IN := Start_Request, PT := T#3s);[/code] → el TON cuenta 3 s mientras haya petición; si la petición cae, ET vuelve a 0.",
			"[code]Motor := (T_Warning.Q OR Motor) AND Run_Permit;[/code] → arranca cuando el TON termina (Q) y se autorretiene.",
			"[code]Warning_Horn := Start_Request AND NOT Motor;[/code] → la baliza suena durante el aviso.",
			"[code]Warning_ET_ms := TIME_TO_INT(T_Warning.ET);[/code] → tiempo para la cuenta atrás del HMI.",
		],
	},
]


static func get_mission(id: String) -> Dictionary:
	for m in MISSIONS:
		if m["id"] == id:
			return m
	return {}


static func vars_for(m: Dictionary) -> Array:
	return VARS_01 + VARS_02_EXTRA if m.get("vars", "01") == "02" else VARS_01


## Dos copias de cada misión:
##  - plantilla (en Git, no se toca):   plc/missions/<id>/editor_project
##  - espacio de trabajo del jugador:   workspace/missions/<id>/editor_project  (gitignored)
## El Editor abre SIEMPRE el espacio de trabajo; así tus cambios no estropean la misión
## y "Reiniciar misión" puede devolverte al programa de partida.

static func template_relative(m: Dictionary) -> String:
	return "plc/missions/%s/editor_project" % m.get("id", "")


static func relative_path(m: Dictionary) -> String:
	## Ruta relativa (a la raíz del repositorio) del proyecto que abre el jugador.
	return "workspace/missions/%s/editor_project" % m.get("id", "")


static func project_root() -> String:
	## Raíz del repositorio calculada desde donde está el juego: no hay rutas fijas.
	return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()


static func _native(p: String) -> String:
	return p.replace("/", "\\") if OS.get_name() == "Windows" else p


static func editor_path(m: Dictionary) -> String:
	## Ruta absoluta en ESTE equipo del proyecto del jugador (se crea desde la plantilla si falta).
	if str(m.get("id", "")) == "":
		return ""
	ensure_workspace(m)
	return _native(project_root().path_join(relative_path(m)).simplify_path())


static func ensure_workspace(m: Dictionary, reset := false) -> void:
	if str(m.get("id", "")) == "":
		return
	var dst := project_root().path_join(relative_path(m)).simplify_path()
	if DirAccess.dir_exists_absolute(dst) and not reset:
		return
	_copy_dir(project_root().path_join(template_relative(m)).simplify_path(), dst)


static func _copy_dir(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	var d := DirAccess.open(src)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for sub in d.get_directories():
		if sub != "build":
			_copy_dir(src.path_join(sub), dst.path_join(sub))


static func solution_code(m: Dictionary) -> String:
	## Lee plc/missions/<id>/solution.st (fuera de res://, junto al proyecto Godot).
	if str(m.get("id", "")) == "":
		return ""
	var path := ProjectSettings.globalize_path("res://").path_join("../plc/missions/%s/solution.st" % m["id"])
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_string(path)
	return "(no se encontró %s)" % path


static func workspace_modified(m: Dictionary) -> bool:
	## True si tu copia de trabajo tiene un main distinto del de partida (p. ej. de un intento anterior).
	if str(m.get("id", "")) == "":
		return false
	var rel := "pous/programs/main.st"
	var w := project_root().path_join(relative_path(m)).path_join(rel)
	var t := project_root().path_join(template_relative(m)).path_join(rel)
	if not FileAccess.file_exists(w) or not FileAccess.file_exists(t):
		return false
	var norm := func(x: String) -> String: return x.replace("", "").strip_edges()
	return norm.call(FileAccess.get_file_as_string(w)) != norm.call(FileAccess.get_file_as_string(t))
