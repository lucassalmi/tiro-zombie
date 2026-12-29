class_name MolotovModel
## A garrafa do coquetel, feita por código: vidro escuro torneado, o líquido dentro e o pano aceso no gargalo.
## Em pé no eixo Y, com a origem no meio do corpo (onde a mão segura e onde fica o corpo de física).

const SEGMENTS := 16
const BODY_RADIUS := 0.038
## Perfil do vidro: (raio, altura).
const GLASS := [Vector2(0.0, -0.115), Vector2(0.032, -0.115), Vector2(0.038, -0.104), Vector2(0.038, 0.035),
	Vector2(0.034, 0.055), Vector2(0.022, 0.078), Vector2(0.014, 0.096), Vector2(0.0135, 0.138), Vector2(0.0165, 0.141),
	Vector2(0.0165, 0.152), Vector2(0.0, 0.152)]
const LIQUID := [Vector2(0.0, -0.108), Vector2(0.033, -0.108), Vector2(0.0335, 0.012), Vector2(0.0, 0.012)]
## O pano enrolado no gargalo.
const WRAP := [Vector2(0.015, 0.122), Vector2(0.0205, 0.128), Vector2(0.019, 0.15), Vector2(0.012, 0.163), Vector2(0.0, 0.165)]
const WICK_TIP := Vector3(0.0, 0.17, 0.0) # onde o fogo nasce

static var _meshes := {} # nome -> Mesh
static var _materials := {}

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Molotov"
	_add(root, "liquid", _lathe(LIQUID, "liquid"), _material("liquid", Color(0.55, 0.30, 0.05), 0.25))
	var glass := _material("glass", Color(0.07, 0.20, 0.09, 0.62), 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.2
	_add(root, "glass", _lathe(GLASS, "glass"), glass)
	var cloth := _material("cloth", Color(0.62, 0.55, 0.40), 0.95)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add(root, "wrap", _lathe(WRAP, "wrap"), cloth)
	_add(root, "tail", _tail(), cloth)
	var flame := MolotovFlame.new()
	flame.name = "Flame"
	flame.position = WICK_TIP
	root.add_child(flame)
	return root

static func _add(root: Node3D, part: String, mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

static func _material(key: String, color: Color, roughness: float) -> StandardMaterial3D:
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		_materials[key] = m
	return _materials[key]

## Gira o perfil em volta do eixo Y.
static func _lathe(profile: Array, key: String) -> Mesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in profile.size() - 1:
			for s in SEGMENTS:
				var a := TAU * s / SEGMENTS
				var b := TAU * (s + 1) / SEGMENTS
				var p0 := _around(profile[i], a)
				var p1 := _around(profile[i], b)
				var p2 := _around(profile[i + 1], b)
				var p3 := _around(profile[i + 1], a)
				for v in [p0, p1, p2, p0, p2, p3]:
					st.set_smooth_group(0)
					st.add_vertex(v)
		st.index()
		st.generate_normals()
		_meshes[key] = st.commit()
	return _meshes[key]

static func _around(p: Vector2, angle: float) -> Vector3:
	return Vector3(cos(angle) * p.x, p.y, sin(angle) * p.x)

## A ponta do pano que cai do gargalo, dobrada para fora do vidro.
static func _tail() -> Mesh:
	if not _meshes.has("tail"):
		var path := [Vector3(0.017, 0.146, 0.0), Vector3(0.024, 0.134, 0.003), Vector3(0.022, 0.112, 0.005),
			Vector3(0.024, 0.090, 0.004), Vector3(0.033, 0.070, 0.008)]
		var half := [0.012, 0.015, 0.015, 0.013, 0.008]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in path.size() - 1:
			var a: Vector3 = path[i] + Vector3(0, 0, -half[i])
			var b: Vector3 = path[i] + Vector3(0, 0, half[i])
			var c: Vector3 = path[i + 1] + Vector3(0, 0, half[i + 1])
			var d: Vector3 = path[i + 1] + Vector3(0, 0, -half[i + 1])
			for v in [a, b, c, a, c, d]:
				st.add_vertex(v)
		st.generate_normals()
		_meshes["tail"] = st.commit()
	return _meshes["tail"]
