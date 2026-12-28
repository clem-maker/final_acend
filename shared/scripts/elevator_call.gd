extends StaticBody3D

# This floor has a fixed elevator facade. Expose the call for a future lift controller.
signal called(actor: CharacterBody3D)

func _on_called(actor: CharacterBody3D, _active: bool) -> void:
	$Interaction.enabled = false
	$Indicator.text = "WAIT"
	$Ring.material_override.emission = Color("ffc56b")
	$Pilot.visible = true
	called.emit(actor)
	await get_tree().create_timer(3.0).timeout
	$Indicator.text = "CALL"
	$Pilot.visible = false
	$Ring.material_override.emission = Color("79bcb5")
	$Interaction.enabled = true
