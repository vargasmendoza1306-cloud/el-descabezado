extends Node

signal stats_changed
signal player_damaged(amount: int, remaining_hp: int)
signal level_up(new_level: int)
signal room_changed(room_id: String)

const MAX_LEVEL: int = 4
const START_ROOM: String = "z1_s1"
const BASE_MAX_HP: int = 5
const BASE_DAMAGE: int = 1
const BASE_EXP_TO_NEXT: int = 100

var frases := {}
var first_memory_completed := false
var level: int = 1
var exp: int
var exp_to_next: int = BASE_EXP_TO_NEXT
var max_hp: int = BASE_MAX_HP
var hp: int = BASE_MAX_HP
var damage: int = BASE_DAMAGE
var unlocked_abilities: Array[String] = []
var current_room: String = START_ROOM
var visited_rooms: Array[String] = [START_ROOM]

func _ready() -> void:
	_clamp_state()

var inmunidad := 0.0

func _physics_process(delta: float) -> void:
	inmunidad = maxf(0.0, inmunidad - delta)

func take_damage(amount: int) -> void:
	if amount <= 0 or hp <= 0:
		return

	if inmunidad > 0:
		return
	inmunidad = 0.85
	var previous_hp := hp
	hp = maxi(hp - amount, 0)
	player_damaged.emit(previous_hp - hp, hp)
	stats_changed.emit()

func heal(amount: int) -> void:
	if amount <= 0 or hp <= 0 or hp >= max_hp:
		return

	hp = min(hp + amount, max_hp)
	stats_changed.emit()

func add_exp(amount: int) -> void:
	if amount <= 0 or hp <= 0:
		return

	if level >= MAX_LEVEL:
		level = MAX_LEVEL
		exp = 0
		stats_changed.emit()
		return

	exp += amount
	var leveled_up: bool = false

	while level < MAX_LEVEL and exp >= exp_to_next:
		exp -= exp_to_next
		level += 1
		leveled_up = true

		max_hp += 1
		hp = max_hp
		damage += 1
		exp_to_next = int(round(exp_to_next * 1.35))

		if level == 2 and not ("dash" in unlocked_abilities):
			unlocked_abilities.append("dash")
		elif level == 3 and not ("eco_del_cuello" in unlocked_abilities):
			unlocked_abilities.append("golpe_reforzado")

		level_up.emit(level)

		if level >= MAX_LEVEL:
			exp = 0
			break

	if level >= MAX_LEVEL:
		level = MAX_LEVEL
		exp = 0

	if leveled_up or amount > 0:
		stats_changed.emit()

func can_use_dash() -> bool:
	return hp > 0 and first_memory_completed and level >= 2 and "dash" in unlocked_abilities


func complete_first_memory() -> void:
	if first_memory_completed or hp <= 0:
		return

	first_memory_completed = true
	Dialogos.recordar("herradura", "¡Mi caballo! Aquella noche iba montado.")
	add_exp(BASE_EXP_TO_NEXT)


func enter_room(room_id: String) -> void:
	if room_id.is_empty():
		return

	current_room = room_id
	if not (room_id in visited_rooms):
		visited_rooms.append(room_id)

	room_changed.emit(current_room)

func reset_state() -> void:
	inmunidad = 0
	frases.clear()
	Dialogos.limpiar()
	first_memory_completed = false
	level = 1
	exp = 0
	exp_to_next = BASE_EXP_TO_NEXT
	max_hp = BASE_MAX_HP
	hp = BASE_MAX_HP
	damage = BASE_DAMAGE
	unlocked_abilities.clear()
	current_room = START_ROOM
	visited_rooms = [START_ROOM]

	stats_changed.emit()
	room_changed.emit(current_room)

func _clamp_state() -> void:
	if level > MAX_LEVEL:
		level = MAX_LEVEL
		exp = 0
	if hp > max_hp:
		hp = max_hp
	if hp < 0:
		hp = 0
