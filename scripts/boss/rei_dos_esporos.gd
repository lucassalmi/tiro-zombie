class_name ReiDosEsporos
extends Boss
## O Rei dos Esporos, o boss da fase 6: sai do chão rugindo dentro de uma névoa que queima, anda devagar (e apressa
## quando fica longe), chama infectados do chão aos gritos, cospe bolas de ácido, dá tapa de perto e, na metade
## da vida, enfurece. O que todo boss faz igual (subir, levar dano, morrer, o tapa e o andar) vem do `Boss`.
##
## Estados (`state`): "rise", "arrive", "walk", "hurry", "summon", "spit", "punch", "hurt", "rage", "idle", "dead".

const TITLE := "O REI DOS ESPOROS" # tela de morte
const BAR_NAME := "REI DOS ESPOROS" # barra de vida
const ARRIVAL_TEXT := "O REI DOS ESPOROS CHEGOU" # faixa de mensagens
const FELL_TEXT := "O REI DOS ESPOROS CAIU" # faixa quando ele cai com extras vivos
const HEIGHT := ReiLook.TARGET_HEIGHT # a terra que se abre é desse tamanho
const TEST_WEAPON := "bullpup_big"
const TEST_SECOND := "bullpup"
const TWO_GUNS_SHARE := 0.82 # com duas principais: 82% do dano das duas cheias

## Pedido do Lucas (17/12): 12.000. A bullpup grande leva 420 tiros de 35 (14.700): são 343 deles, 82% da munição.
## Com as 3 granadas (3 × 1.080) caem uns 251 tiros e sobram uns 169 para os infectados em volta.
const MAX_HP := 12000.0
const RAGE_AT := 0.5 # enfurece com metade da vida

const WALK_SPEED := 1.0
const RAGE_WALK_SPEED := 1.6
const HURRY_SPEED := 3.5
const RAGE_HURRY_SPEED := 4.5
const HURRY_START_DIST := 12.0
const HURRY_STOP_DIST := 10.0

## A névoa em volta dele: o que se vê é a área que queima.
const FOG_RADIUS := 3.0
const FOG_HEIGHT := 2.0
const FOG_BURN := 15.0 # por segundo

const SUMMON_INTERVAL := 8.0
const RAGE_SUMMON_INTERVAL := 5.0
const SUMMON_CLOUDS := 3
const EXTRAS_PER_CLOUD := 2
const EXTRA_GAP := 0.4 # o segundo extra de cada nuvem sobe 0,4 s depois do primeiro
const CLOUD_DIST_MIN := 2.0
const CLOUD_DIST_MAX := 3.5
const CLOUD_RADIUS := 1.0
const CLOUD_HEIGHT := 1.2
const CLOUD_LIFE := 2.5
const CLOUD_TRIES := 12
const CLOUD_SPACING := 1.5
const EXTRA_LIMIT := 18
const RAGE_EXTRA_LIMIT := 24
const OFFSCREEN_SUMMON_INTERVAL := 2.0 # perdeu o Rei de vista: ele chama sem parar, um pouco de cada vez
const OFFSCREEN_CLOUDS := 1

const SPIT_CD_MIN := 3.5
const SPIT_CD_MAX := 4.5
const SPIT_MIN_DIST := 5.0
const FAN_SIDE := 2.5
const RAGE_BALLS := 3
const ARENA_KEEP := 0.5 # as bolas do leque caem pelo menos 0,5 m dentro do muro

const HURT_TIME := 1.0
const RISE_DEPTH := 3.2
const CAPSULE_RADIUS := 0.55
const CAPSULE_HEIGHT := 2.8

## Medidos nas animações dele (metros por segundo do pé apoiado, na escala de 3 m; o resto em segundos da animação).
const WALK_ANIM_SPEED := 0.98
const RUN_ANIM_SPEED := 3.6
const SCREAM_BURST_TIME := 1.3 # o pico do grito: boca e braços mais abertos
const SPIT_ANIM_SCALE := 1.5 # o cuspe inteiro dura 1,73 s
const SPIT_RELEASE_TIME := 0.867 # o tranco da cabeça (1,3 s da animação), já na velocidade do jogo
const PUNCH_FROM := 1.5 # um golpe só da animação (ela tem vários seguidos): da pose baixa ao braço de volta
const PUNCH_TO := 2.5
const PUNCH_HIT_TIME := 0.4 # a garra passa à frente (1,9 s da animação), contado do começo do trecho
const ROAR_RAGE_FROM := 0.8 # o trecho do rugido em que ele levanta e abre os braços
const ROAR_RAGE_TO := 2.8

var raged := false
var aura: SporeFog
var pending_spawns: Array = [] # os extras que ainda vão subir: {"left": segundos, "pos": ponto}
var summon_cd := 0.0
var spit_cd := 0.0

