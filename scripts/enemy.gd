extends CharacterBody2D

class_name Enemy

var bio_scene : PackedScene = preload("res://scenes/bio.tscn")

var is_attacking: bool
var is_dead: bool
var player: Player
var gravity = 100
var speed = 50
@export var damage: float = 1
@export var health: float
var current_health: float
var moving_counter = 0
var dir = 1

@onready var animation_player: AnimationPlayer = %AnimationPlayer
@onready var collision_shape_2d: CollisionShape2D = %CollisionShape2D
@onready var player_attack_area: Area2D = %player_attack_area


func _ready() -> void:
	current_health = health
	SignalManager.on_enemy_get_hit.connect(get_hit)
	player = get_parent().get_parent().player
	print(get_parent().get_parent())
	


func _process(delta: float) -> void:
	if is_dead:
		return
	if is_attacking:
		velocity = global_position.direction_to(player.global_position) * speed
	else:
		moving_counter += 1
		if moving_counter > 100:
			moving_counter = 0
			dir *= -1
		velocity.x = (speed / 2) * dir
	velocity.y = gravity
	move_and_slide()

func attack():
	pass


func _on_monitoring_area_body_entered(body: Node2D) -> void:
	player = body
	is_attacking = true


func _on_monitoring_area_body_exited(body: Node2D) -> void:
	is_attacking = false


func get_hit(enemy: Enemy):
	if not enemy == self:
		return
	current_health = clamp(current_health - player.damage, 0, health)
	if current_health == 0:
		die()


func die():
	is_dead = true
	animation_player.play("death")
	collision_layer = 0
	player_attack_area.monitoring = false
	

func after_die():
	var bio : Res = bio_scene.instantiate()
	player.level.add_child(bio)
	bio.global_position = global_position
	bio.player = player
	bio.monitorable = true
	queue_free()


# TODO получение урона от врага


func _on_run_timer_timeout() -> void:
	animation_player.play("run")


func _on_player_attack_area_body_entered(body: Node2D) -> void:
	SignalManager.on_enemy_attack_player.emit(damage, global_position.x)
