class_name MolotovFlame
extends Node3D
## A chama pequena no pano da garrafa: duas gotas que somam luz e tremem. Para junto com o jogo.

const SHELLS := [ # [raio, altura, cor]
	[0.022, 0.075, Color(0.95, 0.33, 0.04, 0.85)],
	[0.012, 0.045, Color(1.0, 0.82, 0.35, 0.95)],
]
const PROFILE := [Vector2(0.0, -0.12), Vector2(0.75, 0.0), Vector2(1.0, 0.18), Vector2(0.7, 0.45), Vector2(0.32, 0.72), Vector2(0.0, 1.0)]

static var _parts: Array = [] # [malha, material] de cada gota

var _t := 0.0

func _ready() -> void:
	if _parts.is_empty():
		for s in SHELLS:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.albedo_color = s[2]
			_parts.append([_drop(s[0], s[1]), mat])
	for part in _parts:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = part[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _process(delta: float) -> void:
	_t += delta
	# a chama sobe sempre para cima, mesmo com a garrafa girando
	global_basis = Basis.IDENTITY.scaled(Vector3(1.0 + 0.12 * sin(_t * 31.0), 1.0 + 0.22 * sin(_t * 23.0) + 0.1 * sin(_t * 47.0), 1.0))
	for i in get_child_count():
		(get_child(i) as Node3D).position.x = 0.004 * sin(_t * 19.0 + i * 2.0)

static func _drop(radius: float, height: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 10
	for i in PROFILE.size() - 1:
		for s in seg:
			var a := TAU * s / seg
			var b := TAU * (s + 1) / seg
			var lo: Vector2 = PROFILE[i] * Vector2(radius, height)
			var hi: Vector2 = PROFILE[i + 1] * Vector2(radius, height)
			var p0 := MolotovModel._around(lo, a)
			var p1 := MolotovModel._around(lo, b)
			var p2 := MolotovModel._around(hi, b)
			var p3 := MolotovModel._around(hi, a)
			for v in [p0, p1, p2, p0, p2, p3]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()
