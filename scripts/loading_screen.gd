extends Control

@export var next_scene : PackedScene 

func _ready() -> void:
	await Soundmanager.play_music_loading_screen()
	get_tree().change_scene_to_file("res://scenes/intro.tscn")
