class_name Molotov
extends RigidBody3D
## Coquetel molotov no ar: quica nas peças, nos muros e nas bocas de túnel com um toque de vidro e só quebra
## quando encosta no chão, onde abre o fogo. Parado em cima de uma peça, rola para a beira mais próxima.

const GROUP := "molotovs"
const RADIUS := 0.09
const UP_NORMAL := 0.7 # contato com a normal para cima: algo embaixo da garrafa
const FLOOR_HEIGHT := 0.15 # e perto do zero: é o chão
const TAP_IMPULSE := 0.5 # batida (kg·m/s) que faz barulho de vidro
const TAP_GAP := 0.12
const REST_SPEED := 0.7 # parada em cima de uma peça
const ROLL_SPEED := 2.2
const ROLL_HOP := 0.9
const MAX_TIME := 6.0 # segurança: depois disto quebra no chão livre mais perto

# o fogo que ela abre
const FIRE_RADIUS := 1.5 # 3 m de largura
const FIRE_LIFE := 6.0
const FIRE_INFECTED_DPS := 60.0
const FIRE_BOSS_DPS := 25.0
const FIRE_SOLDIER_DPS := 12.0
const FIRE_AFTERBURN := 3.0 # s que o infectado segue queimando depois de sair

var main: Node
var _t := 0.0
var _tap_at := -1.0
var _floor_at := Vector3.INF
var _on_piece := false
var _tapped := false

func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 8
	collision_mask = 1
	mass = 0.6
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.9
	physics_material_override = pm
	angular_damp = 2.0
	linear_damp = 0.3
	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = RADIUS
	shape.shape = sph
	add_child(shape)
	add_child(MolotovModel.build())
	angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))

## Só lê os contatos; quem age é o _physics_process (aqui não se pode criar nós).
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	for i in state.get_contact_count():
		if state.get_contact_impulse(i).length() > TAP_IMPULSE:
			_tapped = true
		if state.get_contact_local_normal(i).y > UP_NORMAL:
			var at := state.get_contact_collider_position(i)
			if at.y < FLOOR_HEIGHT:
				_floor_at = at
			else:
				_on_piece = true

func _physics_process(delta: float) -> void:
	_t += delta
	if _floor_at != Vector3.INF:
		_break(_floor_at)
		return
	if _tapped and _t - _tap_at >= TAP_GAP:
		_tap_at = _t
		main.sfx.play_at("bottle_tap", global_position, -4.0, 0.1)
	_tapped = false
	if _t > MAX_TIME:
		var out := _way_out()
		_break(global_position + out)
		return
	if _on_piece and Vector2(linear_velocity.x, linear_velocity.z).length() < REST_SPEED:
		var out := _way_out()
		linear_velocity = out.normalized() * ROLL_SPEED + Vector3.UP * ROLL_HOP
		sleeping = false
	_on_piece = false

func _break(at: Vector3) -> void:
	main.break_molotov(at)
	remove_from_group(GROUP)
	set_physics_process(false)
	queue_free()

## Para onde fica o chão livre mais perto (dentro da arena, fora das peças e dos poços).
func _way_out() -> Vector3:
	var edge := ArenaLayout.HALF_SIZE - 0.3
	for step in range(1, 26):
		var r := step * 0.2
		for k in 16:
			var off := Vector3(r, 0, 0).rotated(Vector3.UP, TAU * k / 16.0)
			var p := global_position + off
			if absf(p.x) < edge and absf(p.z) < edge and not ArenaLayout.is_blocked(p, RADIUS + 0.05):
				return off
	return -Vector3(global_position.x, 0, global_position.z) # não achou: para o meio
