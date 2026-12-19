class_name MuzzleShapes
extends RefCounted
## O desenho do clarão de cada tipo de arma, saindo da boca do cano para -Z: estrela pequena (pistola),
## cone comprido com 4 pontas em cruz (fuzil) e leque largo e curto (escopeta). O formato de cada chapa
## é do muzzle_flash.gdshader; a cor do vértice diz qual é: r = 1 estrela, 0 labareda.

const SHADER := preload("res://scripts/fx/muzzle_flash.gdshader")
const KINDS: Array[String] = ["pistol", "rifle", "shotgun"]
const PISTOL_STAR := 0.3 # lado da estrela, em metros
const RIFLE_CONE := Vector2(0.17, 0.62) # largura e comprimento
const RIFLE_STAR := 0.28
const SHOTGUN_FAN := Vector2(0.62, 0.34)
const SPIKES := {"pistol": 5.0, "rifle": 4.0, "shotgun": 4.0}
const FAN := {"pistol": 0.0, "rifle": 0.0, "shotgun": 1.0}

static func material(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("u_spikes", SPIKES[kind])
	m.set_shader_parameter("u_fan", FAN[kind])
	return m

static func build(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"pistol":
			var h := PISTOL_STAR * 0.5
			var mid := Vector3(0, 0, -h * 0.7)
			_quad(st, mid, Vector3.RIGHT * h, Vector3.FORWARD * h, true) # deitada: é a que a câmera de cima vê
			_quad(st, mid, Vector3.RIGHT * h, Vector3.UP * h, true)
		"rifle":
			_flame(st, RIFLE_CONE)
			var h := RIFLE_STAR * 0.5
			_quad(st, Vector3(0, 0, -0.05), Vector3.RIGHT * h, Vector3.UP * h, true)
		"shotgun":
			_flame(st, SHOTGUN_FAN)
		_:
			assert(false, "clarão desconhecido: " + kind)
	return st.commit()

## Duas chapas em cruz ao longo do cano.
static func _flame(st: SurfaceTool, size: Vector2) -> void:
	var along := Vector3.FORWARD * size.y * 0.5
	_quad(st, along, along, Vector3.RIGHT * size.x * 0.5, false)
	_quad(st, along, along, Vector3.UP * size.x * 0.5, false)

## Chapa de centro `mid` e meios lados `u` e `v`; UV.x vai ao longo de u (0 na boca) e UV.y ao longo de v.
static func _quad(st: SurfaceTool, mid: Vector3, u: Vector3, v: Vector3, star: bool) -> void:
	var corners := [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	for c: Array in corners:
		st.set_color(Color(1.0 if star else 0.0, 0.0, 0.0))
		st.set_uv(Vector2(c[0], c[1]) * 0.5 + Vector2(0.5, 0.5))
		st.add_vertex(mid + u * c[0] + v * c[1])
