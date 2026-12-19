class_name ShellCasings
extends Node3D
## Os estojos vazios que saem das armas: um MultiMesh por calibre (quatro desenhos ao todo, sem sombra).
## Cada tiro ocupa uma vaga e escreve só o ponto, a hora e a velocidade; o voo, a quicada, o tempo no chão
## e o sumiço são do shader, pela idade. Nada é criado durante o tiro.

signal ejected(caliber: String, at: Vector3, velocity: Vector3) # usado pelos testes

const SHADER := preload("res://scripts/fx/shell_casings.gdshader")
const CASING_SCALE := 1.0 # 1 = tamanho real
const SLOTS := {"9mm": 16, "556": 36, "762": 32, "12": 12} # 96 ao todo; acima disso o mais velho é reaproveitado
const LIE_TIME := 4.0 # s deitado no chão
const SINK_TIME := 0.6 # s afundando
const MAX_LIFE := 9.0 # voo mais longo (da porta do helicóptero) + deitado + sumiço
const WARM_TIME := 0.5
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const FREE := -10000.0 # nascimento de uma vaga livre
const BOUNDS := AABB(Vector3(-100, -20, -100), Vector3(200, 60, 200))
const SIDES := 8 # lados do torno
const RIGHT_SPEED := Vector2(1.2, 2.2) # m/s, sorteada entre os dois
const UP_SPEED := Vector2(1.0, 1.9)
const BACK_SPEED := Vector2(0.2, 0.7)

## O desenho de cada calibre, do culote à boca, em milímetros: [posição no comprimento, raio, latão?, sombra].
## A boca é aberta (a parede de dentro fica escura).
const SHAPES := {
	"9mm": [[0.0, 0.0, 1, 1.0], [0.0, 4.95, 1, 1.0], [19.0, 4.95, 1, 1.0], [19.0, 4.3, 1, 0.45], [14.0, 4.3, 1, 0.2], [14.0, 0.0, 1, 0.2]],
	"556": [[0.0, 0.0, 1, 1.0], [0.0, 4.8, 1, 1.0], [34.0, 4.6, 1, 1.0], [38.0, 3.2, 1, 1.0], [45.0, 3.2, 1, 1.0], [45.0, 2.7, 1, 0.45], [40.0, 2.7, 1, 0.2], [40.0, 0.0, 1, 0.2]],
	"762": [[0.0, 0.0, 1, 1.0], [0.0, 5.65, 1, 1.0], [29.0, 5.0, 1, 1.0], [33.0, 4.3, 1, 1.0], [39.0, 4.3, 1, 1.0], [39.0, 3.7, 1, 0.45], [34.0, 3.7, 1, 0.2], [34.0, 0.0, 1, 0.2]],
	"12": [[0.0, 0.0, 1, 1.0], [0.0, 10.0, 1, 1.0], [1.8, 10.0, 1, 1.0], [1.8, 9.6, 1, 1.0], [16.0, 9.6, 1, 1.0], [16.0, 9.6, 0, 1.0], [70.0, 9.6, 0, 1.0], [70.0, 8.8, 0, 0.45], [58.0, 8.8, 0, 0.2], [58.0, 0.0, 0, 0.2]],
}

## Um calibre: o desenho e as suas vagas.
class Kind:
	var mm: MultiMesh
	var node: MultiMeshInstance3D
	var mat: ShaderMaterial
	var births := PackedFloat32Array()
	var next := 0
	var until := 0.0 # até quando o desenho fica à vista

var _kinds := {}
var _clock := 0.0
var _warming := 0.0

func _ready() -> void:
	for caliber: String in SLOTS:
		_kinds[caliber] = _make_kind(caliber)
	# ensaio escondido debaixo do chão, para o primeiro tiro da partida não engasgar
	for caliber: String in SLOTS:
		_write(caliber, WARM_AT, Vector3.ZERO, WARM_TIME)
	_warming = WARM_TIME

## Solta o estojo da arma `weapon_id`. `gun` é a arma no mundo, no jeito do `gun_pivot`: -Z é o cano, +X a direita.
func eject(weapon_id: String, gun: Transform3D) -> void:
	var w: Dictionary = Weapons.TABLE[weapon_id]
	var at := gun * (w["eject"] as Vector3)
	var velocity := gun.basis.x * randf_range(RIGHT_SPEED.x, RIGHT_SPEED.y) \
		+ Vector3.UP * randf_range(UP_SPEED.x, UP_SPEED.y) \
		+ gun.basis.z * randf_range(BACK_SPEED.x, BACK_SPEED.y)
	_write(w["casing"], at, velocity, MAX_LIFE)
	ejected.emit(w["casing"], at, velocity)

func is_warming_up() -> bool:
	return _warming > 0.0

## Os calibres que estão sendo desenhados agora.
func shown() -> Array[String]:
	var out: Array[String] = []
	for caliber: String in _kinds:
		if (_kinds[caliber] as Kind).node.visible:
			out.append(caliber)
	return out

