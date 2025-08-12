extends Node

var backend := preload("res://addons/goblin_text/backends/SingleBackend.gd").new()

func _ready() -> void:
	add_child(backend)

# Public API: call this anywhere in your game
func goblin_bark(profile: Dictionary, goblin_id: int) -> String:
	var seed := int(goblin_id) * 2654435761
	return backend.gen(
		profile.get("name","Gob"),
		profile.get("title","The Greedy"),
		profile.get("mood",""),
		profile.get("quirk",""),
		profile.get("haunt",""),
		seed
	)
