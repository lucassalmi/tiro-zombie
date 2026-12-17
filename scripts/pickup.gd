class_name Pickup
extends Node3D
## Item no chão (munição ou granada). Pega encostando.

const AMMO_SOUND_DB := -6.0
const GRENADE_SOUND_DB := -9.0

var kind := "ammo"
var main: Node
var player: Player
var _t := 0.0
var _vis: Node3D

func _ready() -> void:
	_vis = Node3D.new()
	add_child(_vis)
	if kind == "grenade":
		var g: Node3D = load("res://assets/models/grenade.glb").instantiate()
		var box := SoldierRig._local_aabb(g)
		var s: float = 0.35 / max(box.size.x, box.size.y)
		g.scale = Vector3.ONE * s
		g.position = -box.get_center() * s
		_vis.add_child(g)
	else:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.3, 0.3)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.28, 0.33, 0.18)
		mi.material_override = m
		_vis.add_child(mi)
		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.52, 0.06, 0.32)
		stripe.mesh = sm
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = Color(0.9, 0.7, 0.15)
		stripe.material_override = m2
		stripe.position.y = 0.05
		_vis.add_child(stripe)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.3) if kind == "ammo" else Color(0.4, 1.0, 0.4)
	l.light_energy = 1.0
	l.omni_range = 2.2
	l.position.y = 0.6
	add_child(l)

func _process(delta: float) -> void:
	_t += delta
	_vis.position.y = 0.45 + sin(_t * 3.0) * 0.08
	_vis.rotation.y += delta * 2.0
	if _t > 25.0:
		queue_free()
		return
	if player and not player.dead and player.global_position.distance_to(global_position) < 1.3:
		if kind == "ammo":
			main.notify(Weapons.drop_text(player.primary, player.add_primary_ammo()))
			main.sfx.play("ammo_pickup", AMMO_SOUND_DB)
		else:
			player.grenades = min(player.grenades + 1, 6)
			main.notify("+1 GRANADA")
			main.sfx.play("pickup", GRENADE_SOUND_DB)
		queue_free()
