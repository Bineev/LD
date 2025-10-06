extends Area2D

class_name Res

var is_attracted
var player : Player
@export var res_type : DataManager.RES_TYPE
@export var res_count: float


func _process(delta: float) -> void:
	if is_attracted:
		var x_dir = 1 if player.global_position.x > global_position.x else -1
		var y_dir = 1 if player.global_position.y > global_position.y else -1
		global_position.x += delta * player.attract_speed * x_dir
		global_position.y += delta * player.attract_speed * y_dir


func _on_consume_area_body_entered(body: Node2D) -> void:
	player.consume_res(res_type, res_count)
	queue_free()
