extends Area2D

@export var speed: float = 300
var direction: float = 0
var player : Player


func _process(delta: float) -> void:
	global_position.x += speed * delta * direction
	if global_position.x > player.global_position.x + 160 or global_position.x < player.global_position.x - 160:
		queue_free() 


func _on_timer_timeout() -> void:
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	var tile_layer: TileMapLayer = body
	if not tile_layer:
		return
	var cell_coord = tile_layer.local_to_map(global_position)
	player.add_cell_to_tracking(cell_coord, true)
	queue_free()


func _on_enemy_monitoring_body_entered(body: Node2D) -> void:
	var enemy : Enemy = body
	enemy.player = player
	SignalManager.on_enemy_get_hit.emit(enemy)
	queue_free()
