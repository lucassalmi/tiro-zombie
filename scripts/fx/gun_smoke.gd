class_name GunSmoke
extends MultiMeshInstance3D
## A fumaça do cano: logo depois do último tiro a boca solta um fio contínuo, que vai enfraquecendo. O pedaço
## novo anda com a boca; o que já saiu perde o embalo, sobe, ondula e fica para trás. Cada fio é uma fita de
## pontos guardados (o primeiro é sempre a boca); os pedaços de todos os fios vão num MultiMesh só, com vagas
## fixas, e o gun_smoke.gdshader vira cada pedaço de frente para a câmera. Só há conta enquanto há fumaça.

const SHADER := preload("res://scripts/fx/gun_smoke.gdshader")
const SLOTS := 384 # pedaços de fita, de todos os fios juntos
const STRANDS := 6 # fios ao mesmo tempo (os que soltam e os que ainda estão sumindo)
const POINTS := 56 # por fio: LIFE * RATE e folga
const QUIET_TIME := 0.14 # s sem atirar para o fio sair (mais que o intervalo das automáticas)
const RATE := 40.0 # pontos por segundo
const LIFE := 1.15 # s que cada pedaço dura depois de sair
const STICK := 0.18 # s em que o pedaço novo ainda vai junto com a boca
const DRAG := 3.5 # o quanto o pedaço perde o embalo por segundo
const AIR := Vector3(0.55, 0.55, -0.35) # para onde o ar leva: sobe e a brisa puxa de lado (a câmera olha de cima)
const BLOW := 0.7 # m/s com que sai do cano, para a frente
const CURL := 0.08 # m de ondulação depois de 1 s
const DRAGGED := 0.3 # da velocidade da boca que o pedaço leva quando sai (vai perdendo)
const DILUTE := 0.08 # boca correndo: a mesma fumaça espalhada num rastro comprido fica mais fraca
const HOLD := 0.3 # s depois do último tiro com a força cheia
const RISE := 2.5 # quanto a força sobe por segundo num tiro novo (sem pulo)
const HEAT_SHOTS := 12.0 # tiros para o fio do fuzil chegar ao máximo
const SMOOTH := 3 # passadas que arredondam o caminho (a boca não sai do lugar)
const SHORT := 0.55 # pedaço menor que isto vezes a largura se junta ao vizinho: curto e largo, virava espeto
const PIECE := 0.09 # m: pedaço maior que isto é partido em dois, pela curva
# m num quadro: a arma foi teletransportada, o fio não vai junto. Virar a mira de uma vez leva a boca para o outro
# lado do soldado (perto de 1,5 m num quadro lento): isso ainda é a arma andando
const JUMP := 2.5
const OPACITY := 1.0
const NIGHT_LIGHT := 0.22 # o quanto do cinza sobra de noite: sem luz própria, não pode acender no escuro
## strength = densidade; width = largura da fita; time = s depois do último tiro até a boca parar; blow = sopro.
const KINDS := {
	"pistol": {"strength": Vector2(0.5, 0.6), "width": 0.8, "time": Vector2(1.05, 1.15), "blow": 1.0},
	"rifle": {"strength": Vector2(0.62, 0.9), "width": 1.0, "time": Vector2(1.1, 1.5), "blow": 1.0},
	"shotgun": {"strength": Vector2(1.0, 1.0), "width": 1.45, "time": Vector2(1.4, 1.55), "blow": 1.6},
}
const WARM_TIME := 0.5
const WARM_AT := Vector3(0.0, -8.0, 0.0)
const BOUNDS := AABB(Vector3(-100, -20, -100), Vector3(200, 60, 200))

var strands_born := 0 # usado pelos testes
var last_origin := Vector3.ZERO # onde o último fio começou a sair

var _strands: Array[Strand] = []
var _clock := 0.0
var _warm := WARM_TIME

class Strand:
	var used := false
	var attached := false # a boca ainda é dele (esperando ou soltando)
	var emitting := false
	var has_mouth := false
	var mouth: Variant = null # o nó da boca (pode ser liberado)
	var local := Vector3.ZERO # onde o nó estava na arma: muda quando se troca de arma
	var forward := Vector3.FORWARD # no espaço da boca
	var at := Vector3.ZERO # a boca, no último quadro
	var kind := "rifle"
	var shots := 0
	var since := 0.0 # s desde o último tiro
	var strength := 0.0
	var speed := 0.0 # m/s da boca, amaciada
	var velocity := Vector3.ZERO # da boca, para o pedaço novo
	var physical := false # quem leva a arma anda nos passos da física
	var tick := 0 # o passo da física da última conta da velocidade
	var acc := 0.0
	var loose := 0.0 # s desde que a boca parou
	var head := 0 # o ponto mais novo, no anel
	var count := 0
	var pos := PackedVector3Array()
	var vel := PackedVector3Array()
	var born := PackedFloat32Array()
	var power := PackedFloat32Array()

	func _init() -> void:
		pos.resize(POINTS)
		vel.resize(POINTS)
		born.resize(POINTS)
		power.resize(POINTS)

	func add(p: Vector3, v: Vector3, now: float, amount: float) -> void:
		head = (head + 1) % POINTS
		count = mini(count + 1, POINTS)
		pos[head] = p
		vel[head] = v
		born[head] = now
		power[head] = amount

	func release() -> void:
		attached = false
		emitting = false
		loose = 0.0

