class_name Arena
extends Node3D
## Monta a arena: chão, muros e luz. O layout vem de ArenaLayout.

const WALL_COLOR := Color(0.22, 0.24, 0.28)
const WALL_ROUGHNESS := 0.9
const STRIPE_COLOR := Color(0.85, 0.6, 0.12)
const STRIPE_HEIGHT := 0.12
const WALL_COLLISION_LAYER := 1
const WALL_COLLISION_EXTRA_HEIGHT := 2.0 # a colisão é mais alta que o muro (segura granada e soldado)

var ground: ArenaGround
var lighting: ArenaLighting

func build() -> void:
	ground = ArenaGround.new()
	ground.name = "Ground"
	add_child(ground)
	ground.build()
	_build_walls()
	lighting = ArenaLighting.new()
	lighting.name = "Lighting"
	add_child(lighting)
	lighting.build()

func _build_walls() -> void:
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = WALL_COLOR
	wall_mat.roughness = WALL_ROUGHNESS
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = STRIPE_COLOR
	var h := ArenaLayout.WALL_HEIGHT
	var t := ArenaLayout.WALL_THICKNESS
	var half := ArenaLayout.HALF_SIZE
	var L := half * 2 + t * 2
	var walls := [
		[Vector3(0, h / 2, -half - t / 2), Vector3(L, h, t)],
		[Vector3(0, h / 2, half + t / 2), Vector3(L, h, t)],
		[Vector3(-half - t / 2, h / 2, 0), Vector3(t, h, L)],
		[Vector3(half + t / 2, h / 2, 0), Vector3(t, h, L)],
	]
	for w in walls:
		var body := StaticBody3D.new()
		body.collision_layer = WALL_COLLISION_LAYER
		body.position = w[0]
		add_child(body)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = w[1] + Vector3(0, WALL_COLLISION_EXTRA_HEIGHT, 0)
		cs.shape = bs
		cs.position.y = 1.0
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = w[1]
		mi.mesh = wm
		mi.material_override = wall_mat
		body.add_child(mi)
		var st := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(w[1].x + 0.02, STRIPE_HEIGHT, w[1].z + 0.02)
		st.mesh = sm
		st.material_override = stripe_mat
		st.position.y = h / 2 - STRIPE_HEIGHT / 2
		body.add_child(st)
