class_name Abominacao
extends Boss
## O Abominação, o boss da fase 3: sai do chão rugindo, anda pesado, corre quando fica longe, investe em linha
## reta (e fica tonto se bater em algo), soca de perto e morre uma vez só. O que todo boss faz igual (subir,
## levar dano, morrer, o soco e o andar) vem do `Boss`; aqui fica só o que é dele.

const TITLE := "O ABOMINAÇÃO" # tela de morte
const BAR_NAME := "ABOMINAÇÃO" # barra de vida
const ARRIVAL_TEXT := "O ABOMINAÇÃO CHEGOU" # faixa de mensagens
const HEIGHT := AbominacaoLook.TARGET_HEIGHT # a terra que se abre é desse tamanho
const TEST_WEAPON := "ak" # a vida com uma arma foi pensada nela
const TEST_SECOND := "rifle"
const TWO_GUNS_SHARE := 0.9 # com duas principais: 90% do dano das duas cheias

const MAX_HP := 10540.0 # 310 tiros de 34 (AK e pistola); a AK leva 330, então quem erra muito usa granada ou pistola
const DAZED_FACTOR := 2.0

const CHASE_SPEED := 6.5 # perto e na tela: alcança o soldado andando (4,8) mas não quem corre com Shift (7,8)
const RUN_SPEED := 7.0 # de longe ou fora da tela
const RUN_START_DIST := 10.0
const RUN_STOP_DIST := 8.0

const CHARGE_MIN_DIST := 3.0
const CHARGE_MAX_DIST := 12.0
const CHARGE_COOLDOWN_MIN := 3.0
const CHARGE_COOLDOWN_MAX := 4.5
const WARN_TIME := 1.0
const CHARGE_SPEED := 11.0
const CHARGE_LENGTH := 16.0
const BRAKE_TIME := 0.5
const CHARGE_DAMAGE := 65.0
const CHARGE_PUSH := 14.0
const SIDE_PUSH := 0.6
const CHARGE_HIT_REACH := 0.6
const WALL_HIT_DOT := -0.5 # batida de frente: a normal olha contra a direção da investida
const DAZE_TIME := 2.0

const HURT_TIME := 0.7
const RISE_DEPTH := 2.9
const CAPSULE_RADIUS := 0.7
const CAPSULE_HEIGHT := 2.4

## Medidos nas animações dele (metros por segundo do pé apoiado, na escala de 2,7 m).
const WALK_ANIM_SPEED := 2.45
const RUN_ANIM_SPEED := 5.1
const ROAR_WARN_FROM := 1.4 # o trecho do rugido em que ele mais abre os braços
const ROAR_WARN_TO := 3.4
const PUNCH_HIT_TIME := 0.65 # quando a garra passa à frente (1,3 s da animação)
const PUNCH_ANIM_SCALE := 2.0
const HURT_ANIM_SCALE := 2.0

var charge_cd := 0.0
var aura: AbominacaoAura # brasas, luz no chão e a força da aura

var _dir := Vector3.FORWARD # direção travada da investida
var _charged := 0.0
var _charge_hit := false

static func make_spec() -> BossSpec:
	var s := BossSpec.new()
	s.id = "abominacao"
	s.title = TITLE
	s.bar_name = BAR_NAME
	s.arrival_text = ARRIVAL_TEXT
	s.fell_text = ""
	s.max_hp = MAX_HP
	s.two_guns_share = TWO_GUNS_SHARE
	s.height = HEIGHT
	s.lie_at = Vector3(0.3, 0.0, 1.75) # cai de costas
	s.capsule_radius = CAPSULE_RADIUS
	s.capsule_height = CAPSULE_HEIGHT
	s.rise_depth = RISE_DEPTH
	s.arrival_sound = "boss_roar_long"
	s.pain_sound = "boss_pain"
	s.death_sound = "boss_death"
	s.test_weapon = TEST_WEAPON
	s.test_second = TEST_SECOND
	s.volumetric_fog = false
	return s

static func wants_charge(dist: float, visible: bool, cooldown_left: float) -> bool:
	return visible and cooldown_left <= 0.0 and dist >= CHARGE_MIN_DIST and dist <= CHARGE_MAX_DIST

## Começa a correr longe ou fora da tela; só volta a andar perto E na tela.
static func keeps_running(running: bool, dist: float, visible: bool) -> bool:
	return not visible or dist > (RUN_STOP_DIST if running else RUN_START_DIST)

static func damage_factor(by_grenade: bool, dazed: bool) -> float:
	return (GRENADE_FACTOR if by_grenade else 1.0) * (DAZED_FACTOR if dazed else 1.0)

## Para a frente e para o lado em que o soldado está, para ele sair da linha da investida.
static func push_direction(charge_dir: Vector3, boss_pos: Vector3, soldier_pos: Vector3) -> Vector3:
	var forward := Vector3(charge_dir.x, 0.0, charge_dir.z).normalized()
	var right := forward.cross(Vector3.UP)
	var side := -1.0 if (soldier_pos - boss_pos).dot(right) < 0.0 else 1.0
	return (forward + right * side * SIDE_PUSH).normalized()

func _init() -> void:
	spec = make_spec()
	hp = spec.max_hp

func setup(p_main: Node, p_target: Player) -> void:
	super.setup(p_main, p_target)
	charge_cd = randf_range(CHARGE_COOLDOWN_MIN, CHARGE_COOLDOWN_MAX)

func _ready() -> void:
	super._ready()
	aura = AbominacaoAura.new()
	add_child(aura)

func _set_state(next: String) -> void:
	super._set_state(next)
	_update_aura()

## Fim da subida: os efeitos acendem.
func _on_risen() -> void:
	super._on_risen()
	_update_aura()