var _offscreen_summon_left := 0.0
var _rng := RandomNumberGenerator.new()
var _summon_budget := 0
var _burst_done := false
var _spit_released := false
var _skeleton: Skeleton3D
var _head_bone := -1

static func make_spec() -> BossSpec:
	var s := BossSpec.new()
	s.id = "rei_dos_esporos"
	s.title = TITLE
	s.bar_name = BAR_NAME
	s.arrival_text = ARRIVAL_TEXT
	s.fell_text = FELL_TEXT
	s.max_hp = MAX_HP
	s.two_guns_share = TWO_GUNS_SHARE
	s.height = HEIGHT
	s.lie_at = Vector3(0.0, 0.0, -2.1) # cai de bruços, para a frente
	s.capsule_radius = CAPSULE_RADIUS
	s.capsule_height = CAPSULE_HEIGHT
	s.rise_depth = RISE_DEPTH
	s.arrival_sound = "rei_scream_long"
	s.pain_sound = "rei_pain"
	s.death_sound = "rei_death"
	s.test_weapon = TEST_WEAPON
	s.test_second = TEST_SECOND
	s.volumetric_fog = true
	return s

## Apressa longe ou fora da tela; só volta ao passo normal perto E na tela.
static func keeps_hurrying(hurrying: bool, dist: float, visible: bool) -> bool:
	return not visible or dist > (HURRY_STOP_DIST if hurrying else HURRY_START_DIST)

## Quantos extras um chamado ainda pode trazer sem passar do limite.
static func summon_budget(alive: int, limit: int) -> int:
	return clampi(limit - alive, 0, SUMMON_CLOUDS * EXTRAS_PER_CLOUD)

static func wants_spit(dist: float, visible: bool, cd_left: float) -> bool:
	return visible and cd_left <= 0.0 and dist >= SPIT_MIN_DIST

## Onde caem as bolas: a primeira no soldado; com 3, as outras duas a 2,5 m para cada lado, na reta que cruza a
## linha dele ao soldado. Todas no chão, a pelo menos 0,5 m do muro e fora das bocas dos túneis (o anel e a poça são
## desenhados no chão: caindo perto do poço aberto, ficariam no ar em cima da escada).
static func fan_targets(boss_pos: Vector3, soldier_pos: Vector3, count: int) -> Array[Vector3]:
	var center := Vector3(soldier_pos.x, 0.0, soldier_pos.z)
	var out: Array[Vector3] = [_keep_inside(center)]
	if count >= 3:
		var line := Vector3(soldier_pos.x - boss_pos.x, 0.0, soldier_pos.z - boss_pos.z)
		var side := Vector3(-line.z, 0.0, line.x).normalized() if line.length() > 0.01 else Vector3.RIGHT
		out.append(_keep_inside(center + side * FAN_SIDE))
		out.append(_keep_inside(center - side * FAN_SIDE))
	return out

static func _keep_inside(p: Vector3) -> Vector3:
	var limit := ArenaLayout.HALF_SIZE - ARENA_KEEP
	var inside := Vector3(clampf(p.x, -limit, limit), 0.0, clampf(p.z, -limit, limit))
	var clear := ArenaLayout.push_out_of_tunnels(inside, SporeSpit.RADIUS)
	return Vector3(clampf(clear.x, -limit, limit), 0.0, clampf(clear.z, -limit, limit))

