extends Control

@export_file("*.tscn") var next_scene_path: String
# Keep scripts with nested preloads on the main thread. Loading them for
# the first time on Godot 4.8's worker leaves RefCounted objects at exit.
@export var startup_scripts: Array[Script] = []
var _progress := []

func _ready() -> void:
	var error := ResourceLoader.load_threaded_request(next_scene_path, "PackedScene")
	if error != OK:
		fail_load(error_string(error))
		return
	Soundmanager.play_music_loading_screen()

func _process(_delta: float) -> void:
	var status := ResourceLoader.load_threaded_get_status(next_scene_path, _progress)
	if not _progress.is_empty():
		$ProgressBar.value = _progress[0] * 100.0
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			$ProgressBar.value = 100
			# Audio and loading can finish in either order. Consume the request once.
			if Soundmanager.musik_loadingscreen.playing:
				return
			set_process(false)
			var scene := ResourceLoader.load_threaded_get(next_scene_path) as PackedScene
			if scene == null:
				fail_load("Expected a PackedScene")
				return
			var error := get_tree().change_scene_to_packed(scene)
			if error != OK:
				fail_load(error_string(error))
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			fail_load("Threaded load failed")

func fail_load(reason: String) -> void:
	set_process(false)
	push_error("Cannot load %s (%s)" % [next_scene_path, reason])
	get_tree().change_scene_to_file("res://shared/coop/menu.tscn")
