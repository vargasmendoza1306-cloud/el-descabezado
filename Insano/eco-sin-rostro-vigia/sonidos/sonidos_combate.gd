extends RefCounted

static func reproducir(origen: Node2D, sonido: AudioStream, volumen_db: float = -4.0) -> void:
	var reproductor := AudioStreamPlayer2D.new()
	reproductor.stream = sonido
	reproductor.volume_db = volumen_db
	reproductor.max_distance = 650.0
	origen.add_child(reproductor)
	reproductor.finished.connect(reproductor.queue_free)
	reproductor.play()