## A nuvem do chamado cabe aqui? Dentro da arena (longe do muro), fora dos obstáculos e longe das outras nuvens.
static func cloud_ok(p: Vector3, others: Array[Vector3]) -> bool:
	var limit := ArenaLayout.HALF_SIZE - ArenaLayout.SPAWN_WALL_MARGIN
	if absf(p.x) > limit or absf(p.z) > limit or ArenaLayout.is_blocked(p, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
		return false
	for o in others:
		if Vector2(p.x - o.x, p.z - o.z).length() < CLOUD_SPACING:
			return false
	return true

## Os pontos das nuvens ao redor de `center`: cada uma tenta até 12 sorteios e a primeira que serve fica;
## nuvem sem lugar não estoura (podem voltar menos pontos do que o pedido).
static func pick_cloud_points(center: Vector3, count: int, rng: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in count:
		for attempt in CLOUD_TRIES:
			var angle := rng.randf() * TAU
			var dist := rng.randf_range(CLOUD_DIST_MIN, CLOUD_DIST_MAX)
			var p := Vector3(center.x + cos(angle) * dist, 0.0, center.z + sin(angle) * dist)
			if cloud_ok(p, out):
				out.append(p)
				break
	return out

## Dentro da névoa dele? Conta só a distância no chão.
static func in_fog(boss_pos: Vector3, soldier_pos: Vector3) -> bool:
	return Vector2(soldier_pos.x - boss_pos.x, soldier_pos.z - boss_pos.z).length() < FOG_RADIUS

func _init() -> void:
	spec = make_spec()
	hp = spec.max_hp

func setup(p_main: Node, p_target: Player) -> void:
	super.setup(p_main, p_target)
	_rng.randomize()
	spit_cd = _rng.randf_range(SPIT_CD_MIN, SPIT_CD_MAX)

func _ready() -> void:
	super._ready()
	_skeleton = ReiLook.skeleton_of(model)
	_head_bone = _skeleton.find_bone(ReiLook.HEAD_BONE)
	SporeJets.set_on(model, true) # os jatos já soltam esporos subindo (com o modelo já na cena)
	aura = SporeFog.new() # a névoa já sai do buraco junto com ele
	main.world.add_child(aura)
	aura.setup(FOG_RADIUS, FOG_HEIGHT)
	aura.follow(self)

## Se ele some antes de morrer (troca de fase, teste), a névoa dele vai junto.
func _exit_tree() -> void:
	if state != "dead" and is_instance_valid(aura):
		aura.queue_free()

# ---------------- o que o Boss pede ----------------

func _build_look() -> Node3D:
	var look := ReiLook.build()
	SporeJets.attach(look, ReiLook.skeleton_of(look))
	return look

func _anim(n: String) -> String:
	return ReiLook.anim_name(n)

## O feixe verde acende quando ele termina de sair do chão.
func _on_risen() -> void:
	super._on_risen()
	ZombieEyeBeam.set_on(model, true)

func _enter_walk() -> void:
	summon_cd = 0.0
	ZombieEyeBeam.set_on(model, true)

func _on_grenade_hit() -> void:
	if state == "walk" or state == "hurry":
		_set_state("hurt")
		velocity = Vector3.ZERO
		_play("HitReact", 0.08)
		main.sfx.play_at(spec.pain_sound, global_position, -2.0)

func _play_punch() -> Vector2:
	_play("Punch", 0.12, 1.0, PUNCH_FROM)
	return Vector2(PUNCH_HIT_TIME, PUNCH_TO - PUNCH_FROM)

func _on_death() -> void:
	if is_instance_valid(aura):
		aura.dissolve()
	SporeJets.set_on(model, false)
	ZombieEyeBeam.set_on(model, false)
	pending_spawns.clear() # os que ainda não subiram não sobem: ele para de chamar

# ---------------- números que mudam na fúria ----------------

func walk_speed() -> float:
	return RAGE_WALK_SPEED if raged else WALK_SPEED

func hurry_speed() -> float:
	return RAGE_HURRY_SPEED if raged else HURRY_SPEED

func summon_interval() -> float:
	return RAGE_SUMMON_INTERVAL if raged else SUMMON_INTERVAL

func extra_limit() -> int:
	return RAGE_EXTRA_LIMIT if raged else EXTRA_LIMIT

## Os extras vivos mais os que ainda vão subir: é o que conta para o limite.
func extras_planned() -> int:
	return BossFight.count_extras(get_tree()) + pending_spawns.size()

# ---------------- comportamento ----------------

## O que vale em qualquer estado: os extras que esperam para subir e a névoa que queima.
func _physics_process(delta: float) -> void:
	if state != "dead" and target != null and is_instance_valid(target):
		_tick_pending(delta)
		if state != "rise" and in_fog(global_position, target.global_position):
			target.burn(FOG_BURN * delta)
	super._physics_process(delta)

func _tick_alive(delta: float) -> void:
	match state:
		"arrive": _tick_arrive(delta)
		"walk", "hurry": _tick_chase(delta)
		"summon": _tick_summon(delta)
		"spit": _tick_spit(delta)
		"rage": _tick_rage(delta)
		"hurt": _tick_hurt()

func _tick_arrive(delta: float) -> void:
	_face(_to_target(), delta, 4.0)
	if _t >= _length("Roar"):
		_set_state("walk")
		summon_cd = 0.0 # o primeiro chamado vem logo depois do grito

## Anda atrás do soldado; antes, na ordem: fúria, tapa, chamado e cuspe.
func _tick_chase(delta: float) -> void:
	var visible := on_screen()
	_cool_down(delta)
	summon_cd = maxf(0.0, summon_cd - delta)
	spit_cd = maxf(0.0, spit_cd - delta)
	if not visible:
		_offscreen_summon_left = maxf(0.0, _offscreen_summon_left - delta)
	if _try_rage() or _try_punch() or _try_summon():
		return
	if not visible and _offscreen_summon_left <= 0.0:
		_offscreen_summon()
	var dist := soldier_distance()
	if _try_spit(dist, visible):
		return
	state = "hurry" if keeps_hurrying(state == "hurry", dist, visible) else "walk"
	if state == "hurry":
		_chase(hurry_speed(), RUN_ANIM_SPEED, delta, "Run")
	else:
		_chase(walk_speed(), WALK_ANIM_SPEED, delta, "Walk")

# ---------------- chamado ----------------

func _try_summon() -> bool:
	if summon_cd > 0.0:
		return false
	_summon_budget = summon_budget(extras_planned(), extra_limit())
	if _summon_budget == 0:
		summon_cd = summon_interval() # nada a chamar: a espera recomeça
		return false
	_set_state("summon")
	_burst_done = false
	velocity = Vector3.ZERO
	_play("Scream", 0.15)
	main.sfx.play_at("rei_scream", global_position, 0.0)
	return true

func _tick_summon(delta: float) -> void:
	velocity = Vector3.ZERO
	_face(_to_target(), delta, 4.0)
	if not _burst_done and _t >= SCREAM_BURST_TIME:
		_burst_done = true
		_burst(pick_cloud_points(global_position, ceili(_summon_budget / 2.0), _rng), _summon_budget)
	if _t >= _length("Scream"):
		_set_state("walk")
		summon_cd = summon_interval()

## Perdeu o Rei de vista: uma nuvem pequena de tempos em tempos, sem parar de andar nem gritar.
func _offscreen_summon() -> void:
	_offscreen_summon_left = OFFSCREEN_SUMMON_INTERVAL
	var budget := mini(summon_budget(extras_planned(), extra_limit()), OFFSCREEN_CLOUDS * EXTRAS_PER_CLOUD)
	if budget > 0:
		_burst(pick_cloud_points(global_position, OFFSCREEN_CLOUDS, _rng), budget)

## Uma nuvem em cada ponto, com o som do estouro, e os extras: um sobe agora e o outro `EXTRA_GAP` depois.
func _burst(points: Array[Vector3], extras: int) -> void:
	for pt in points:
		var cloud := SporeFog.new()
		main.world.add_child(cloud)
		cloud.global_position = pt
		cloud.setup(CLOUD_RADIUS, CLOUD_HEIGHT, CLOUD_LIFE)
		main.sfx.play_at("spore_burst", pt, 0.0)
		for k in EXTRAS_PER_CLOUD:
			if extras <= 0:
				break
			extras -= 1
			if k == 0:
				main.spawn_extra(pt)
			else:
				pending_spawns.append({"left": EXTRA_GAP * k, "pos": pt})

func _tick_pending(delta: float) -> void:
	var i := 0
	while i < pending_spawns.size():
		var entry: Dictionary = pending_spawns[i]
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			pending_spawns.remove_at(i)
			main.spawn_extra(entry["pos"])
		else:
			i += 1

# ---------------- cuspe ----------------

func _try_spit(dist: float, visible: bool) -> bool:
	if not wants_spit(dist, visible, spit_cd):
		return false
	_set_state("spit")
	_spit_released = false
	velocity = Vector3.ZERO
	_play("Spit", 0.15, SPIT_ANIM_SCALE)
	return true

func _tick_spit(delta: float) -> void:
	velocity = Vector3.ZERO
	_face(_to_target(), delta, 8.0)
	if not _spit_released and _t >= SPIT_RELEASE_TIME:
		_spit_released = true
		_release_spit()
	if _t >= _length("Spit") / SPIT_ANIM_SCALE:
		_set_state("walk")
		spit_cd = _rng.randf_range(SPIT_CD_MIN, SPIT_CD_MAX)

## As bolas saem da cabeça dele: 1, ou o leque de 3 na fúria.
func _release_spit() -> void:
	var from := _head_position()
	for at in fan_targets(global_position, target.global_position, RAGE_BALLS if raged else 1):
		SporeSpit.new().launch(main, from, at)
	main.sfx.play_at("rei_spit", from, 0.0)

func _head_position() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin

# ---------------- fúria ----------------

## Com metade da vida, uma vez só, ele para e ruge: a névoa e os jatos ficam mais fortes.
func _try_rage() -> bool:
	if raged or hp > spec.max_hp * RAGE_AT: # a vida desta luta, não a constante
		return false
	raged = true
	_set_state("rage")
	velocity = Vector3.ZERO
	_play("Roar", 0.15, 1.0, ROAR_RAGE_FROM)
	main.sfx.play_at("rei_scream_long", global_position, 4.0)
	aura.set_rage(true)
	SporeJets.set_rage(model, true)
	return true

func _tick_rage(delta: float) -> void:
	velocity = Vector3.ZERO
	_face(_to_target(), delta, 4.0)
	if _t >= ROAR_RAGE_TO - ROAR_RAGE_FROM:
		_set_state("walk")

func _tick_hurt() -> void:
	velocity = Vector3.ZERO
	if _t >= HURT_TIME:
		_set_state("walk")
