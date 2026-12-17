class_name Abominacao
extends CharacterBody3D
## O Abominação, o boss da fase 3: sai do chão rugindo, anda pesado, corre quando fica longe, investe em linha
## reta (e fica tonto se bater em algo), soca de perto e morre uma vez só.

signal killed(boss: Abominacao)

const TITLE := "O ABOMINAÇÃO" # tela de morte
const BAR_NAME := "ABOMINAÇÃO" # barra de vida
const ARRIVAL_TEXT := "O ABOMINAÇÃO CHEGOU" # faixa de mensagens
const HEIGHT := AbominacaoLook.TARGET_HEIGHT # a terra que se abre é desse tamanho

const MAX_HP := 10540.0 # 310 tiros de 34 (AK e pistola); a AK leva 330, então quem erra muito usa granada ou pistola
const GRENADE_FACTOR := 4.0
const DAZED_FACTOR := 2.0

const WALK_SPEED := 1.2
const RUN_SPEED := 5.5
const RUN_START_DIST := 10.0
const RUN_STOP_DIST := 8.0

const CHARGE_MIN_DIST := 4.0
const CHARGE_MAX_DIST := 10.0
const CHARGE_COOLDOWN_MIN := 5.0
const CHARGE_COOLDOWN_MAX := 7.0
const WARN_TIME := 1.0
const CHARGE_SPEED := 9.0
const CHARGE_LENGTH := 16.0
const BRAKE_TIME := 0.5
const CHARGE_DAMAGE := 65.0
const CHARGE_PUSH := 14.0
const SIDE_PUSH := 0.6
const CHARGE_HIT_REACH := 0.6
const PLAYER_RADIUS := 0.35
const WALL_HIT_DOT := -0.5 # batida de frente: a normal olha contra a direção da investida
const DAZE_TIME := 2.0
const CLAW_HEIGHT := 1.5 # altura em que se confere se há parede no meio: passa por cima dos obstáculos baixos
const RISE_SLIDE_SPEED := 9.0 # quem está em cima do buraco é jogado para fora mais rápido do que corre

const PUNCH_RANGE := 2.2
const PUNCH_DAMAGE := 20.0
const PUNCH_PUSH := 7.0
const PUNCH_COOLDOWN := 1.5 # conta depois que o soco acaba

const HURT_TIME := 0.7
const RISE_DEPTH := 2.9
const RISE_TIME := 2.0
const DEATH_LIE_TIME := 5.0
const SINK_TIME := 3.0
const CAPSULE_RADIUS := 0.7
const CAPSULE_HEIGHT := 2.4
const PAIN_CHANCE := 0.3
const PAIN_COOLDOWN := 1.2

## Medidos nas animações dele (metros por segundo do pé apoiado, na escala de 2,7 m).
const WALK_ANIM_SPEED := 2.45
const RUN_ANIM_SPEED := 5.1
const ROAR_WARN_FROM := 1.4 # o trecho do rugido em que ele mais abre os braços
const ROAR_WARN_TO := 3.4
const PUNCH_HIT_TIME := 0.65 # quando a garra passa à frente (1,3 s da animação)
const PUNCH_ANIM_SCALE := 2.0
const HURT_ANIM_SCALE := 2.0

var main: Node
var target: Player
var hp := MAX_HP
var state := "rise"
var charge_cd := 0.0
var punch_cd := 0.0
var model: Node3D
var anim: AnimationPlayer

var _path: ChasePath
var _t := 0.0 # tempo no estado atual (na subida, continua contando até o fim do rugido)
var _cur := ""
var _dir := Vector3.FORWARD # direção travada da investida
var _charged := 0.0
var _charge_hit := false
var _punch_hit := false
var _pain_cd := 0.0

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

func setup(p_main: Node, p_target: Player) -> void:
	main = p_main
	target = p_target
	charge_cd = randf_range(CHARGE_COOLDOWN_MIN, CHARGE_COOLDOWN_MAX)

