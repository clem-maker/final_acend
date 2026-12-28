extends Control
@export var musik_loadingscreen: AudioStreamPlayer

func play_music_level1() -> void:
	$musik_intro.play()


func _on_musik_finished() -> void:
	play_music_level1()


func play_music_loading_screen() -> void:
	$musik_loadingscreen.play()
	await $musik_loadingscreen.finished



func play_music_menu() -> void:
	$musik_menu.play()


func _on_musik_loadingscreen_finished() -> void:
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path == "res://shared/scenes/loading_screen.tscn":
		get_tree().change_scene_to_file("res://levels/ASCEND_Intro/scenes/intro.tscn")
