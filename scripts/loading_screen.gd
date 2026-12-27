extends Control

@export var next_scene : PackedScene 

func _ready() -> void:
	await Soundmanager.play_music_loading_screen()
	Soundmanager.play_music_level1()
	SceneLoader.change_Scene("res://scenes/intro.tscn")
	
