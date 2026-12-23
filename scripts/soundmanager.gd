extends Control

func _ready() -> void:
	play_music()
func play_music() ->void:
	$AudioStreamPlayer.play()
func _on_audio_stream_player_finished() -> void:
	play_music()
