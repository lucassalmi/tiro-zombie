class_name Mine
extends Node3D
## Mina no chão: arma em 1 s e explode quando um infectado ou um boss pisa. O soldado não dispara.

const GROUP := "mines"
const ARM_TIME := 1.0
const TRIGGER := 0.9 # m: infectado a esta distância dispara (no boss, a partir da casca dele)
const BOSS_SHARE := 0.25 # no boss vale um quarto da granada e não interrompe
const BLINK := 0.2

var main: Node
var _t := 0.0
var _model: Node3D

func _ready() -> void:
	add_to_group(GROUP)
	_model = MineModel.build()
	add_child(_model)
	main.sfx.play_at("mine_arm", global_position, -4.0)

func _physics_process(delta: float) -> void:
	_t += delta
	if _t < ARM_TIME: # pisca enquanto arma
		MineModel.glow(_model, 1.0 if fmod(_t, BLINK) < BLINK * 0.5 else 0.0)
		return
	MineModel.glow(_model, 0.75 + 0.25 * sin(_t * 3.0))
	if _stepped_on():
		remove_from_group(GROUP)
		set_physics_process(false)
		main.explode(global_position + Vector3.UP * 0.1, BOSS_SHARE)
		queue_free()

func _stepped_on() -> bool:
	for z in get_tree().get_nodes_in_group("zombies"):
		if not z.state in ["rise", "crawl", "dead"] and _near(z, TRIGGER):
			return true
	for b in get_tree().get_nodes_in_group("bosses"):
		if not b.state in ["rise", "dead"] and _near(b, TRIGGER + b.spec.capsule_radius):
			return true
	return false

func _near(body: Node3D, reach: float) -> bool:
	var to := body.global_position - global_position
	return Vector2(to.x, to.z).length() <= reach
