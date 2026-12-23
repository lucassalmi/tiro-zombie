class_name Helicopter
extends Node3D
## O helicóptero do resgate (UH-1Y camuflado de selva): modelo, hélices que viram disco borrado, piloto, som em
## loop, os dois bloqueios do casco e as contas de voo (a chegada e a decolagem). Espaço dele: origem no chão embaixo do
## mastro da hélice grande, nariz para -Z, +X sai pela porta da direita.
## Quem dirige chama `spin()` uma vez por quadro, e só um dirige por vez (o Rescue na partida, o FinalScene na cena).

const SCENE := "res://assets/resgate/uh1y_camo_selva.glb"
const LOOP := "res://assets/resgate/sons/helicoptero_loop.ogg"

# Pontos medidos no modelo (espaço do helicóptero)
const CLIMB_ROOT := Vector3(1.9, 0.0, -0.78) # raiz da subida do soldado e do atirador, e da volta
const CLIMB_GIRO := -90.0
const STAND_ROOT := Vector3(2.25, 0.0, 0.5) # raiz da descida e do atirador de pé
const STAND_GIRO := 90.0
const PILOT_ROOT := Vector3(0.78, 0.0, -2.95)
const PILOT_GIRO := 180.0
const DOOR := Vector3(3.2, 0.0, -0.4) # o ponto no chão em frente à porta
const HULL_SIZE := Vector3(3.0, 2.4, 7.3) # a cabine
const HULL_CENTER := Vector3(0.0, 1.2, -1.45)
const POD_SIZE := Vector3(0.75, 2.4, 1.7) # os casulos das metralhadoras, um de cada lado, passam 74 cm da cabine
const POD_CENTER := Vector3(1.87, 1.2, 0.6) # o da direita; o da esquerda é o espelho
const TAIL_SIZE := Vector3(1.4, 2.0, 7.7) # a parte de trás e a cauda: o fundo da cauda fica baixo demais para passar por baixo
const TAIL_CENTER := Vector3(0.0, 1.0, 6.05)
const SMOKE_POS := Vector3(-3.6, 0.1, 4.8) # do lado de fora da porta oposta, perto da cauda
const FOOTPRINT := ArenaLayout.HELI_FOOTPRINT

const MAIN_ROTOR_SIZE := 14.9
const TAIL_ROTOR_SIZE := 3.3
const ROTOR_STEP := PI * 0.5 - 0.07 # o quanto o disco gira por quadro: assim o véu da hélice não pisca
const HULL_LAYER := 1

const LOOP_DB := -6.0 # na cena final
const GAME_LOOP_DB := 0.0 # na partida a hélice precisa aparecer no meio dos tiros
const LOOP_UNIT_SIZE := 16.0
const LOOP_MAX_DISTANCE := 250.0

# A chegada: pontos de passagem em segundos antes do pouso -> quanto fora do mastro (m) e altura da base (m)
const ARRIVAL_BEFORE: Array[float] = [0.0, 4.0, 8.0, 15.0, 20.0]
const ARRIVAL_OUT: Array[float] = [0.0, 0.0, 10.0, 60.0, 140.0]
const ARRIVAL_HEIGHT: Array[float] = [0.0, 6.0, 16.0, 25.0, 35.0]
const ARRIVAL_TURN_FROM := 20.0 # até aqui o nariz olha para onde ele vai; daqui gira até o giro do pouso...
const ARRIVAL_TURN_TO := 16.0 # ...e daqui em diante fica nele (a porta já virada para a arena)
const ARRIVAL_PITCH_DEG := 6.0 # andando, o nariz abaixa até isto
const ARRIVAL_PITCH_SPEED := 12.0 # m/s em que o nariz já está todo abaixado
const SLOPE_EPSILON := 0.01

