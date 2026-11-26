extends Node
## PLCBridge (autoload): enlace Godot <-> pasarela Python (WebSocket/JSON) <-> OpenPLC (Modbus).
## - Recibe el estado del PLC y lo reemite (state_received).
## - online = pasarela conectada + PLC conectado + datos frescos (< STALE_S).
## - Envía órdenes del HMI (send_command). El PLC decide; Godot solo representa.

signal state_received(state: Dictionary)
signal connection_changed(connected: bool)   # WebSocket con la pasarela
signal online_changed(online: bool)          # PLC realmente online (datos frescos)
signal program_status(info: Dictionary)      # carga de programa: {state: loading|ok|error, mission, detail}
signal login_result(info: Dictionary)        # verificación de credenciales: {ok, user, plc, detail}

const STALE_S := 1.5

@export var url := "ws://127.0.0.1:8765"
@export var reconnect_delay := 2.0

var online := false
var last_state: Dictionary = {}

var _ws := WebSocketPeer.new()
var _connected := false
var _retry_timer := 0.0
var _since_state := 999.0


func _ready() -> void:
	_connect()


func _connect() -> void:
	_ws = WebSocketPeer.new()
	var err := _ws.connect_to_url(url)
	if err != OK:
		push_warning("PLCBridge: no se pudo iniciar la conexión (%s)" % err)


func _process(delta: float) -> void:
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _connected:
			_connected = true
			connection_changed.emit(true)
		while _ws.get_available_packet_count() > 0:
			var data = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
			if typeof(data) != TYPE_DICTIONARY:
				continue
			if data.get("type") == "state":
				last_state = data
				_since_state = 0.0
				state_received.emit(data)
			elif data.get("type") == "program":
				program_status.emit(data)
			elif data.get("type") == "login":
				login_result.emit(data)
	elif st == WebSocketPeer.STATE_CLOSED:
		if _connected:
			_connected = false
			connection_changed.emit(false)
		_retry_timer += delta
		if _retry_timer >= reconnect_delay:
			_retry_timer = 0.0
			_connect()
	_since_state += delta
	var now_online := _connected and _since_state < STALE_S and bool(last_state.get("plc_connected", false))
	if now_online != online:
		online = now_online
		online_changed.emit(online)


func send_command(action: String) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify({"type": "command", "action": action}))


func load_program(mission: String, which := "starter") -> bool:
	## Pide a la pasarela que compile y suba el programa de partida (o la solución) de una misión.
	if _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	_ws.send_text(JSON.stringify({"type": "command", "action": "load_program", "mission": mission, "which": which}))
	return true


func is_gateway_connected() -> bool:
	return _connected