func _ready() -> void:
	add_to_group("bosses") # nunca em "zombies": não conta como infectado
	_path = ChasePath.attach(self)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0 # só leva tiro depois de sair do chão
	collision_mask = 1 | 2
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = CAPSULE_HEIGHT / 2.0
	add_child(shape)
	model = AbominacaoLook.build()
	model.rotation.y = PI
	model.position.y = -RISE_DEPTH
	add_child(model)
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_play("Roar", 0.0)

## Fim da subida (os testes também chamam, para pular direto para a luta).
func start_walking() -> void:
	model.position.y = 0.0
	collision_layer = 4
	_set_state("walk")

func is_dazed() -> bool:
	return state == "dazed"

## Morto e ainda caindo: a loja espera ele chegar ao chão.
func is_falling() -> bool:
	return state == "dead" and _t < _length("Death")

# ---------------- dano ----------------

## Bala. `_knock` vem da arma e é ignorado: ele não sai do lugar nem cambaleia com tiro.
func take_damage(amount: float, dir: Vector3, at: Vector3, _knock := 0.0) -> void:
	if state == "rise" or state == "dead":
		return
	hp -= amount * damage_factor(false, is_dazed())
	main.fx.blood_hit(at, dir, 8)
	main.sfx.play("hit", -10.0, 0.15)
	if hp <= 0.0:
		_die(dir)
	elif _pain_cd <= 0.0 and randf() < PAIN_CHANCE:
		_pain_cd = PAIN_COOLDOWN
		main.sfx.play_at("boss_pain", global_position, -4.0)

## Granada: vale 4 vezes, faz tremer quem está andando e nunca corta ao meio nem empurra.
func explode_damage(amount: float, push: Vector3) -> void:
	if state == "rise" or state == "dead":
		return
	hp -= amount * damage_factor(true, is_dazed())
	main.fx.blood_hit(global_position + Vector3(0, 1.5, 0), push.normalized(), 20)
	if hp <= 0.0:
		_die(push.normalized())
	elif state == "walk" or state == "run":
		_set_state("hurt")
		_play("HitReact", 0.08, HURT_ANIM_SCALE)
		main.sfx.play_at("boss_pain", global_position, -2.0)

func _die(dir: Vector3) -> void:
	_set_state("dead")
	collision_layer = 0
	collision_mask = 0
	remove_from_group("bosses")
	_play("Death", 0.15)
	main.fx.blood_decal(global_position + dir * 0.8, 3.0)
	main.sfx.play_at("boss_death", global_position, 0.0)
	killed.emit(self)

# ---------------- comportamento ----------------

func _physics_process(delta: float) -> void:
	_t += delta
	_pain_cd = maxf(0.0, _pain_cd - delta)
	if state == "dead":
		_tick_dead(delta)
		return
	if target == null or not is_instance_valid(target):
		return
	if target.dead and state != "rise":
		_tick_idle()
		return
	match state:
		"rise": _tick_rise(delta)
		"arrive": _tick_arrive(delta)
		"walk", "run": _tick_chase(delta)
		"warn": _tick_warn(delta)
		"charge": _tick_charge()
		"brake": _tick_brake()
		"dazed": _tick_timed(DAZE_TIME)
		"punch": _tick_punch(delta)
		"hurt": _tick_timed(HURT_TIME)
		"idle": _set_state("walk") # o soldado voltou (só acontece em teste)

func _tick_rise(delta: float) -> void:
	model.position.y = minf(0.0, model.position.y + delta * RISE_DEPTH / RISE_TIME)
	_face(_to_target(), delta, 4.0)
	_throw_soldier_off(delta)
	if model.position.y >= 0.0:
		collision_layer = 4
		state = "arrive" # sem zerar _t: o rugido continua de onde está

## A terra joga para o lado quem estiver em cima do buraco: ele não sobe por dentro do soldado.
func _throw_soldier_off(delta: float) -> void:
	var gap := CAPSULE_RADIUS + PLAYER_RADIUS
	var to := _to_target()
	if target.dead or to.length() >= gap:
		return
	var away := to.normalized() if to.length() > 0.05 else Vector3.BACK # BACK = a parte de baixo da tela
	var edge := global_position + away * gap
	edge.y = target.global_position.y
	target.global_position = target.global_position.move_toward(edge, RISE_SLIDE_SPEED * delta)

