extends Area2D

@export var player : Player

var base_ore: float
var base_bio: float

@onready var res_transition_timer: Timer = %res_transition_timer
@onready var base_ore_count: Label = %base_ore_count
@onready var base_bio_count: Label = %base_bio_count


func _ready() -> void:
	update_ui()


func _on_body_entered(body: Node2D) -> void:
	player = body
	player.is_at_base = true
	if res_transition_timer.time_left == 0:
		res_transition_timer.start()

func open_update():
	pass


func _on_res_transition_timer_timeout() -> void:
	if player.ore > 0:
		player.ore -= 1
		base_ore += 1
	if player.bio > 0:
		player.bio -= 1
		base_bio += 1
	if player.ore == 0 and player.bio == 0:
		res_transition_timer.stop()
	update_ui()
	SignalManager.on_player_get_res.emit()


func update_ui():
	base_ore_count.text = str(int(base_ore))
	base_bio_count.text = str(int(base_bio))


func _on_body_exited(body: Node2D) -> void:
	player.is_at_base = false
	if player.is_out_base:
		return
	player.is_out_base = true
	SignalManager.on_player_exit_from_base.emit()
	
