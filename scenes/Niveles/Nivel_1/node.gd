extends Node

signal nivel_completado
@export var efecto1:AudioStreamPlayer

func _ready() -> void:
	child_exiting_tree.connect(_on_child_exiting_tree)

func _on_child_exiting_tree(_node: Node) -> void:
	await get_tree().process_frame
	if get_child_count() == 0:
		
		efecto1.play()
		await get_tree().create_timer(1).timeout
		
		
		nivel_completado.emit()
