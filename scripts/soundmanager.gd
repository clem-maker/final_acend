extends Control

func _ready() -> void:
	play_music()
func play_music() ->void:
	print("load_music")
	$musik.play()
func _on_audio_stream_player_finished() -> void:
	play_music()
