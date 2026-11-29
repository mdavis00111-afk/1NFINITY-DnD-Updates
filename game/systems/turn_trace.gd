extends RefCounted
## Local, bounded diagnostics. Campaign data lives only in this session buffer.
const SETTINGS = preload("res://systems/settings_cache.gd")
const MAX_ENTRIES = 3072
const MAX_CHARS = 8 * 1024 * 1024
const MAX_ENTRY = 128 * 1024
static var mutex = Mutex.new()
static var sessions: Dictionary = {}
static var workers: Dictionary = {}

var database: String
var current: Dictionary = {}
var entries: Array[String] = []
var total = 0
var omitted = 0
var clipped = 0
var order = 0
var api_key = ""
var credential = RegEx.new()

func _init(path: String) -> void:
	database = ProjectSettings.globalize_path(path)
	credential.compile("(?i)AIza[A-Za-z0-9_-]{30,}|((?:authorization|x-goog-api-key|api[_ -]?key|access[_ -]?token|password|credentials?)\\s*[\"']?\\s*[:=]\\s*[\"']?)(?:(?:bearer|basic)\\s+)?[^\\s\\\\\"',;}]+")
	refresh_secret()
	mutex.lock()
	sessions[database] = self
	mutex.unlock()

func refresh_secret() -> void:
	var configured = str(SETTINGS.get_value("gemini","api_key","")).strip_edges()
	mutex.lock()
	api_key = configured
	mutex.unlock()

func close() -> void:
	mutex.lock()
	if sessions.get(database)==self:
		sessions.erase(database)
	mutex.unlock()

func set_context(value: Dictionary) -> void:
	mutex.lock()
	current = value.duplicate()
	mutex.unlock()

static func context_for_database(path: String) -> Dictionary:
	var database_path=ProjectSettings.globalize_path(path)
	mutex.lock()
	var trace: Variant=sessions.get(database_path)
	var context: Dictionary={}
	if trace!=null:
		if OS.get_thread_caller_id()==OS.get_main_thread_id():
			context=trace.current.duplicate()
		else:
			var worker: Dictionary=workers.get(OS.get_thread_caller_id(),{})
			if worker.get("trace")==trace:
				context=worker["context"].duplicate()
	var captured = {"trace":trace,"context":context} if not context.is_empty() else {}
	mutex.unlock()
	return captured

static func set_worker_context(captured: Dictionary) -> void:
	mutex.lock()
	if captured.is_empty():
		workers.erase(OS.get_thread_caller_id())
	else:
		workers[OS.get_thread_caller_id()]=captured
	mutex.unlock()

static func captured_entry(captured: Dictionary,sender: String,recipient: String,stage: String,value: Variant) -> void:
	if not captured.is_empty():
		captured["trace"].record(sender,recipient,stage,value,captured["context"])

func record(sender: String,recipient: String,stage: String,value: Variant,context: Dictionary={},model: String="") -> void:
	mutex.lock()
	if sessions.get(database)!=self:
		mutex.unlock()
		return
	var scope=current if context.is_empty() else context
	if scope.get("request_id","").is_empty():
		mutex.unlock()
		return
	var body = value if value is String else JSON.stringify(value,"\t")
	if not api_key.is_empty():
		body=body.replace(api_key,"[REDACTED]")
	body=credential.sub(body,"[REDACTED]",true)
	if body.length()>MAX_ENTRY:
		var original=body.length()
		body=body.left(MAX_ENTRY)+"\n[Entry truncated. Recorded %d of %d characters.]" % [MAX_ENTRY,original]
		clipped+=1
	order+=1
	var heading = "#%d | Turn %s | Request %s | Encounter %s | %s -> %s | %s" % [order,str(scope.get("turn","unavailable")),scope["request_id"],str(scope.get("encounter","unavailable")),sender,recipient,stage]
	if not str(scope.get("attempt","")).is_empty():
		heading+=" | Attempt "+str(scope["attempt"])
	if not model.is_empty():
		heading+=" | Model "+model
	if not api_key.is_empty():
		heading=heading.replace(api_key,"[REDACTED]")
	heading=credential.sub(heading,"[REDACTED]",true)
	var entry = heading+"\n"+body
	entries.append(entry)
	total+=entry.length()
	while entries.size()>MAX_ENTRIES or total>MAX_CHARS:
		total-=entries.pop_front().length()
		omitted+=1
	mutex.unlock()

func export() -> String:
	mutex.lock()
	var header = "1NFINITY D&D · Turn Log\nScope: current campaign, since this gameplay controller was opened. Earlier sessions and pre-capture stages are unavailable.\nEntries are in capture order. Request IDs correlate turns; SQLite results are the gameplay bridge's returned data. Background reads outside gameplay and HTTP headers/full provider envelopes are outside this trace. Credentials are redacted.\nDropped oldest entries: %d. Oversized entries clipped during this session: %d.\n" % [omitted,clipped]
	var output = header + ("\nNo gameplay stages captured yet." if entries.is_empty() else "\n"+"\n\n".join(entries))
	mutex.unlock()
	return output