# A decolagem: sobe devagar 3 m e vai embora numa curva
const RISE_TIME := 3.0
const RISE_HEIGHT := 3.0
const RISE_ROCK_DEG := 4.0
const TAKEOFF_DT := 1.0 / 60.0
const TAKEOFF_SPEED := 32.0 # m/s para a frente, em TAKEOFF_SPEED_TIME
const TAKEOFF_SPEED_TIME := 5.5
const TAKEOFF_CLIMB := 5.5 # m/s para cima, em TAKEOFF_CLIMB_TIME
const TAKEOFF_CLIMB_TIME := 2.5
const TAKEOFF_TURN_DEG := 16.0 # graus por segundo, entre TAKEOFF_TURN_FROM e TAKEOFF_TURN_TO
const TAKEOFF_TURN_FROM := 0.8
const TAKEOFF_TURN_TO := 2.8
const TAKEOFF_PITCH_DEG := -9.0
const TAKEOFF_ROLL_DEG := 14.0

const ROTOR_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform float spin = 0.0;
uniform float blades = 4.0;
uniform float base_a = 0.1;
uniform float streak_a = 0.3;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	float a = atan(p.y, p.x) - spin;
	float w = 0.5 + 0.5 * cos(blades * a);
	float streak = pow(w, 5.0) * (0.35 + 0.65 * r);
	float edge = 1.0 - smoothstep(0.9, 1.0, r);
	float hub = 1.0 - smoothstep(0.05, 0.09, r);
	ALBEDO = mix(vec3(0.32, 0.33, 0.35), vec3(0.06, 0.065, 0.07), hub); // as pás borradas pegam a luz do céu
	ROUGHNESS = 0.45;
	ALPHA = clamp((base_a + streak_a * streak) * edge + hub * 0.85, 0.0, 1.0);
}
"""

var model: Node3D
var discs: Array[MeshInstance3D] = []
var pilot: SoldierRig
var hull_body: StaticBody3D
var tail_body: StaticBody3D
var loop_3d: AudioStreamPlayer3D # a hélice: um aparelho próprio, nunca o do Sfx, para outros sons não roubarem
var _disc_mats: Array[ShaderMaterial] = []
var _spin := 0.0

## Carrega o modelo, as animações e o som e monta e apaga um helicóptero (o modelo tem 10,6 MB: sem isso o jogo
## engasga no 250º).
## Os recursos pesados ficam guardados aqui: sem uma referência o Godot os descarta e o `load` seguinte lê o arquivo de novo.
static var _kept: Array[Resource] = []

## `parent` é um nó que já esteja na árvore e livre: a raiz não serve, porque na abertura do jogo ela está ocupada.
static func prewarm(parent: Node) -> void:
	_kept.clear()
	_kept.append(load(SCENE))
	_kept.append(load(LOOP))
	_kept.append(load(FinalBombing.JET_SCENE)) # o caça leva ~0,7 s para carregar: não pode ser no corte da cena final
	for n in ["subida_soldado", "subida_atirador", "descida_atirador", "volta_atirador", "piloto"]:
		_kept.append(load(RescuePuppet.ANIMS + n + ".res"))
	var h := Helicopter.new()
	parent.add_child(h)
	h.build()
	parent.remove_child(h)
	h.free()

## Monta tudo. Chame depois de pôr o helicóptero na árvore (o piloto precisa dela para montar o esqueleto).
func build() -> void:
	model = (load(SCENE) as PackedScene).instantiate()
	add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = Player.PLAYER_RENDER_LAYER # as manchas de sangue no chão não pintam o helicóptero
	_build_rotors()
	_build_pilot()
	hull_body = _make_body(HULL_SIZE, HULL_CENTER)
	for side in [-1.0, 1.0]:
		_add_box(hull_body, POD_SIZE, POD_CENTER * Vector3(side, 1, 1))
	tail_body = _make_body(TAIL_SIZE, TAIL_CENTER)
	set_hull(false)
	_build_sound()

## Girando rápido, as pás viram um disco borrado e meio transparente.
func _build_rotors() -> void:
	var big: Node3D = model.find_child("HeliceGrande", true, false)
	var small: Node3D = model.find_child("HelicePequena", true, false)
	big.visible = false
	small.visible = false
	var main_disc := _rotor_disc(MAIN_ROTOR_SIZE, 0.13, 0.3)
	big.get_parent().add_child(main_disc)
	main_disc.position = big.position + Vector3(0, 0.17, 0)
	main_disc.rotation_degrees.x = -90.0
	var tail_disc := _rotor_disc(TAIL_ROTOR_SIZE, 0.06, 0.2) # o de trás, mais fraco
	small.get_parent().add_child(tail_disc)
	tail_disc.position = small.position
	tail_disc.rotation_degrees.y = 90.0

func _rotor_disc(size: float, base_a: float, streak_a: float) -> MeshInstance3D:
	var sh := Shader.new()
	sh.code = ROTOR_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("blades", 4.0)
	mat.set_shader_parameter("base_a", base_a)
	mat.set_shader_parameter("streak_a", streak_a)
	_disc_mats.append(mat)
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = Player.PLAYER_RENDER_LAYER
	discs.append(mi)
	return mi

## O piloto: só uma pose, no banco da direita.
func _build_pilot() -> void:
	pilot = SoldierRig.new()
	add_child(pilot)
	pilot.transform = RescuePuppet.root_xf(PILOT_ROOT, PILOT_GIRO)
	RescuePuppet.make(pilot)
	RescuePuppet.add_anims(pilot, ["piloto"], ["piloto"])
	pilot.anim.play(RescuePuppet.LIBRARY + "/piloto")

func _make_body(size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	_add_box(body, size, center)
	add_child(body)
	return body

func _add_box(body: StaticBody3D, size: Vector3, center: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	body.add_child(cs)

func _build_sound() -> void:
	loop_3d = AudioStreamPlayer3D.new()
	var st := (load(LOOP) as AudioStream).duplicate()
	st.set("loop", true)
	loop_3d.stream = st
	loop_3d.volume_db = GAME_LOOP_DB
	loop_3d.unit_size = LOOP_UNIT_SIZE
	loop_3d.max_distance = LOOP_MAX_DISTANCE
	loop_3d.position = Vector3(0, 3.0, 0)
	add_child(loop_3d)

## Liga e desliga os dois bloqueios (cabine e cauda): só pousado.
func set_hull(on: bool) -> void:
	for b in [hull_body, tail_body]:
		(b as StaticBody3D).collision_layer = HULL_LAYER if on else 0

## A hélice começa a tocar (o Rescue liga quando ele aparece).
func play_loop() -> void:
	loop_3d.play()

func door_point() -> Vector3:
	return global_transform * DOOR

## Gira as hélices e os discos um passo.
func spin() -> void:
	_spin += ROTOR_STEP
	for m in _disc_mats:
		m.set_shader_parameter("spin", _spin)

func spin_angle() -> float:
	return _spin

# ---------------------------------------------------------------- a chegada

## Uma cúbica de Hermite por trecho entre os pontos de passagem (s = segundos antes do pouso). A velocidade em cada ponto
## é a média das inclinações dos dois trechos; no primeiro ponto (20 s) é a do primeiro trecho; `flat` lista os pontos
## onde ela é 0 (o pouso macio). Com isso as curvas só descem, sem passar do ponto e sem tranco.
static func _curve(values: Array[float], s: float, flat: Array[int]) -> float:
	var n := ARRIVAL_BEFORE.size()
	s = clampf(s, ARRIVAL_BEFORE[0], ARRIVAL_BEFORE[n - 1])
	var k := 0
	while k < n - 2 and s > ARRIVAL_BEFORE[k + 1]:
		k += 1
	var h := ARRIVAL_BEFORE[k + 1] - ARRIVAL_BEFORE[k]
	var u := (s - ARRIVAL_BEFORE[k]) / h
	var m0 := _tangent(values, k, flat)
	var m1 := _tangent(values, k + 1, flat)
	var u2 := u * u
	var u3 := u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * values[k] + (u3 - 2.0 * u2 + u) * h * m0 \
		+ (-2.0 * u3 + 3.0 * u2) * values[k + 1] + (u3 - u2) * h * m1

static func _slope(values: Array[float], k: int) -> float:
	return (values[k + 1] - values[k]) / (ARRIVAL_BEFORE[k + 1] - ARRIVAL_BEFORE[k])

static func _tangent(values: Array[float], i: int, flat: Array[int]) -> float:
	var n := ARRIVAL_BEFORE.size()
	if i in flat:
		return 0.0
	if i == 0:
		return _slope(values, 0)
	if i == n - 1:
		return _slope(values, n - 2)
	return (_slope(values, i - 1) + _slope(values, i)) * 0.5

## Onde ele está faltando `before` segundos para encostar. Com `before` >= 20 é o ponto dos 20 s; com 0 é `rest` exato.
static func arrival_xf(rest: Transform3D, before: float) -> Transform3D:
	before = clampf(before, 0.0, ARRIVAL_BEFORE[ARRIVAL_BEFORE.size() - 1])
	var mast := rest.origin
	var out := Vector3(mast.x, 0.0, mast.z).normalized() # do meio da arena para o canto, no chão
	var dist := _curve(ARRIVAL_OUT, before, [0, 1])
	var height := _curve(ARRIVAL_HEIGHT, before, [0])
	var rest_yaw := atan2(rest.basis.z.x, rest.basis.z.z)
	var travel_yaw := atan2(out.x, out.z) # o nariz (-Z) olha contra `out`: para onde ele vai
	var turn := smoothstep(0.0, 1.0, clampf((ARRIVAL_TURN_FROM - before) / (ARRIVAL_TURN_FROM - ARRIVAL_TURN_TO), 0.0, 1.0))
	var yaw := lerp_angle(travel_yaw, rest_yaw, turn)
	var lo := maxf(before - SLOPE_EPSILON, 0.0)
	var speed := (_curve(ARRIVAL_OUT, before + SLOPE_EPSILON, [0, 1]) - _curve(ARRIVAL_OUT, lo, [0, 1])) / (before + SLOPE_EPSILON - lo) # m/s para dentro
	var pitch := -deg_to_rad(ARRIVAL_PITCH_DEG) * clampf(speed / ARRIVAL_PITCH_SPEED, 0.0, 1.0)
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	return Transform3D(basis, mast + out * dist + Vector3.UP * height)

# ---------------------------------------------------------------- a decolagem

## O caminho da decolagem, passo a passo de TAKEOFF_DT, por `duration` segundos desde que ele começa a subir.
## Com o passo fixo o caminho é sempre o mesmo, em qualquer quadro por segundo (a soma quadro a quadro muda com o passo).
static func takeoff_track(rest: Transform3D, duration: float) -> Array[Transform3D]:
	var track: Array[Transform3D] = []
	var steps := int(ceilf(duration / TAKEOFF_DT))
	var yaw := atan2(rest.basis.z.x, rest.basis.z.z)
	var pos := rest.origin + Vector3(0.0, RISE_HEIGHT, 0.0)
	for i in steps + 1:
		var u := float(i) * TAKEOFF_DT
		if u < RISE_TIME:
			var s := u / RISE_TIME
			var hgt := RISE_HEIGHT * s * s * (3.0 - 2.0 * s)
			var tilt := Basis(Vector3.RIGHT, deg_to_rad(-RISE_ROCK_DEG * sin(PI * s)))
			track.append(Transform3D(rest.basis * tilt, rest.origin + Vector3(0.0, hgt, 0.0)))
			continue
		var f := u - RISE_TIME
		var v := TAKEOFF_SPEED * smoothstep(0.0, TAKEOFF_SPEED_TIME, f)
		var vy := TAKEOFF_CLIMB * smoothstep(0.0, TAKEOFF_CLIMB_TIME, f)
		yaw += deg_to_rad(TAKEOFF_TURN_DEG) * smoothstep(TAKEOFF_TURN_FROM, TAKEOFF_TURN_TO, f) * TAKEOFF_DT # a curva, antes da posição
		var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
		pos += fwd * v * TAKEOFF_DT + Vector3.UP * vy * TAKEOFF_DT
		var pitch := deg_to_rad(TAKEOFF_PITCH_DEG) * smoothstep(0.0, 1.2, f) * (1.0 - 0.45 * smoothstep(3.0, 6.0, f)) + deg_to_rad(0.6) * sin(f * 1.7)
		var roll := deg_to_rad(TAKEOFF_ROLL_DEG) * smoothstep(TAKEOFF_TURN_FROM, TAKEOFF_TURN_TO, f) + deg_to_rad(0.8) * sin(f * 2.3)
		track.append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3(0, 0, 1), roll), pos))
	return track

## O ponto do caminho em `since` segundos, misturando os dois passos vizinhos.
static func track_at(track: Array[Transform3D], since: float) -> Transform3D:
	var f := clampf(since / TAKEOFF_DT, 0.0, float(track.size() - 1))
	var i := mini(int(f), track.size() - 2)
	return track[i].interpolate_with(track[i + 1], f - float(i))

# ---------------------------------------------------------------- fumaça e poeira

static func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex

static func _puff_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = _soft_dot()
	return mat

## A fumaça vermelha de sinalizador. Sai escondida e sem soltar (partícula que nasce parada desenha lixo no Vulkan):
## quem usa põe no mundo, em rest * SMOKE_POS (nunca dentro do helicóptero: na decolagem ela fica no chão), e liga.
## `rest` gira o vento: leva a fumaça para o canto, longe da câmera da porta.
static func make_smoke(rest := Transform3D.IDENTITY) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = _puff_material()
	smoke.mesh = q
	smoke.amount = 56
	smoke.lifetime = 6.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.6
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 38.0
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 1.1
	smoke.gravity = rest.basis * Vector3(-0.45, 0.1, 0.15)
	smoke.damping_min = 0.2
	smoke.damping_max = 0.4
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1.0))
	sc.add_point(Vector2(1, 3.6))
	smoke.scale_amount_curve = sc
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.5, 0.09, 0.07, 0.65))
	ramp.add_point(0.4, Color(0.44, 0.15, 0.13, 0.45))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.36, 0.25, 0.23, 0.0))
	smoke.color_ramp = ramp
	smoke.layers = 2
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.extra_cull_margin = 10.0
	smoke.emitting = false
	smoke.visible = false
	return smoke

const DUST_AMOUNT := 70
const DUST_RING_OUTER := 7.0
const DUST_RING_INNER := 3.0

## A poeira do vento da hélice: um anel de poeira no chão, embaixo do mastro. Sai escondida e sem soltar, e fica no mundo.
static func make_dust() -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	q.material = _puff_material()
	dust.mesh = q
	dust.amount = DUST_AMOUNT
	dust.lifetime = 1.8
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_height = 0.2
	dust.emission_ring_radius = DUST_RING_OUTER
	dust.emission_ring_inner_radius = DUST_RING_INNER
	dust.direction = Vector3.UP
	dust.spread = 25.0
	dust.initial_velocity_min = 0.2
	dust.initial_velocity_max = 0.8
	dust.radial_accel_min = 2.0
	dust.radial_accel_max = 4.0
	dust.gravity = Vector3.ZERO
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.62, 0.55, 0.44, 0.0))
	ramp.add_point(0.2, Color(0.62, 0.55, 0.44, 0.35))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.62, 0.55, 0.44, 0.0))
	dust.color_ramp = ramp
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.emitting = false
	dust.visible = false
	return dust
