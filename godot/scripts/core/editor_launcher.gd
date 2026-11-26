extends RefCounted
## Atajo para abrir el OpenPLC Editor desde el juego.
## El Editor 4.3.5 NO acepta la ruta de un proyecto como argumento (su manejador de
## "second-instance" solo enfoca la ventana), así que: se lanza (o se enfoca) el Editor,
## se copia la ruta del proyecto al portapapeles y el jugador hace Open + Ctrl+V.

const EXE_NAME := "OpenPLC Editor.exe"


static func editor_exe() -> String:
	## Ruta configurable con la variable de entorno OPENPLC_EDITOR_EXE.
	var custom := OS.get_environment("OPENPLC_EDITOR_EXE")
	if custom != "":
		return custom
	return OS.get_environment("LOCALAPPDATA").path_join("Programs/OpenPLC Editor/" + EXE_NAME)


static func is_running() -> bool:
	var out: Array = []
	OS.execute("tasklist", ["/FI", "IMAGENAME eq %s" % EXE_NAME, "/NH"], out)
	return out.size() > 0 and str(out[0]).find(EXE_NAME) >= 0


static func open_editor(project_path: String) -> Dictionary:
	## Devuelve {launched: bool, already_running: bool, error: String}.
	DisplayServer.clipboard_set(project_path)
	var running := is_running()
	if running:
		return {"launched": false, "already_running": true, "error": ""}
	var exe := editor_exe()
	if not FileAccess.file_exists(exe):
		return {"launched": false, "already_running": false, "error": "No encuentro el Editor en %s (variable OPENPLC_EDITOR_EXE para cambiarlo)" % exe}
	var pid := OS.create_process(exe, [])
	return {"launched": pid > 0, "already_running": false, "error": "" if pid > 0 else "No se pudo lanzar %s" % exe}


static func open_folder(project_path: String) -> void:
	OS.shell_open(project_path)


static func close_editor() -> bool:
	## Cierra el OpenPLC Editor SIN guardar (taskkill /F). Se usa al reiniciar una misión o
	## empezar de cero: el Editor guarda su copia en memoria al depurar/subir y escribiría
	## el código viejo encima del restaurado. Devuelve true si estaba abierto.
	if not is_running():
		return false
	var out: Array = []
	OS.execute("taskkill", ["/IM", EXE_NAME, "/T", "/F"], out)
	return true
