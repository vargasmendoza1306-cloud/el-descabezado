extends Area2D

func _ready() -> void:
	visible = not GameState.first_memory_completed
	monitoring = visible
	body_entered.connect(_recoger)

func _recoger(cuerpo: Node2D) -> void:
	if cuerpo.is_in_group("jugador") and GameState.hp > 0 and not GameState.first_memory_completed:
		GameState.complete_first_memory()
		queue_free()
