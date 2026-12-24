extends Node3D
## Connect to a future level director. This scene does not load Level 1.
signal entrance_reached(player: CharacterBody3D)

var title_music: AudioStreamPlayer
var resume_at := 0.0


func _ready() -> void:
	$Player.global_transform = $PlayerSpawn.global_transform
	$MainTowerSlot/EntranceTrigger.body_entered.connect(_on_entry)
	# The menu autoload starts on F6 too. Leave effects and other music alone.
	#var music := get_node_or_null("/root/Soundmanager/AudioStreamPlayer") as AudioStreamPlayer
	#if not music:
	#	music = get_node_or_null("/root/Soundmanager/musik") as AudioStreamPlayer
	#if music and music.playing and music.stream.resource_path.ends_with("Title Screen.wav"):
	#	title_music = music
	#	resume_at = music.get_playback_position()
	#	music.stop()


func _exit_tree() -> void:
	if get_node_or_null("/root/FloorTransition") and get_node("/root/FloorTransition").busy:
		return
	if is_instance_valid(title_music) and not title_music.playing and title_music.stream and title_music.stream.resource_path.ends_with("Title Screen.wav"):
		title_music.play.call_deferred(resume_at)


func _on_entry(body: Node3D) -> void:
	if body == $Player:
		entrance_reached.emit($Player)
