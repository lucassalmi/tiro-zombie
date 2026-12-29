class_name MineModel
## A mina, feita por código: um disco de metal verde-oliva com a placa de pisar e uma luzinha vermelha que só brilha.
## Origem no centro da base, em pé no eixo Y.

const DIAMETER := 0.22
const HEIGHT := 0.052
const SEGMENTS := 24
## Perfil do corpo: (raio, altura).
const BODY := [Vector2(0.0, 0.0), Vector2(0.102, 0.0), Vector2(0.11, 0.008), Vector2(0.11, 0.024), Vector2(0.103, 0.032),
	Vector2(0.08, 0.038), Vector2(0.066, 0.040), Vector2(0.0, 0.040)]
const PLATE := [Vector2(0.056, 0.039), Vector2(0.056, 0.047), Vector2(0.050, 0.051), Vector2(0.0, 0.052)]
const LIGHT_AT := Vector3(0.078, 0.044, 0.0)
const LIGHT_RADIUS := 0.018
const HALO := 0.3 # o brilho em volta, para achar no mato
const HALO_COLOR := Color(0.85, 0.06, 0.02)

static var _meshes := {}
static var _materials := {}

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Mine"
	_add(root, "body", _lathe(BODY, "body"), _metal("body", Color(0.23, 0.27, 0.13), 0.55))
	_add(root, "plate", _lathe(PLATE, "plate"), _metal("plate", Color(0.12, 0.13, 0.09), 0.45))
	for i in 8: # os parafusos da borda
		var bolt := _add(root, "bolt", _cylinder(0.006, 0.006), _metal("bolt", Color(0.30, 0.31, 0.27), 0.35))
		bolt.position = Vector3(0.094, 0.034, 0.0).rotated(Vector3.UP, TAU * (i + 0.5) / 8.0)
	var socket := _add(root, "socket", _cylinder(0.019, 0.012), _metal("plate", Color.BLACK, 0.45))
	socket.position = LIGHT_AT - Vector3(0, 0.006, 0)
	var bulb := SphereMesh.new()
	bulb.radius = LIGHT_RADIUS
	bulb.height = LIGHT_RADIUS * 2.0
	bulb.radial_segments = 10
	bulb.rings = 5
	var red := StandardMaterial3D.new() # um por mina: cada uma pisca no seu tempo
	red.albedo_color = Color(0.35, 0.02, 0.01)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.08, 0.02)
	red.emission_energy_multiplier = 3.0
	var light := _add(root, "Light", bulb, red)
	light.position = LIGHT_AT
	var quad := QuadMesh.new()
	quad.size = Vector2(HALO, HALO)
	quad.orientation = PlaneMesh.FACE_Y # deitado em cima do disco: visto de cima e sem o chão cortar
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.albedo_texture = Fx.shared_soft_texture()
	halo.albedo_color = HALO_COLOR
	_add(light, "Halo", quad, halo).position.y = 0.016
	return root

## Acende ou apaga a luzinha (0 apagada, 1 acesa).
static func glow(mine: Node3D, amount: float) -> void:
	var light := mine.get_node("Light") as MeshInstance3D
	(light.material_override as StandardMaterial3D).emission_energy_multiplier = 5.0 * amount
	var halo := (light.get_node("Halo") as MeshInstance3D).material_override as StandardMaterial3D
	halo.albedo_color = HALO_COLOR * amount

static func _add(root: Node, part: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

static func _metal(key: String, color: Color, roughness: float) -> StandardMaterial3D:
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = 0.5
		m.roughness = roughness
		_materials[key] = m
	return _materials[key]

static func _cylinder(radius: float, height: float) -> Mesh:
	var key := "c%s_%s" % [radius, height]
	if not _meshes.has(key):
		var c := CylinderMesh.new()
		c.top_radius = radius
		c.bottom_radius = radius
		c.height = height
		c.radial_segments = 10
		c.rings = 0
		_meshes[key] = c
	return _meshes[key]

## Gira o perfil em volta do eixo Y, com as quinas vivas.
static func _lathe(profile: Array, key: String) -> Mesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in profile.size() - 1:
			st.set_smooth_group(i) # cada faixa lisa em volta, com quina entre uma e outra
			for s in SEGMENTS:
				var a := TAU * s / SEGMENTS
				var b := TAU * (s + 1) / SEGMENTS
				var p0 := MolotovModel._around(profile[i], a)
				var p1 := MolotovModel._around(profile[i], b)
				var p2 := MolotovModel._around(profile[i + 1], b)
				var p3 := MolotovModel._around(profile[i + 1], a)
				for v in [p0, p1, p2, p0, p2, p3]:
					st.add_vertex(v)
		st.index()
		st.generate_normals()
		_meshes[key] = st.commit()
	return _meshes[key]
