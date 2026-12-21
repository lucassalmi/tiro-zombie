class_name HeadChunk
extends RigidBody3D
## Cabeça arrancada pelo calibre 12: a malha é recortada do próprio modelo do infectado
## (ver ZombieLook.head_mesh), quica pelo chão pingando sangue e some depois de um tempo.

const LIFETIME := 9.0
const FADE := 1.2 ## no fim afunda no chão e some
const RADIUS := 0.11

var _t := 0.0

## Cria a cabeça solta na cena. "at" é a transformação do osso da cabeça (com a escala do modelo).
static func spawn(parent: Node, mesh: Mesh, at: Transform3D, push: Vector3) -> HeadChunk:
	var chunk := HeadChunk.new()
	chunk.name = "Cabeca"
	parent.add_child(chunk)
	chunk.global_transform = Transform3D(at.basis.orthonormalized(), at.origin)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.scale = at.basis.get_scale()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.layers = ZombieLook.RENDER_LAYER
	chunk.add_child(view)
	chunk.linear_velocity = push
	chunk.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	return chunk

func _ready() -> void:
	collision_layer = 8 # mesma camada da granada: não atrapalha tiro nem navegação
	collision_mask = 1
	mass = 4.0
	continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.22
	pm.friction = 0.95
	physics_material_override = pm
	angular_damp = 1.4
	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = RADIUS
	shape.shape = sph
	add_child(shape)
	add_child(_drip())

## Pingos de sangue enquanto a cabeça voa e rola.
func _drip() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.018
	drop.height = 0.1
	drop.radial_segments = 6
	drop.rings = 3
	p.mesh = drop
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.005, 0.02)
	m.roughness = 0.12
	m.metallic = 0.25
	p.material_override = m
	p.amount = 16
	p.lifetime = 0.7
	p.local_coords = false
	p.direction = Vector3.DOWN
	p.spread = 60.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -14, 0)
	p.particle_flag_align_y = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

func _physics_process(delta: float) -> void:
	_t += delta
	if _t > LIFETIME - 1.4:
		for child in get_children():
			if child is CPUParticles3D:
				(child as CPUParticles3D).emitting = false
	if _t > LIFETIME:
		freeze = true
		position.y -= delta * 0.5
		if _t > LIFETIME + FADE:
			queue_free()