## Mais forte no aviso e na investida; morto, apaga tudo (o feixe dos olhos junto).
func _update_aura() -> void:
	if aura == null:
		return
	var dead := state == "dead"
	aura.set_mode(not dead, state == "warn" or state == "charge")
	AbominacaoLook.set_aura(model, aura.strength)
	if dead:
		ZombieEyeBeam.set_on(model, false)

func is_dazed() -> bool:
	return state == "dazed"

# ---------------- o que o Boss pede ----------------

func _build_look() -> Node3D:
	return AbominacaoLook.build()

func _anim(n: String) -> String:
	return AbominacaoLook.anim_name(n)

func _damage_factor(by_grenade: bool) -> float:
	return damage_factor(by_grenade, is_dazed())

## Faz tremer quem está andando; o resto do tempo a granada só tira vida.
func _on_grenade_hit() -> void:
	if state == "walk" or state == "run":
		_set_state("hurt")
		_play("HitReact", 0.08, HURT_ANIM_SCALE)
		main.sfx.play_at(spec.pain_sound, global_position, -2.0)

func _play_punch() -> Vector2:
	_play("Swipe", 0.12, PUNCH_ANIM_SCALE)
	return Vector2(PUNCH_HIT_TIME, _length("Swipe") / PUNCH_ANIM_SCALE)

# ---------------- comportamento ----------------

func _tick_alive(delta: float) -> void:
	match state:
		"arrive": _tick_arrive(delta)
		"walk", "run": _tick_chase(delta)
		"warn": _tick_warn(delta)
		"charge": _tick_charge()
		"brake": _tick_brake()
		"dazed": _tick_timed(DAZE_TIME)
		"hurt": _tick_timed(HURT_TIME)

func _tick_arrive(delta: float) -> void:
	_face(_to_target(), delta, 4.0)
	if _t >= _length("Roar"):
		_set_state("walk")

func _tick_chase(delta: float) -> void:
	charge_cd = maxf(0.0, charge_cd - delta)
	_cool_down(delta)
	if _try_punch():
		return
	var dist := soldier_distance()
	var visible := on_screen()
	if wants_charge(dist, visible, charge_cd):
		_start_warn()
		return
	state = "run" if keeps_running(state == "run", dist, visible) else "walk"
	if state == "run":
		_chase(RUN_SPEED, RUN_ANIM_SPEED, delta, "Run")
	else:
		_chase(CHASE_SPEED, RUN_ANIM_SPEED, delta, "Run") # a 6,5 m/s a passada de andar ficaria 2,6 vezes rápida demais

func _start_warn() -> void:
	_set_state("warn")
	_play("Roar", 0.15, (ROAR_WARN_TO - ROAR_WARN_FROM) / WARN_TIME, ROAR_WARN_FROM)
	main.sfx.play_at("boss_roar", global_position, 0.0)

## Vira para o soldado enquanto ruge; no fim, a direção trava.
func _tick_warn(delta: float) -> void:
	_face(_to_target(), delta, 12.0)
	if _t < WARN_TIME:
		return
	_dir = _to_target().normalized()
	_set_state("charge")
	_charged = 0.0
	_charge_hit = false
	collision_mask = 1 # o soldado não segura a investida
	rotation.y = atan2(-_dir.x, -_dir.z)
	_play("Run", 0.1, CHARGE_SPEED / RUN_ANIM_SPEED)

func _tick_charge() -> void:
	var before := global_position
	_move_charge(CHARGE_SPEED)
	_charged += Vector2(global_position.x - before.x, global_position.z - before.z).length()
	_check_charge_hit()
	if _hit_head_on():
		_start_dazed()
	elif _charged >= CHARGE_LENGTH or _t >= CHARGE_LENGTH / CHARGE_SPEED + 0.5: # raspando num canto, o tempo encerra
		_set_state("brake")

func _tick_brake() -> void:
	var speed := CHARGE_SPEED * maxf(0.0, 1.0 - _t / BRAKE_TIME)
	_move_charge(speed)
	_check_charge_hit()
	if speed > CHARGE_SPEED * 0.5 and _hit_head_on():
		_start_dazed()
	elif _t >= BRAKE_TIME:
		_end_charge("walk")

func _move_charge(speed: float) -> void:
	velocity = _dir * speed
	move_and_slide()
	global_position.y = 0.0

## Pega o soldado uma vez só por investida e segue em frente.
func _check_charge_hit() -> void:
	if _charge_hit or target.dead or _to_target().length() >= CAPSULE_RADIUS + PLAYER_RADIUS + CHARGE_HIT_REACH or not _clear_line():
		return
	_charge_hit = true
	target.take_damage(CHARGE_DAMAGE)
	target.push(push_direction(_dir, global_position, target.global_position) * CHARGE_PUSH)
	main.sfx.play_at("boss_hit", global_position, -2.0)
	main.shake(0.6)

func _hit_head_on() -> bool:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().dot(_dir) < WALL_HIT_DOT:
			return true
	return false

func _end_charge(next: String) -> void:
	_set_state(next)
	collision_mask = 1 | 2
	charge_cd = randf_range(CHARGE_COOLDOWN_MIN, CHARGE_COOLDOWN_MAX)

func _start_dazed() -> void:
	_end_charge("dazed")
	velocity = Vector3.ZERO
	_play("Dizzy", 0.1)
	main.sfx.play_at("boss_crash", global_position, 0.0)
	main.shake(0.5)
	main.fx.dirt_burst(global_position + _dir * CAPSULE_RADIUS)

## Tonto ou tremendo: parado até o tempo do estado acabar.
func _tick_timed(duration: float) -> void:
	velocity = Vector3.ZERO
	if _t >= duration:
		_set_state("walk")