func _ready() -> void:
	process_priority = 100 # depois de o soldado e o atirador se mexerem
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = SLOTS
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = BOUNDS
	for i in STRANDS:
		_strands.append(Strand.new())
	_segment(0, WARM_AT, WARM_AT + Vector3(0.2, 0, 0), Vector3.RIGHT, Vector3.RIGHT, Color(0, 0, 0, 0), Color(0.1, 0.1, 0.5, 0.5)) # ensaio debaixo do chão
	multimesh.visible_instance_count = 1

## Um tiro saiu em `t` (-Z = para onde foi), de uma arma de `kind`. Com `muzzle`, o fio sai dela e anda com ela.
## `muzzle` é um nó preso na arma: quem anda é a arma; se o lugar dele nela muda, é porque trocaram de arma.
func shot(t: Transform3D, muzzle: Node3D = null, kind := "rifle") -> void:
	var s := _strand_of(muzzle, t.origin)
	if s == null:
		s = _free_strand()
		s.used = true
		s.attached = true
		s.emitting = false
		s.count = 0
		s.shots = 0
		s.strength = 0.0
		s.speed = 0.0
		s.velocity = Vector3.ZERO
		s.physical = _on_body(muzzle)
		s.tick = Engine.get_physics_frames()
		s.has_mouth = muzzle != null
		s.mouth = muzzle
		if muzzle != null:
			s.local = muzzle.position
		s.at = muzzle.global_position if muzzle != null and muzzle.is_inside_tree() else t.origin
	s.kind = kind
	s.shots += 1
	s.since = 0.0
	s.forward = -t.basis.z.normalized()
	if muzzle != null and muzzle.is_inside_tree():
		s.forward = muzzle.global_basis.inverse() * s.forward
	visible = true

## De noite o cinza escurece junto com o cenário.
func night(dark: bool) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("u_light", NIGHT_LIGHT if dark else 1.0)

## Todas as bocas param de soltar; o que já saiu termina de sumir.
func cut() -> void:
	for s in _strands:
		if s.attached:
			s.release()

## Onde o fio desta boca começa, no quadro desenhado; INF se ela não está soltando.
func root_of(muzzle: Node3D) -> Vector3:
	for s in _strands:
		if s.used and s.emitting and s.has_mouth and is_instance_valid(s.mouth) and s.mouth == muzzle:
			return s.at
	return Vector3.INF

## A densidade que esta boca está soltando agora (0 = nada).
func strength_of(muzzle: Node3D) -> float:
	for s in _strands:
		if s.used and s.emitting and s.has_mouth and is_instance_valid(s.mouth) and s.mouth == muzzle:
			return s.strength
	return 0.0

func _strand_of(muzzle: Node3D, at: Vector3) -> Strand:
	for s in _strands:
		if not (s.used and s.attached):
			continue
		if muzzle == null:
			if not s.has_mouth and s.at.distance_to(at) < 0.3:
				return s
		elif s.has_mouth and is_instance_valid(s.mouth) and s.mouth == muzzle:
			if s.local.is_equal_approx(muzzle.position):
				return s
			s.release() # trocou de arma: o fio antigo fica
	return null

## Um fio parado; sem nenhum, o que está sumindo há mais tempo.
func _free_strand() -> Strand:
	var pick: Strand = null
	for s in _strands:
		if not s.used:
			return s
		if pick == null or (not s.attached and (pick.attached or s.loose > pick.loose)):
			pick = s
	return pick

func _process(delta: float) -> void:
	if get_tree().paused or not visible:
		return
	_update.call_deferred(delta) # no fim do quadro: a arma do atirador só se ajeita depois da animação

func _update(delta: float) -> void:
	_clock += delta
	_warm -= delta
	var used := 0
	var alive := false
	for s in _strands:
		if not s.used:
			continue
		_advance(s, delta)
		if not s.attached and (s.count == 0 or _clock - s.born[s.head] >= LIFE):
			s.used = false
			continue
		alive = true
		used = _draw(s, used)
	if _warm > 0.0 and used == 0:
		return # o ensaio continua desenhado debaixo do chão
	multimesh.visible_instance_count = used
	(material_override as ShaderMaterial).set_shader_parameter("u_time", fmod(_clock, 100.0))
	if not alive:
		visible = false # parado e sem fumaça, nem é desenhado

