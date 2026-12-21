class_name HighwayEnds
extends Node3D
## Fecha as quatro saídas truncadas do GLB. O asfalto além do bloqueio
## é só horizonte, sem colisão e fora do mapa de navegação.

const NORTH := -114.0
const SOUTH := 125.0
const WEST := -174.0
const EAST := 171.0

var _concrete := ShaderMaterial.new()
var _white := StandardMaterial3D.new()
var _metal := StandardMaterial3D.new()
var _beacon := StandardMaterial3D.new()

static func in_bounds(p: Vector3) -> bool:
	return p.x >= WEST and p.x <= EAST and p.z >= NORTH and p.z <= SOUTH

func build(faces: PackedVector3Array, asphalt: Material) -> void:
	_concrete.shader = preload("res://scripts/rodovia/roadblock.gdshader")
	_white.albedo_color = Color("#eeeadd")
	_metal.albedo_color = Color("#242834")
	_beacon.albedo_color = Color("#ff2408")
	_beacon.emission_enabled = true
	_beacon.emission = Color("#ff2a09")
	_beacon.emission_energy_multiplier = 4.0
	var ground := StandardMaterial3D.new()
	# O plano de fundo some no horizonte, sem devolver a luz dos postes.
	ground.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.disable_fog = true
	ground.albedo_color = Color("#060811")
	_box(self, Vector3(0, -10, 0), Vector3(800, 0.2, 800), ground)
	for end in [[Vector3(0, 0, NORTH), 0.0, 30], [Vector3(0, 0, SOUTH), PI, 30],
			[Vector3(WEST, -8, 0), PI / 2, 96], [Vector3(EAST, -8, 0), -PI / 2, 96]]:
		var exit := Node3D.new()
		add_child(exit)
		exit.position = end[0]
		exit.rotation.y = end[1]
		var w: float = end[2]
		var road_width := 18.7 if w < 40 else 92.9
		_box(exit, Vector3(0,-0.2,-110), Vector3(road_width,0.25,220), asphalt)
		_box(exit, Vector3(0,-0.68,-110), Vector3(road_width + 100,0.4,220), ground)
		_solid(exit, Vector3(0,0.4,0), Vector3(w,1.6,0.52), _concrete, faces)
		_solid(exit, Vector3(0,0.12,0), Vector3(w,0.32,0.83), _metal, faces)
		for x in range(-int(w/2) + 3, int(w/2), 6):
			_box(exit, Vector3(x,1.24,0), Vector3(0.21,0.1,0.21), _metal)
			_box(exit, Vector3(x,1.37,0), Vector3(0.14,0.18,0.14), _beacon)
			var light := OmniLight3D.new()
			light.light_color = Color("#ff3b12")
			light.omni_range = 4.5
			light.light_energy = 2.1
			light.position = Vector3(x,1.42,0.25)
			exit.add_child(light)
		for x in ([-6,6] if w < 40 else [-36,-12,12,36]):
			_sign(exit, x, faces)

func _sign(parent: Node3D, x: float, faces: PackedVector3Array) -> void:
	for dx in [-0.7, 0.7]:
		_solid(parent, Vector3(x + dx,1.48,0), Vector3(0.08,0.62,0.08), _metal, faces)
	_solid(parent, Vector3(x,2.14,0), Vector3(2.55,1.02,0.09), _metal, faces)
	_box(parent, Vector3(x,2.14,0.05), Vector3(2.46,0.94,0.016), _white)
	var label := Label3D.new()
	label.font = HudStyle.stencil()
	label.text = "ROAD CLOSED"
	label.font_size = 64
	label.pixel_size = 0.0049
	label.outline_size = 0
	label.modulate = Color("#121315")
	label.position = Vector3(x, 2.13, 0.065)
	parent.add_child(label)

func _solid(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, faces: PackedVector3Array) -> void:
	var box := _box(parent, pos, size, mat)
	faces.append_array(box.global_transform * box.mesh.get_faces())

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	part.mesh = box
	part.position = pos
	parent.add_child(part)
	return part
