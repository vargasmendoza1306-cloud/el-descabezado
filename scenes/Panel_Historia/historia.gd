extends Control



@export var _enemigos:Node

#@onready var _musica: AudioStreamPlayer = $Node/Musica
@onready var _efecto1 = $Node/Efecto1



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	pass # Replace with function body.


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		
		_efecto1.play()
		
		await get_tree().create_timer(1).timeout
		
		eliminar_enemigos()
		
		pass

func eliminar_enemigos() -> void:
	for enemigos in _enemigos.get_children():
		enemigos.queue_free()
		pass
	pass
