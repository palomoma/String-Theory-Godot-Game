class_name ThermoClient
extends Node

signal state_updated(data: Dictionary)
signal mission2_updated(data: Dictionary)
signal connection_changed(connected: bool, message: String)

const DESKTOP_SERVER_URL := "http://127.0.0.1:8765"
@export var server_url: String = DESKTOP_SERVER_URL

var connected: bool = false
var _http: HTTPRequest
var _busy: bool = false
var _pending_kind: String = ""
var _queued_retune_idx: int = -1
var _queued_retune_delta: float = 0.0


static func default_server_url() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("window.location.origin")) + "/api"
	return DESKTOP_SERVER_URL


func _ready() -> void:
	if OS.has_feature("web"):
		server_url = default_server_url()
	_http = HTTPRequest.new()
	_http.timeout = 2.5
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)


func check_health() -> void:
	_send_get("/health", "health")


func step_chamber(env_temp: float, h_conv: float, radiation: bool, dt: float) -> void:
	_send_post("/step", {
		"env_temp": env_temp,
		"h": h_conv,
		"radiation": radiation,
		"dt": dt,
	}, "step")


func reset_chamber(initial_temp: float = 20.0, env_temp: float = 45.0, h_conv: float = 45.0, radiation: bool = false, alloy_id: String = "nickel_steel") -> void:
	_send_post("/reset", {
		"initial_temp": initial_temp,
		"env_temp": env_temp,
		"h": h_conv,
		"radiation": radiation,
		"gear": {"str_mat": alloy_id},
	}, "reset")


func mission2_start(gear: Dictionary) -> void:
	_queued_retune_idx = -1
	_queued_retune_delta = 0.0
	if _busy:
		_http.cancel_request()
		_busy = false
	_send_post("/mission2/start", {"gear": gear}, "mission2")


func mission2_retune(string_index: int, delta_cents: float) -> void:
	if _busy:
		if _queued_retune_idx == string_index or _queued_retune_idx < 0:
			_queued_retune_idx = string_index
			_queued_retune_delta += delta_cents
		else:
			_queued_retune_idx = string_index
			_queued_retune_delta = delta_cents
		return
	_send_post("/mission2/retune", {
		"string_index": string_index,
		"delta_cents": delta_cents,
	}, "mission2")


func _send_get(path: String, kind: String) -> void:
	if _busy:
		return
	_busy = true
	_pending_kind = kind
	var err := _http.request(server_url + path)
	if err != OK:
		_busy = false
		_set_connected(false, "Request error")


func _send_post(path: String, payload: Dictionary, kind: String) -> void:
	if _busy:
		return
	_busy = true
	_pending_kind = kind
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := _http.request(server_url + path, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		_busy = false
		_set_connected(false, "Request error")


func _set_connected(ok: bool, msg: String) -> void:
	if connected != ok:
		connected = ok
		connection_changed.emit(connected, msg)


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		var recovery := "Reload the game to reconnect." if OS.has_feature("web") else "Launch via Play_String_Theory.bat."
		_set_connected(false, "Python engine offline. " + recovery)
		return
	var text := body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_set_connected(false, "Invalid JSON from Python engine")
		return
	_set_connected(true, "Python engine connected")
	var data: Dictionary = parsed
	if _pending_kind == "mission2":
		mission2_updated.emit(data)
		if _queued_retune_idx >= 0 and absf(_queued_retune_delta) > 0.0001:
			var idx := _queued_retune_idx
			var d := _queued_retune_delta
			_queued_retune_idx = -1
			_queued_retune_delta = 0.0
			mission2_retune(idx, d)
	elif _pending_kind == "health" and data.has("state"):
		state_updated.emit(data["state"])
	elif data.has("neck"):
		state_updated.emit(data)
