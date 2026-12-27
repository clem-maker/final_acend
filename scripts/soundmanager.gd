extends Control

func _ready() -> void:
	pass


func play_music_level1() ->void:
	print("load_music")
	$musik.play()
func _on_musik_level1_finished() -> void:
	play_music_level1()
func play_music_loading_screen() ->void:
	$musik_loadingscreen.play()
	await $$musik_loadingscreen
func play_music_menu() ->void:
	$musik_menu.play()
func _on_musik_loadingscreen_finished() -> void:
	#get_tree().change_scene_to_file("res://scenes/intro.tscn")
	pass