func _advance(s: Strand, delta: float) -> void:
	var shift := Vector3.ZERO
	if s.attached:
		shift = _track(s)
		_measure(s, shift, delta)
		if not s.emitting:
			shift = Vector3.ZERO # nada saiu ainda para ir junto
		s.speed = lerpf(s.speed, s.velocity.length() if s.emitting else 0.0, 1.0 - exp(-12.0 * delta))
	else:
		s.loose += delta
	var air := 1.0 - exp(-DRAG * delta)
	for i in s.count:
		var k := posmod(s.head - i, POINTS)
		var stick := maxf(0.0, 1.0 - (_clock - s.born[k]) / STICK)
		s.vel[k] = s.vel[k].lerp(AIR, air)
		s.pos[k] += s.vel[k] * delta + shift * stick * stick
	if not s.attached:
		return
	s.since += delta
	if s.since < QUIET_TIME and not s.emitting:
		return
	var look: Dictionary = KINDS[s.kind]
	var heat := clampf((s.shots - 1) / HEAT_SHOTS, 0.0, 1.0)
	var time: float = lerpf(look["time"].x, look["time"].y, heat)
	if s.since >= time:
		s.release()
		return
	var want: float = lerpf(look["strength"].x, look["strength"].y, heat) * (1.0 - smoothstep(HOLD, time, s.since))
	if not s.emitting:
		s.emitting = true
		s.strength = want
		s.acc = 1.0 / RATE
		strands_born += 1
		last_origin = s.at
	else:
		s.strength = minf(want, s.strength + RISE * delta)
		s.acc += delta
	if s.acc >= 1.0 / RATE:
		s.acc = fmod(s.acc, 1.0 / RATE)
		var forward := s.forward
		if s.has_mouth:
			forward = (s.mouth as Node3D).global_basis * forward
		var jitter := Vector3(randf_range(-0.05, 0.05), randf_range(-0.03, 0.06), randf_range(-0.05, 0.05))
		var carried := (s.velocity * DRAGGED).limit_length(3.0)
		s.add(s.at, forward.normalized() * BLOW * float(look["blow"]) + carried + jitter, _clock, s.strength / (1.0 + DILUTE * s.speed))

## Acha a boca deste quadro e diz quanto ela andou. Arma trocada, guardada ou fora de cena: a boca solta o fio.
func _track(s: Strand) -> Vector3:
	if not s.has_mouth:
		return Vector3.ZERO
	if not is_instance_valid(s.mouth) or not (s.mouth as Node3D).is_inside_tree():
		if s.emitting:
			s.release()
		else:
			s.has_mouth = false # saiu antes de o fio começar: sai do ponto do tiro
		return Vector3.ZERO
	var mouth := s.mouth as Node3D
	var moved := mouth.global_position - s.at
	if not mouth.is_visible_in_tree() or not mouth.position.is_equal_approx(s.local) or (s.emitting and moved.length() > JUMP):
		s.release()
		return Vector3.ZERO
	s.at = mouth.global_position
	return moved

## A velocidade da boca. O soldado anda em passos de 1/60 s, que caem nos quadros de forma desigual (nenhum, um ou
## dois por quadro): dividir o que andou pelo tempo do quadro dava um embalo diferente a cada pedaço. Para ele a
## conta é pelo tempo dos passos; quem anda a cada quadro (o atirador), pelo tempo do quadro.
func _measure(s: Strand, moved: Vector3, delta: float) -> void:
	if not s.physical:
		s.velocity = moved / maxf(delta, 0.001)
		return
	var ticks := Engine.get_physics_frames() - s.tick
	if ticks > 0:
		s.velocity = moved / (ticks * get_physics_process_delta_time())
		s.tick += ticks

## A boca é de um corpo da física (o soldado)?
func _on_body(node: Node) -> bool:
	while node != null:
		if node is CharacterBody3D:
			return true
		node = node.get_parent()
	return false

