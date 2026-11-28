extends RefCounted
## Fixed stage names and numeric values only. No player or provider content.
const SQL = preload("res://systems/sqlite.gd")
const SAMPLE_LIMIT = 64
static var samples: Array[Dictionary] = []
static var counters: Dictionary = {}

static func record(stage: String, started: int) -> void:
	record_ms(stage, (Time.get_ticks_usec() - started) / 1000.0)

static func record_ms(stage: String, elapsed_ms: float) -> void:
	if samples.size() == SAMPLE_LIMIT:
		samples.pop_front()
	samples.append({"stage": stage, "elapsed_ms": elapsed_ms})

static func count(key: String) -> void:
	counters[key] = int(counters.get(key, 0)) + 1

static func snapshot() -> String:
	return "PERFORMANCE " + JSON.stringify({
		"timings": samples,
		"counters": counters,
		"sqlite": SQL.metrics(),
		"static_memory_bytes": Performance.get_monitor(Performance.MEMORY_STATIC),
		"static_memory_peak_bytes": Performance.get_monitor(Performance.MEMORY_STATIC_MAX),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	})
