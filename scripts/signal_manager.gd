extends Node

signal on_cell_destroy(cell_coords: Vector2i)
signal on_enemy_get_hit(enemy: Enemy)
signal on_enemy_attack_player(damage: float, enemy_pos_x: float)
signal on_player_dead
signal on_player_get_res
signal on_player_get_hit
signal on_player_exit_from_base