## Escreve os pedaços do fio a partir da vaga `used`; devolve a próxima vaga livre.
func _draw(s: Strand, used: int) -> int:
	var points := PackedVector3Array()
	var ages := PackedFloat32Array()
	var births := PackedFloat32Array()
	var powers := PackedFloat32Array()
	if s.emitting:
		points.append(s.at)
		ages.append(0.0)
		births.append(_clock)
		powers.append(s.strength / (1.0 + DILUTE * s.speed))
	for i in s.count:
		var k := posmod(s.head - i, POINTS)
		var age := _clock - s.born[k]
		if age >= LIFE:
			break
		# duas ondas: uma larga e uma miúda; na boca não há nenhuma
		var t := s.born[k]
		var curl := Vector3(sin(t * 6.0 + age * 3.0) + 0.4 * sin(t * 13.0 - age * 4.0), sin(t * 5.0 + age * 2.0) * 0.4,
			cos(t * 5.3 + age * 2.6) + 0.4 * cos(t * 11.0 + age * 3.0)) * CURL * age
		var p := s.pos[k] + curl
		if not points.is_empty() and points[-1].distance_squared_to(p) < 0.0001:
			continue
		points.append(p)
		ages.append(age)
		births.append(s.born[k])
		powers.append(s.power[k])
	if points.size() < 2:
		return used
	_round(points)
	var width: float = KINDS[s.kind]["width"]
	_merge(points, ages, births, powers, width)
	_split(points, ages, births, powers)
	var n := points.size()
	var alphas := PackedFloat32Array()
	var widths := PackedFloat32Array()
	var tangents := PackedVector3Array()
	for i in n:
		var left := 1.0 - ages[i] / LIFE
		var alpha := powers[i] * OPACITY * pow(left, 1.1)
		var tail := 1.0 # o rabo (o começo do fio) afina em vez de acabar num corte
		if i > 0:
			tail = clampf((ages[n - 1] - ages[i]) / 0.4, 0.0, 1.0)
		alpha *= tail
		if not s.emitting: # a ponta que ficou solta afina em vez de acabar num corte
			alpha *= lerpf(1.0, clampf((ages[i] - ages[0]) / 0.15, 0.0, 1.0), minf(1.0, s.loose / 0.12))
		alphas.append(alpha)
		var puff := 1.0 + 0.3 * sin(births[i] * 17.0) * minf(ages[i] * 4.0, 1.0) # gordo aqui, magro ali
		# numa curva fechada a fita larga dobraria sobre si: estreita ali
		var bend := 1.0
		if i > 0 and i < n - 1:
			bend = clampf((points[i] - points[i - 1]).normalized().dot((points[i + 1] - points[i]).normalized()), 0.35, 1.0)
		widths.append(width * (0.06 + 0.22 * ages[i]) * puff * (0.7 + 0.3 * powers[i]) * bend * (0.35 + 0.65 * tail))
		tangents.append((points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized())
	for i in n - 1:
		if used >= SLOTS:
			break
		var a := fmod(births[i], 100.0)
		_segment(used, points[i], points[i + 1], tangents[i], tangents[i + 1],
			Color(a, a - (births[i] - births[i + 1]), ages[i], ages[i + 1]),
			Color(widths[i], widths[i + 1], alphas[i], alphas[i + 1]))
		used += 1
	return used

## Arredonda os cantos; as duas pontas (a boca e o rabo) ficam onde estão.
func _round(points: PackedVector3Array) -> void:
	for pass_i in SMOOTH:
		var before := points[0]
		for i in range(1, points.size() - 1):
			var here := points[i]
			points[i] = here * 0.5 + (before + points[i + 1]) * 0.25
			before = here

## Junta os pontos muito próximos (arma parada). A boca e o rabo ficam.
func _merge(points: PackedVector3Array, ages: PackedFloat32Array, births: PackedFloat32Array, powers: PackedFloat32Array, width: float) -> void:
	var i := 1
	while i < points.size() - 1:
		var reach := maxf(0.025, SHORT * width * (0.06 + 0.22 * ages[i]))
		if points[i].distance_to(points[i - 1]) < reach:
			points.remove_at(i)
			ages.remove_at(i)
			births.remove_at(i)
			powers.remove_at(i)
		else:
			i += 1

## Põe um ponto no meio dos pedaços compridos, pela curva que passa pelos vizinhos (Catmull-Rom).
func _split(points: PackedVector3Array, ages: PackedFloat32Array, births: PackedFloat32Array, powers: PackedFloat32Array) -> void:
	var i := points.size() - 2
	while i >= 0:
		var a := points[i]
		var b := points[i + 1]
		if a.distance_squared_to(b) > PIECE * PIECE:
			var before := points[maxi(i - 1, 0)]
			var after := points[mini(i + 2, points.size() - 1)]
			points.insert(i + 1, (a + b) * 0.5625 - (before + after) * 0.0625)
			ages.insert(i + 1, (ages[i] + ages[i + 1]) * 0.5)
			births.insert(i + 1, (births[i] + births[i + 1]) * 0.5)
			powers.insert(i + 1, (powers[i] + powers[i + 1]) * 0.5)
		i -= 1

## Um pedaço da fita. A "transformação" leva os dois pontos e as duas direções, não um giro.
func _segment(i: int, a: Vector3, b: Vector3, tan_a: Vector3, tan_b: Vector3, when: Color, look: Color) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis(b, tan_a, tan_b), a))
	multimesh.set_instance_color(i, when)
	multimesh.set_instance_custom_data(i, look)
