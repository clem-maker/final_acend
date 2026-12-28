extends Node


func change_Scene(Scene : String)->void:
	get_tree().change_scene_to_file(Scene)