func _tick_arrive(delta: float) -> void:
	_face(_to_target(), delta, 4.0)
	if _t >= _length("Roar"):
		_set_state("walk")

func _tick_chase(delta: float) -> void:
	charge_cd = maxf(0.0, charge_cd - delta)
	punch_cd = maxf(0.0, punch_cd - delta)
	var to := _to_target()
	var dist := to.length()
	var visible := BossScreen.on_screen(main.cam, global_position + Vector3(0, BossScreen.CHEST_HEIGHT, 0))
	var near := dist < PUNCH_RANGE * 2.0 and _clear_line()
	if near and dist < PUNCH_RANGE and punch_cd <= 0.0:
		_start_punch()
		return
	if wants_charge(dist, visible, charge_cd):
		_start_warn()
		return
	state = "run" if keeps_running(state == "run", dist, visible) else "walk"
	var dir := _path.direction(main, target.global_position, delta)
	var speed := RUN_SPEED if state == "run" else WALK_SPEED
	if near and dist < PUNCH_RANGE * 0.6:
		speed = 0.0 # já está encostado: não fica empurrando o soldado
	velocity = dir * speed
	move_and_slide()
	global_position.y = 0.0
	_face(to if near else dir, delta, 6.0) # atrás da parede ele olha para onde anda
	if speed == 0.0:
		_play("Idle", 0.25)
	elif state == "run":
		_play("Run", 0.2, speed / RUN_ANIM_SPEED)
	else:
		_play("Walk", 0.25, speed / WALK_ANIM_SPEED)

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

func _start_punch() -> void:
	_set_state("punch")
	_punch_hit = false
	velocity = Vector3.ZERO
	_play("Swipe", 0.12, PUNCH_ANIM_SCALE)
	main.sfx.play_at("whoosh", global_position, -6.0)

func _tick_punch(delta: float) -> void:
	var to := _to_target()
	if not _punch_hit:
		_face(to, delta, 6.0)
		if _t >= PUNCH_HIT_TIME:
			_punch_hit = true
			if to.length() < PUNCH_RANGE + 0.5 and _clear_line():
				target.take_damage(PUNCH_DAMAGE)
				target.push(to.normalized() * PUNCH_PUSH)
				main.sfx.play_at("boss_hit", global_position, -5.0)
				main.shake(0.3)
	if _t >= _length("Swipe") / PUNCH_ANIM_SCALE:
		punch_cd = PUNCH_COOLDOWN
		_set_state("walk")

func _tick_idle() -> void:
	if state != "idle":
		_set_state("idle")
		velocity = Vector3.ZERO
		collision_mask = 1 | 2
		_play("Idle", 0.3)

func _tick_dead(delta: float) -> void:
	var down := _length("Death") + DEATH_LIE_TIME
	if _t > down:
		model.position.y -= delta * RISE_DEPTH / SINK_TIME
	if _t >= down + SINK_TIME:
		queue_free()

# ---------------- apoio ----------------

## Nada alto entre ele e o soldado (muro, carro, barreira): sem isso a garra atravessava o concreto.
func _clear_line() -> bool:
	var lift := Vector3(0, CLAW_HEIGHT, 0)
	var query := PhysicsRayQueryParameters3D.create(global_position + lift, target.global_position + lift, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _set_state(next: String) -> void:
	state = next
	_t = 0.0

func _to_target() -> Vector3:
	var to := target.global_position - global_position
	to.y = 0.0
	return to

func _face(to: Vector3, delta: float, rate: float) -> void:
	if to.length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * rate))

func _length(n: String) -> float:
	return anim.get_animation(AbominacaoLook.anim_name(n)).length

## Toca a animação `n` (a mesma de antes só muda a velocidade), a partir de `from` segundos.
func _play(n: String, blend := 0.2, speed := 1.0, from := 0.0) -> void:
	anim.speed_scale = speed
	if _cur == n:
		return
	_cur = n
	anim.play(AbominacaoLook.anim_name(n), blend)
	if from > 0.0:
		anim.seek(from)
