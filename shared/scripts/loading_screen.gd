extends Control
@export var next_scene_path: String = ""
var _progress := []

func _ready():
	ResourceLoader.load_threaded_request(next_scene_path)
	Soundmanager.play_music_loading_screen()
func _process(_delta):
	var status := ResourceLoader.load_threaded_get_status(next_scene_path, _progress)
	if not _progress.is_empty():
		$ProgressBar.value = _progress[0] * 100.0
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			$ProgressBar.value = 100
			var scene = ResourceLoader.load_threaded_get(next_scene_path)
			
			var tree = get_tree()          # ← capture before suspending
			await Soundmanager.musik_loadingscreen.finished
			tree.change_scene_to_packed(scene)   
		ResourceLoader.THREAD_LOAD_FAILED:
			push_error("Failed to load: " + next_scene_path)   
#
