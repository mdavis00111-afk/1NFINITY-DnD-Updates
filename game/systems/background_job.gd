extends Node
## Owns the lifetime of one worker task, even if its UI recipient is removed.
## The job callable may access data objects and the serialized SQLite adapter only.
var job: Callable
var job_owner: RefCounted
var completed: Callable
var task_id = -1
var result: Variant

static func start(tree: SceneTree, work: Callable, owner: RefCounted, on_completed: Callable) -> void:
	var request = load("res://systems/background_job.gd").new()
	request.job = work
	request.job_owner = owner
	request.completed = on_completed
	tree.root.add_child.call_deferred(request)

func _ready() -> void:
	task_id = WorkerThreadPool.add_task(run_job)

func run_job() -> void:
	result = job.call()

func _process(_delta: float) -> void:
	if not WorkerThreadPool.is_task_completed(task_id):
		return
	WorkerThreadPool.wait_for_task_completion(task_id)
	task_id = -1
	set_process(false)
	if completed.is_valid():
		completed.call(result)
	queue_free()

func _exit_tree() -> void:
	if task_id != -1:
		WorkerThreadPool.wait_for_task_completion(task_id)
