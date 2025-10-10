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
@onready var label_dialog: Label = %label_dialog
@onready var add_letter_timer: Timer = %add_letter_timer
@onready var skip_replic_timer: Timer = %skip_replic_timer
@onready var dialog_rect: ColorRect = %dialog_rect
@onready var animplayer_transition: AnimationPlayer = %animplayer_transition
@onready var start_timer: Timer = %start_timer

var previous_exploring_timer_time: int
var is_should_update_timer_text: bool = true
var is_radiation_phase_start: bool
var is_should_show_full_replic: bool
var is_end_day_on_base: bool
var day: int = 1
var current_replic_counter: int

var replics: Array
var end_replics: Array
var current_replics: Array
var current_replic: String


func _ready() -> void:
	player.level = self
	SignalManager.on_cell_destroy.connect(destroy_cell)
	SignalManager.on_player_get_res.connect(update_ui)
	SignalManager.on_player_get_hit.connect(update_ui)
	SignalManager.on_player_exit_from_base.connect(start_radiation_timer)
	SignalManager.on_player_dead.connect(reset_timers)
	update_ui()
	reset()
	run_start_timer()
	

func _process(delta: float) -> void:
	if is_end_day_on_base:
		return
	if is_should_update_timer_text and player.is_out_base:
		update_timer()
	if is_radiation_phase_start and player.is_at_base:
		end_day()


func set_game_replics():
	var start_game_replics = [
	"Congratulations on the initialization, %s" % (player.player_name + str(player.player_number)),
	"You have %d seconds to explore the area safely, extract resources and bring them to the base" % player.exploring_time,
	"When the safe time is up, your body will start destroying itself"
	]
	
	var second_day_replics = [
		"Good morning, %s. Try to activate the upgrade modules, maybe you will have enough resources" % (player.player_name + str(player.player_number))
	]
	
	replics.clear()
	replics.append_array([start_game_replics, second_day_replics])


func set_end_day_replics():
	var end_day_replics_1 = [
		"It's a pity to destroy such a useful one. But you have to understand that it's necessary."
	]
	var end_day_replics_2 = [
		"Do not regret your mortal body. Each of us makes a sacrifice."
	]
	end_replics.append_array([end_day_replics_1, end_day_replics_2])

func start_dialog():
	label_dialog.text = ""
	if current_replics.size() <= current_replic_counter:
		player.set_physics_process(true)
		dialog_rect.visible = false
		return
	dialog_rect.visible = true
	current_replic = current_replics[current_replic_counter]
	add_letter_timer.start()


func start_end_day_dialog():
	label_dialog.text = ""
	if current_replic_counter >= 1:
		player.die()
		dialog_rect.visible = false
		animplayer_transition.play("close")
		return
	dialog_rect.visible = true
	current_replic = current_replics[current_replic_counter]
	add_letter_timer.start()


func _on_add_letter_timer_timeout() -> void:
	var size = current_replic.length()
	if is_should_show_full_replic:
		label_dialog.text += current_replic
	if size == 0 or is_should_show_full_replic:
		add_letter_timer.stop()
		current_replic_counter += 1
		skip_replic_timer.start()
		return
	label_dialog.text += current_replic.left(1)
	current_replic = current_replic.right(size - 1)


func _on_skip_replic_timer_timeout() -> void:
	if is_end_day_on_base:
		start_end_day_dialog()
	else:
		start_dialog()


func get_replics_by_day():
	if replics.size() <= day - 1:
		return []
	return replics[day - 1]

func get_end_replics():
	return end_replics.pick_random()

func reset():
	player.resp_new_player()
	update_ui()
	is_radiation_phase_start = false
	is_end_day_on_base = false
	is_should_show_full_replic = false
	is_should_update_timer_text = true
	previous_exploring_timer_time = 0
	label_exploring_time.text = ""

func start_day():
	animplayer_transition.play("open")
	current_replic_counter = 0
	set_game_replics()
	set_end_day_replics()
	current_replics = get_replics_by_day()
	start_dialog()


func end_day():
	day += 1
	current_replic_counter = 0
	is_end_day_on_base = true
	current_replics = get_end_replics()
	to_death_timer.stop()
	
	start_end_day_dialog()

func start_radiation_timer():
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
		player_die_in_field()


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


func reset_timers():
	exploring_timer.stop()
	to_death_timer.stop()
	add_letter_timer.stop()
	skip_replic_timer.stop()
	animplayer_health.stop()
	animplayer_danger.stop()


func _on_start_timer_timeout() -> void:
	start_day()


func run_start_timer():
	animplayer_transition.play("open")
	start_timer.start()


func player_die_in_field():
	reset_timers()
	is_should_update_timer_text = false
	day += 1
	current_replic_counter = 0
	player.die()
	dialog_rect.visible = false
	animplayer_transition.play("close")
