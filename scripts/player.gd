extends CharacterBody2D

class_name Player

@export var bullet: PackedScene

@export var player_name: String = "Subject"
@export var player_number: int = 2289
@export var speed: float = 100
@export var jump_speed: float = -200
@export var accel: float = 0.5
@export var deccel: float = 0.3
@export var gravity: float = 500
@export var health: float = 5
@export var shoot_speed: float = 0.3
@export var attract_speed : float = 80
@export var damage: float = 1
@export var exploring_time: float = 120
@export var time_to_remove_health_unit: float = 10

var remaining_time: float
var current_health: float
var bio: float
var ore: float
var last_atack_side: float = 1

@onready var animation_player: AnimationPlayer = %AnimationPlayer
@onready var sprite_2d: Sprite2D = %Sprite2D
@onready var timer: Timer = %Timer
@onready var shoot_timer: Timer = %ShootTimer
@onready var hit_timer: Timer = %hit_timer

var custom_is_on_floor: bool
var current_state: STATE
var is_can_shoot: bool = true
var is_shooting: bool
var is_can_be_hitted: bool = true
var is_dead: bool
var is_at_base: bool
var is_out_base: bool
var cell_dict : Array[Dictionary]
var level : Level

enum STATE {
	IDLE, RUN, JUMP, SHOOT, HIT, DEAD
}

func _ready() -> void:
	current_health = health
	SignalManager.on_enemy_attack_player.connect(get_hit)

func get_input():
	if Input.is_action_just_pressed("jump") and custom_is_on_floor:
		velocity.y = jump_speed
		current_state = STATE.JUMP
		
	if Input.is_action_just_released("jump"):
		velocity.y = velocity.y / 5
	
	var dir_x = Input.get_action_strength("right") - Input.get_action_strength("left")

	if dir_x == 0:
		if not is_shooting and is_can_be_hitted:
			current_state = STATE.IDLE
		velocity.x = lerp(velocity.x, 0.0, deccel)
	else:
		if not is_shooting and is_can_be_hitted:
			current_state = STATE.RUN
		sprite_2d.flip_h = dir_x < 0
		velocity.x = lerp(velocity.x, dir_x * speed, accel)
	
	if velocity.y < 0 and not is_shooting and is_can_be_hitted:
		current_state = STATE.JUMP
	
	if is_shooting:
		current_state = STATE.SHOOT
	
	if current_state == STATE.HIT:
		velocity.y = jump_speed / 1.5
		velocity.x = last_atack_side * speed / 2
	
	velocity.x = clampf(velocity.x, -speed, speed)
	
	if Input.is_action_just_pressed("shoot"):
		shoot(sprite_2d.flip_h)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	check_is_on_floor()
	get_input()
	update_movement(delta)
	move_and_slide()
	set_anim_by_state()


func update_movement(delta: float):
	velocity.y += gravity * delta


func set_anim_by_state():
	if current_state == STATE.IDLE:
		animation_player.play("RESET")
	elif current_state == STATE.RUN:
		animation_player.play("move")
	elif current_state == STATE.JUMP:
		animation_player.play("jump")
	elif current_state == STATE.SHOOT:
		animation_player.play("shoot")
	elif current_state == STATE.HIT:
		animation_player.play("hit")
	elif current_state == STATE.DEAD:
		animation_player.play("death")


func check_is_on_floor():
	if is_on_floor():
		timer.start()
		custom_is_on_floor = true
	else:
		if timer.wait_time == 0:
			custom_is_on_floor = false


func _on_timer_timeout() -> void:
	if not is_on_floor():
		custom_is_on_floor = false


func shoot(is_flip: bool):
	if not is_can_shoot:
		return
	shoot_timer.wait_time = shoot_speed
	shoot_timer.start()
	is_can_shoot = false
	var new_bullet = bullet.instantiate()
	new_bullet.player = self
	get_parent().add_child(new_bullet)
	new_bullet.global_position.y = global_position.y + 2
	if is_flip:
		new_bullet.direction = -1
		new_bullet.global_position.x = global_position.x - 5
	else:
		new_bullet.direction = 1
		new_bullet.global_position.x = global_position.x + 5
	is_shooting = true


func _on_shoot_timer_timeout() -> void:
	is_can_shoot = true
	is_shooting = false
	

func add_cell_to_tracking(cell_coords, is_getting_hit):
	var new_entry = {
		"coords" : cell_coords,
		"hits_count" : 1
	}
	
	var is_cell_in_dict : bool
	for cell in cell_dict:
		if cell_coords == cell.coords:
			is_cell_in_dict = true
			cell.hits_count += 1
			if cell.hits_count >= get_required_hits_by_atlas(cell_coords):
				SignalManager.on_cell_destroy.emit(cell_coords)
				cell_dict.erase(cell)
				break

	if not is_cell_in_dict:
		cell_dict.append(new_entry)


func get_required_hits_by_atlas(cell_coord):
	var tile_map_layer : TileMapLayer = level.get_tile_map_layer()
	var cell_atlas = tile_map_layer.get_cell_atlas_coords(cell_coord)
	if cell_atlas.x == 9 or cell_atlas.x == 10:
		return clamp(6 / damage, 1, 6)
	else:
		return clamp(3 / damage, 1, 3)


func _on_res_scanner_area_area_entered(area: Area2D) -> void:
	var res : Res = area
	res.is_attracted = true
	
	
func consume_res(res_type: DataManager.RES_TYPE, res_count: float):
	if res_type == DataManager.RES_TYPE.ORE:
		ore += res_count
	if res_type == DataManager.RES_TYPE.BIO:
		bio += res_count
	if res_type == DataManager.RES_TYPE.HEALTH:
		current_health = clamp(current_health + res_count, 0, health)
	SignalManager.on_player_get_res.emit()


func get_hit(damage: float, enemy_pos_x: float):
	current_health = clamp(current_health - damage, 0, health)
	SignalManager.on_player_get_hit.emit()
	if current_health <= 0:
		level.player_die_in_field()
	current_state = STATE.HIT
	if enemy_pos_x > global_position.x:
		last_atack_side = -1
	else:
		last_atack_side = 1
	hit_timer.start()
	is_can_shoot = false
	is_can_be_hitted = false
	
	
func die():
	current_state = STATE.DEAD
	is_dead = true
	animation_player.play("death")
	bio = 0
	ore = 0
	SignalManager.on_player_dead.emit()


func _on_hit_timer_timeout() -> void:
	is_can_be_hitted = true
	is_can_shoot = true
	velocity.y = velocity.y / 5


func resp_new_player():
	current_state = STATE.IDLE
	global_position = Vector2(129, 116)
	bio = 0
	ore = 0
	current_health = health
	is_shooting = false
	is_can_be_hitted = true
	is_dead = false
	is_can_shoot = true
	player_number += 1
	is_at_base = true
	is_out_base = false