func active_count(caliber: String) -> int:
	var n := 0
	for birth in (_kinds[caliber] as Kind).births:
		if birth != FREE and _clock - birth <= MAX_LIFE:
			n += 1
	return n

func _write(caliber: String, at: Vector3, velocity: Vector3, life: float) -> void:
	var k: Kind = _kinds[caliber]
	var i := k.next
	k.next = (i + 1) % k.births.size()
	k.births[i] = _clock
	k.mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	k.mm.set_instance_custom_data(i, Color(_clock, velocity.x, velocity.y, velocity.z))
	k.mat.set_shader_parameter("u_now", _clock)
	k.until = maxf(k.until, _clock + life)
	k.node.visible = true

func _clear(k: Kind) -> void:
	k.node.visible = false
	k.next = 0
	for i in k.births.size():
		k.births[i] = FREE
		k.mm.set_instance_custom_data(i, Color(FREE, 0.0, 0.0, 0.0))

func _process(delta: float) -> void:
	if get_tree().paused or shown().is_empty():
		return
	_clock += delta
	_warming = maxf(0.0, _warming - delta)
	for caliber: String in _kinds:
		var k: Kind = _kinds[caliber]
		if not k.node.visible:
			continue
		if _clock > k.until:
			_clear(k)
		else:
			k.mat.set_shader_parameter("u_now", _clock)

func _make_kind(caliber: String) -> Kind:
	var k := Kind.new()
	k.mat = ShaderMaterial.new()
	k.mat.shader = SHADER
	var mesh := build_mesh(caliber)
	k.mat.set_shader_parameter("u_radius", mesh.get_aabb().size.y * 0.5)
	k.mat.set_shader_parameter("u_lie", LIE_TIME)
	k.mat.set_shader_parameter("u_sink", SINK_TIME)
	var holes := PackedVector4Array()
	for t in ArenaLayout.TUNNELS:
		var r := ArenaLayout.tunnel_hole_rect(t)
		holes.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	k.mat.set_shader_parameter("holes", holes)
	k.mat.set_shader_parameter("hole_count", holes.size())
	k.mm = MultiMesh.new()
	k.mm.transform_format = MultiMesh.TRANSFORM_3D
	k.mm.use_custom_data = true
	k.mm.mesh = mesh
	k.mm.instance_count = SLOTS[caliber]
	k.node = MultiMeshInstance3D.new()
	k.node.name = "Casings" + caliber
	k.node.multimesh = k.mm
	k.node.material_override = k.mat
	k.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	k.node.custom_aabb = BOUNDS
	add_child(k.node)
	k.births.resize(SLOTS[caliber])
	_clear(k)
	return k

## O estojo torneado, deitado no eixo X e centrado no meio. Na cor de cada vértice: r = latão, g = sombra.
static func build_mesh(caliber: String, size := CASING_SCALE) -> ArrayMesh:
	var shape: Array = SHAPES[caliber]
	var unit := 0.001 * size
	var half: float = shape.map(func(p: Array) -> float: return p[0]).max() * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in shape.size() - 1:
		var a: Array = shape[i]
		var b: Array = shape[i + 1]
		var edge := Vector2(b[0] - a[0], b[1] - a[1])
		if edge == Vector2.ZERO:
			continue # só troca de material
		var slope := Vector2(-edge.y, edge.x).normalized() # (ao longo, para fora)
		var color := Color(float(b[2]), float(b[3]), 0.0)
		for s in SIDES:
			var t0 := TAU * s / SIDES
			var t1 := TAU * (s + 1) / SIDES
			var quad := [[a, t0], [b, t0], [b, t1], [a, t1]]
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for corner in quad:
				var p: Array = corner[0]
				var angle: float = corner[1]
				points.append(Vector3(p[0] - half, p[1] * cos(angle), p[1] * sin(angle)) * unit)
				normals.append(Vector3(slope.x, slope.y * cos(angle), slope.y * sin(angle)))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				_add_triangle(st, points, normals, tri, color)
	return st.commit()

## A frente no Godot é no sentido horário: inverte o triângulo que sair ao contrário da normal.
static func _add_triangle(st: SurfaceTool, points: Array[Vector3], normals: Array[Vector3], tri: Array, color: Color) -> void:
	var cross := (points[tri[1]] - points[tri[0]]).cross(points[tri[2]] - points[tri[0]])
	if cross.length_squared() < 1e-18:
		return # ponta fechada no eixo: triângulo sem área
	var order: Array = tri
	if cross.dot(normals[tri[0]] + normals[tri[1]] + normals[tri[2]]) > 0.0:
		order = [tri[0], tri[2], tri[1]]
	for i: int in order:
		st.set_color(color)
		st.set_normal(normals[i])
		st.add_vertex(points[i])
