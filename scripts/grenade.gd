class_name Grenade
extends RigidBody3D
## Granada: quica no chão e explode depois do pavio.

const FUSE := 1.7
var main: Node
var _t := 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	mass = 0.4
	continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.9
	physics_material_override = pm
	angular_damp = 2.0
	linear_damp = 0.3
	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.09
	shape.shape = sph
	add_child(shape)
	var g: Node3D = load("res://assets/models/grenade.glb").instantiate()
	var box := SoldierRig._local_aabb(g)
	var s: float = 0.16 / max(box.size.x, box.size.y)
	g.scale = Vector3.ONE * s
	g.position = -box.get_center() * s
	add_child(g)
	# luz piscando para dar pra ver no escuro
	var l := OmniLight3D.new()
	l.name = "Blink"
	l.light_color = Color(1.0, 0.25, 0.15)
	l.light_energy = 1.2
	l.omni_range = 1.6
	add_child(l)
	angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))

func _physics_process(delta: float) -> void:
	_t += delta
	var l: OmniLight3D = get_node("Blink")
	l.visible = fmod(_t, 0.25 if _t < FUSE - 0.6 else 0.1) < 0.06
	if _t >= FUSE:
		main.explode(global_position)
		queue_free()
