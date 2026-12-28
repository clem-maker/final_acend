extends Control
@export var musik_loadingscreen: AudioStreamPlayer

func play_music_level1() -> void:
	$musik_intro.play()


func _on_musik_finished() -> void:
	play_music_level1()


func play_music_loading_screen() -> void:
	$musik_loadingscreen.play()


func play_music_menu() -> void:
	$musik_menu.play()
