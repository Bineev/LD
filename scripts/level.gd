extends Node2D

class_name Level

@export var ore_scene : PackedScene
@export var health_unit_scene : PackedScene

@onready var tile_map_layer: TileMapLayer = %TileMapLayer
@onready var player: Player = %Player
@onready var label_ore_count: Label = %label_ore_count
@onready var label_bio_count: Label = %label_bio_count
@onready var health_container: HBoxContainer = %health_container
@onready var exploring_timer: Timer = %exploring_timer
@onready var to_death_timer: Timer = %to_death_timer
@onready var label_exploring_time: Label = %label_exploring_time
@onready var animplayer_health: AnimationPlayer = %animplayer_health
@onready var animplayer_danger: AnimationPlayer = %animplayer_danger

var previous_exploring_timer_time: int
var is_should_update_timer_text: bool = true
var is_radiation_phase_start: bool

func _ready() -> void:
	player.level = self
	SignalManager.on_cell_destroy.connect(destroy_cell)
	SignalManager.on_player_get_res.connect(update_ui)
	SignalManager.on_player_get_hit.connect(update_ui)
	SignalManager.on_player_exit_from_base.connect(start_radiation_timer)
	update_ui()


func _process(delta: float) -> void:
	if is_should_update_timer_text and player.is_out_base:
		update_timer()


func start_radiation_timer():
	print(player.exploring_time)
	exploring_timer.wait_time = player.exploring_time
	exploring_timer.start()
	to_death_timer.wait_time = player.time_to_remove_health_unit



func get_tile_map_layer():
	return tile_map_layer
	

func destroy_cell(cell_coords: Vector2i):
	var cell_atlas = tile_map_layer.get_cell_atlas_coords(cell_coords)
	var pos = tile_map_layer.map_to_local(cell_coords)
	tile_map_layer.erase_cell(cell_coords)
	if cell_atlas.x == 9 or cell_atlas.x == 10:
		var ore : Res = ore_scene.instantiate()
		call_deferred("add_child", ore)
		ore.global_position = pos
		ore.player = player
		ore.monitorable = true


func update_ui():
	label_ore_count.text = str(int(player.ore))
	label_bio_count.text = str(int(player.bio))
	
	for child in health_container.get_children():
		health_container.remove_child(child)
	for i in range(player.current_health):
		var health_unit = health_unit_scene.instantiate()
		health_container.add_child(health_unit)
	


func _on_exploring_timer_timeout() -> void:
	to_death_timer.start()
	animplayer_health.play("blink_health")


func _on_to_death_timer_timeout() -> void:
	player.current_health = clamp(player.current_health - 1, 0, player.health)
	update_ui()
	if player.current_health == 1:
		to_death_timer.stop()
		to_death_timer.wait_time = player.time_to_remove_health_unit * 1.5
		to_death_timer.start()
	if player.current_health == 0:
		to_death_timer.stop()
		player.die()


func update_timer():
	var text = "safe exploring\n"
	if previous_exploring_timer_time != int(exploring_timer.time_left):
		previous_exploring_timer_time = int(exploring_timer.time_left)
		label_exploring_time.text = text + str(previous_exploring_timer_time)
	if previous_exploring_timer_time == 0 and is_should_update_timer_text:
		label_exploring_time.text = "!!! attention !!!\n radiation level exceeded"
		is_should_update_timer_text = false
		animplayer_danger.play("danger")
		is_radiation_phase_start = true
	if player.is_at_base and is_radiation_phase_start:
		print("start dialog then player die")
