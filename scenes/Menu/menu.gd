extends Control



@export var _principal:PackedScene

#@onready var _musica: AudioStreamPlayer = $Node/Musica
@onready var _efecto1 = $Node/Efecto1



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	pass # Replace with function body.


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		
		set_process_input(false)
		get_viewport().set_input_as_handled()
		_efecto1.play()
		
		await get_tree().create_timer(1).timeout
		
		get_tree().change_scene_to_packed(_principal)
		pass
