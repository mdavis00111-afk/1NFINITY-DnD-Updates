extends RefCounted
## The worker owns bounded SQLite connections. Calls are serialized and writes are never replayed.
const TRACE = preload("res://systems/turn_trace.gd")
const MAX_FRAME_BYTES = 128 * 1024 * 1024

static var worker: Dictionary = {}
static var worker_lock = Mutex.new()
static var bridge_calls: int = 0
static var bridge_elapsed_ms: int = 0
static var statement_count: int = 0
static var worker_starts: int = 0
static var connection_count: int = 0
static var database_elapsed_ms: float = 0.0

static func metrics() -> Dictionary:
	worker_lock.lock()
	var snapshot = {
		"calls": bridge_calls,
		"elapsed_ms": bridge_elapsed_ms,
		"statements": statement_count,
		"worker_starts": worker_starts,
		"connections": connection_count,
		"database_elapsed_ms": database_elapsed_ms,
		"transport_elapsed_ms": maxf(0.0, bridge_elapsed_ms - database_elapsed_ms)
	}
	worker_lock.unlock()
	return snapshot

static func stmt(sql: String, values: Array = []) -> Dictionary:
	return {"sql": sql, "params": values}

static func start_worker() -> Dictionary:
	if OS.get_name() != "Windows":
		return {}
	return OS.execute_with_pipe("powershell.exe", PackedStringArray([
		"-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
		ProjectSettings.globalize_path("res://systems/sqlite_bridge.ps1")
	]))

static func run(database: String, statements: Array, readonly: bool = false) -> Dictionary:
	var captured = TRACE.context_for_database(database)
	worker_lock.lock()
	TRACE.captured_entry(captured,"Godot","SQLite","Request",{"readonly":readonly,"statements":statements})
	var started = Time.get_ticks_msec()
	var response = exchange(database, statements, readonly)
	bridge_calls += 1
	statement_count += statements.size()
	bridge_elapsed_ms += Time.get_ticks_msec() - started
	TRACE.captured_entry(captured,"SQLite","Godot","Result",response)
	worker_lock.unlock()
	return response

static func exchange(database: String, statements: Array, readonly: bool) -> Dictionary:
	if worker.is_empty():
		worker = start_worker()
		if worker.is_empty():
			return {"ok": false, "error": "Cannot start the SQLite worker."}
		worker_starts += 1
	var pipe: FileAccess = worker["stdio"]
	var request = {
		"database": ProjectSettings.globalize_path(database),
		"readonly": readonly,
		"statements": statements
	}
	var payload = JSON.stringify(request).to_utf8_buffer()
	if payload.size() > MAX_FRAME_BYTES:
		return {"ok": false, "error": "SQLite batch exceeds the transport size limit."}
	if pipe.store_32(payload.size()) and pipe.store_buffer(payload):
		var header = read_frame_bytes(pipe, 4)
		var size = header.decode_u32(0) if header.size() == 4 else 0
		var response: Variant = null
		if size > 0 and size <= MAX_FRAME_BYTES:
			var data = read_frame_bytes(pipe, size)
			if data.size() == size:
				response = JSON.parse_string(data.get_string_from_utf8())
		if response is Dictionary and response.get("ok") is bool:
			connection_count = int(response.get("connections", 0))
			database_elapsed_ms += float(response.get("database_elapsed_ms", 0.0))
			response.erase("connections")
			response.erase("database_elapsed_ms")
			return response
	pipe.close()
	worker.clear()
	connection_count = 0
	return {"ok": false, "outcome_unknown": not readonly, "error": "SQLite worker response unavailable. Verify committed state before retrying."}

static func read_frame_bytes(pipe: FileAccess, count: int) -> PackedByteArray:
	var data = PackedByteArray()
	while data.size() < count:
		var part = pipe.get_buffer(count - data.size())
		if part.is_empty():
			break
		data.append_array(part)
	return data
