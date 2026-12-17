class_name Fireflies
extends MultiMeshInstance3D
## Os vaga-lumes: pequenos insetos que voam em volta das luzes do meio, dando voltas,
## com as asas batendo (no desenho, firefly.gdshader) e a barriga acendendo e apagando.

const PER_LIGHT := 8
const SIZE := 0.28 # lado do quadrado em que cada inseto é desenhado (m)
const HEIGHT_MIN := 1.1 # altura em volta da qual cada um voa
const HEIGHT_MAX := 1.9
const SPREAD := 3.2 # a que distância da luz fica o meio do voo de cada um
# voo = uma volta grande e lenta + uma pequena e rápida + um tremido de inseto
const WIDE_RADIUS := Vector2(1.2, 2.0) # (mínimo, máximo), em metros
const WIDE_SPEED := Vector2(0.25, 0.55) # voltas em radianos por segundo
const TIGHT_RADIUS := Vector2(0.3, 0.8)
const TIGHT_SPEED := Vector2(0.9, 1.7)
const BOB := 0.45 # sobe e desce
const JITTER := 0.04
const JITTER_SPEED := 11.0
# pisca: uma vez por período, aceso durante a fração LIT
const BLINK_PERIOD := Vector2(2.0, 4.5)
const LIT := 0.45
const GLOW_MIN := 0.12
const HEADING_STEP := 0.05 # quanto à frente se olha para saber para onde o inseto vai
const SEED := 41 # o mesmo balé em toda partida

var time := 0.0
var shown := PackedVector3Array() # onde cada um está agora
var _bugs: Array[Dictionary] = []

func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for c in ArenaLayout.CENTER_LIGHTS:
		for i in PER_LIGHT:
			_bugs.append(_new_bug(c, rng))
	var quad := QuadMesh.new()
	quad.size = Vector2(SIZE, SIZE)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/arena/firefly.gdshader")
	quad.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = _bugs.size()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# os insetos andam: a caixa de visão é fixa e cobre a arena toda
	var half := ArenaLayout.HALF_SIZE
	custom_aabb = AABB(Vector3(-half, 0, -half), Vector3(half * 2, 4, half * 2))
	shown.resize(_bugs.size())
	_show()

func _new_bug(light: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var pick := func(r: Vector2) -> float: return rng.randf_range(r.x, r.y)
	return {
		"home": light + Vector3(rng.randf_range(-SPREAD, SPREAD), rng.randf_range(HEIGHT_MIN, HEIGHT_MAX), rng.randf_range(-SPREAD, SPREAD)),
		"wide": pick.call(WIDE_RADIUS) * 0.7, "wide_speed": pick.call(WIDE_SPEED) * (1.0 if rng.randf() < 0.5 else -1.0),
		"tight": pick.call(TIGHT_RADIUS) * 0.7, "tight_speed": pick.call(TIGHT_SPEED),
		"phase": rng.randf() * TAU, "phase2": rng.randf() * TAU,
		"period": pick.call(BLINK_PERIOD), "blink": rng.randf(),
	}

## Onde o inseto i está no segundo t.
func position_at(i: int, t: float) -> Vector3:
	var b := _bugs[i]
	var a: float = t * b["wide_speed"] + b["phase"]
	var c: float = t * b["tight_speed"] + b["phase2"]
	var x: float = sin(a) * b["wide"] + sin(c) * b["tight"]
	var z: float = cos(a * 0.8) * b["wide"] + cos(c * 1.3) * b["tight"]
	var y: float = sin(c * 0.7) * BOB
	var shake := Vector3(sin(t * JITTER_SPEED + b["phase"]), sin(t * JITTER_SPEED * 1.3 + b["phase2"]), cos(t * JITTER_SPEED * 0.9)) * JITTER
	return b["home"] + Vector3(x, y, z) + shake

## O quanto a barriga está acesa (GLOW_MIN a 1) no segundo t.
func glow_at(i: int, t: float) -> float:
	var b := _bugs[i]
	var x := fposmod(t / b["period"] + b["blink"], 1.0)
	var pulse := sin(PI * x / LIT) if x < LIT else 0.0
	return lerpf(GLOW_MIN, 1.0, pulse)

func _process(delta: float) -> void:
	if not visible: # de dia não há insetos: nada para calcular
		return
	time += delta
	_show()

func _show() -> void:
	for i in _bugs.size():
		var p := position_at(i, time)
		var ahead := position_at(i, time + HEADING_STEP) - p
		var heading := atan2(-ahead.x, -ahead.z) # na tela, para cima é -z
		multimesh.set_instance_transform(i, Transform3D(Basis(), p))
		multimesh.set_instance_custom_data(i, Color(heading, glow_at(i, time), float(_bugs[i]["phase"]), 0.0))
		shown[i] = p
