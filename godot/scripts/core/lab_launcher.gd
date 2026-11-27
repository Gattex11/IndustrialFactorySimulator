extends RefCounted
## Arranque del "laboratorio" desde el juego: OpenPLC Runtime + pasarela Python.
## Sin rutas fijas: el Runtime se busca en el registro de Windows (o OPENPLC_RUNTIME_DIR)
## y la pasarela es <raíz del proyecto>/lanzar_demo.bat.

const Catalog := preload("res://scripts/core/mission_catalog.gd")

const PORT_RUNTIME := 8443   # API del Runtime v4 (el Editor se conecta aquí)
const PORT_MODBUS := 502     # Modbus TCP del PLC (lo abre el programa cargado)
const PORT_GATEWAY := 8765   # WebSocket de la pasarela (Godot se conecta aquí)

static var _runtime_dir_cache := ""


static func is_port_open(port: int, timeout_ms := 250) -> bool:
	var tcp := StreamPeerTCP.new()
	if tcp.connect_to_host("127.0.0.1", port) != OK:
		return false
	var waited := 0
	while waited < timeout_ms:
		tcp.poll()
		var st := tcp.get_status()
		if st == StreamPeerTCP.STATUS_CONNECTED:
			tcp.disconnect_from_host()
			return true
		if st == StreamPeerTCP.STATUS_ERROR or st == StreamPeerTCP.STATUS_NONE:
			return false
		OS.delay_msec(10)
		waited += 10
	tcp.disconnect_from_host()
	return false


static func runtime_dir() -> String:
	## Carpeta de instalación del OpenPLC Runtime (la que contiene StartOpenPLC.bat).
	var env := OS.get_environment("OPENPLC_RUNTIME_DIR")
	if env != "":
		return env
	if _runtime_dir_cache != "":
		return _runtime_dir_cache
	var out: Array = []
	var ps := "(Get-ItemProperty 'HKLM:\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\*','HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\*','HKLM:\\Software\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\*' -ErrorAction SilentlyContinue | Where-Object DisplayName -like 'OpenPLC Runtime*' | Select-Object -First 1).InstallLocation"
	OS.execute("powershell", ["-NoProfile", "-Command", ps], out)
	if out.size() > 0:
		_runtime_dir_cache = str(out[0]).strip_edges()
	return _runtime_dir_cache


static func runtime_bat() -> String:
	var d := runtime_dir()
	return d.path_join("StartOpenPLC.bat") if d != "" else ""


static func gateway_bat() -> String:
	var p := Catalog.project_root().path_join("lanzar_demo.bat").simplify_path()
	return p.replace("/", "\\") if OS.get_name() == "Windows" else p


static func _start_bat(bat: String, title: String) -> String:
	if bat == "" or not FileAccess.file_exists(bat):
		return "No encuentro %s" % (bat if bat != "" else title)
	# Ventana propia (visible) para que se vea que está en marcha y se pueda cerrar.
	OS.create_process("cmd.exe", ["/c", "start", title, "/d", bat.get_base_dir(), bat])
	return ""


static func start_runtime() -> String:
	## Solo uno: si el puerto 8443 ya responde, no se lanza otro (dos Runtimes se pelean por el 502).
	if is_port_open(PORT_RUNTIME):
		return "El Runtime ya está en marcha"
	return _start_bat(runtime_bat(), "OpenPLC Runtime")


static func start_gateway() -> String:
	if is_port_open(PORT_GATEWAY):
		return "La pasarela ya está en marcha"
	return _start_bat(gateway_bat(), "Pasarela PLC - Godot")
