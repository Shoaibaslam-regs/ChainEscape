class_name SoftLoader
extends RefCounted
## Loads pictures in the background, so a screen full of them opens at once
## and they appear a moment later, instead of the screen waiting for them.

## At most this many pictures are handed over per frame.
const PER_FRAME := 2
## Each: [path, owner (weak), callable taking the texture].
static var _waiting: Array[Array] = []


## Calls [param done] with the picture at [param path]: right away if it is
## in memory, otherwise in a later frame. Nothing happens if [param owner]
## is gone by then.
static func fetch(path: String, owner: Node, done: Callable) -> void:
	if ResourceLoader.has_cached(path) or ResourceLoader.load_threaded_request(path) != OK:
		done.call(load(path))
		return
	_waiting.append([path, weakref(owner), done])
	var tree := Engine.get_main_loop() as SceneTree
	if not tree.process_frame.is_connected(_hand_over):
		tree.process_frame.connect(_hand_over)


## A picture that just came in appears softly.
static func fade_in(art: CanvasItem) -> void:
	if not art.is_inside_tree():
		return
	art.self_modulate.a = 0.0
	art.create_tween().tween_property(art, "self_modulate:a", 1.0, 0.15)


static func is_busy() -> bool:
	return not _waiting.is_empty()


static func _hand_over() -> void:
	var given := 0
	var jobs := _waiting
	# What a picture's taker asks for joins the new list.
	_waiting = []
	for job: Array in jobs:
		var path: String = job[0]
		if given >= PER_FRAME or ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_waiting.append(job)
			continue
		# Taken even when nobody waits any more: that ends the request.
		var picture := ResourceLoader.load_threaded_get(path) as Texture2D
		if (job[1] as WeakRef).get_ref() == null:
			continue
		given += 1
		(job[2] as Callable).call(picture)
	if _waiting.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_hand_over)
