extends AudioStreamPlayer2D
signal activar_efectoxd


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	activar_efectoxd.connect(animacion)
	
	
	
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass




func animacion():
	play()
