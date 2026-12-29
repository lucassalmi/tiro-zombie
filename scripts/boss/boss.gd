class_name Boss
extends CharacterBody3D
## O que os bosses têm em comum: sair do chão, levar tiro e granada, morrer uma vez só, ficar caído e afundar,
## o som de dor, o tapa e o andar contornando obstáculos. Cada boss ensina o resto (`_tick_alive` e os ganchos)
## e entrega os próprios números num cartão (`BossSpec`) montado no `_init`.

signal killed(boss: Boss)

const BOSS_LAYER := 4
const GROUP := "bosses" # nunca em "zombies": não conta como infectado
const GRENADE_FACTOR := 4.0
const RISE_TIME := 2.0
const DEATH_LIE_TIME := 5.0
const SINK_TIME := 3.0
const PAIN_CHANCE := 0.3
const PAIN_COOLDOWN := 1.2
const PUNCH_RANGE := 2.2
const PUNCH_DAMAGE := 34.0 # 3 golpes derrubam; golpe + investida (65) deixam 1 de vida
const PUNCH_PUSH := 7.0
const PUNCH_COOLDOWN := 1.5 # conta depois que o tapa acaba
const PUNCH_LUNGE_SPEED := 6.0 # levantando a garra ele avança: quem só anda para trás ainda leva o tapa, quem corre com Shift escapa
const RISE_ANIM := "Roar" # a animação enquanto sobe (e o grito de chegada continua depois)
const PLAYER_RADIUS := 0.35
const CLAW_HEIGHT := 1.5 # altura em que se confere se há parede no meio: passa por cima dos obstáculos baixos
const RISE_SLIDE_SPEED := 9.0 # quem está em cima do buraco é jogado para fora mais rápido do que corre
const CHASE_BLEND := {"Walk": 0.25, "Run": 0.2} # a mistura ao trocar para a animação de andar

var spec: BossSpec
var main: Node
var target: Player
var state := "rise"
var hp := 0.0
var punch_cd := 0.0
var model: Node3D
var anim: AnimationPlayer

var _path: ChasePath
var _t := 0.0 # tempo no estado atual (na subida, continua contando até o fim do grito)
var _cur := ""
var _pain_cd := 0.0
var _punch_hit := false
var _punch_hit_time := 0.0
var _punch_length := 0.0

func setup(p_main: Node, p_target: Player) -> void:
	main = p_main
	target = p_target

func _ready() -> void:
	add_to_group(GROUP)
	_path = ChasePath.attach(self)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0 # só leva tiro depois de sair do chão
	collision_mask = 1 | 2
	var capsule := CapsuleShape3D.new()
	capsule.radius = spec.capsule_radius
	capsule.height = spec.capsule_height
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = spec.capsule_height / 2.0
	add_child(shape)
	model = _build_look()
	model.rotation.y = PI
	model.position.y = -spec.rise_depth
	add_child(model)
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_play(RISE_ANIM, 0.0)

## O que cada boss troca ---------------------------------------------------

func _build_look() -> Node3D:
	return null

## O nome completo da animação na biblioteca do modelo.
func _anim(n: String) -> String:
	return n

## Os estados próprios dele, depois do grito de chegada.
func _tick_alive(_delta: float) -> void:
	pass

func _damage_factor(by_grenade: bool) -> float:
	return GRENADE_FACTOR if by_grenade else 1.0

## A reação à granada (e o som de dor dela), quando não morreu.
func _on_grenade_hit() -> void:
	pass

## Fim da subida: por padrão, ele chega rugindo.
func _on_risen() -> void:
	state = "arrive" # sem zerar _t: o grito continua de onde está

func _on_death() -> void:
	pass

## Toca o tapa e devolve (quando o golpe pega, quanto o tapa dura), em segundos.
func _play_punch() -> Vector2:
	return Vector2.ZERO

## Começou a andar sem passar pela subida (os testes e o atalho de fotos chamam): o que o boss prepara para a luta.
func _enter_walk() -> void:
	pass

## Fim da subida (os testes também chamam, para pular direto para a luta).
func start_walking() -> void:
	model.position.y = 0.0
	collision_layer = BOSS_LAYER
	_set_state("walk")
	_enter_walk()

func is_dead() -> bool:
	return state == "dead"

## Morto e ainda caindo: a loja espera ele chegar ao chão.
func is_falling() -> bool:
	return state == "dead" and _t < _length("Death")

func on_screen() -> bool:
	return BossScreen.on_screen(main.cam, global_position + Vector3(0, BossScreen.chest_height(spec.height), 0))

func soldier_distance() -> float:
	return _to_target().length()

# ---------------- dano ----------------

## Bala. `_knock` vem da arma e é ignorado: ele não sai do lugar nem cambaleia com tiro.
func take_damage(amount: float, dir: Vector3, at: Vector3, _knock := 0.0) -> void:
	if state == "rise" or state == "dead":
		return
	hp -= amount * _damage_factor(false)
	main.fx.blood_hit(at, dir, 8)
	main.sfx.play("hit", -10.0, 0.15)
	if hp <= 0.0:
		_die(dir)
	elif _pain_cd <= 0.0 and randf() < PAIN_CHANCE:
		_pain_cd = PAIN_COOLDOWN
		main.sfx.play_at(spec.pain_sound, global_position, -4.0)

## Explosão: a granada vale 4 vezes e nunca corta ao meio nem empurra. A mina (`interrupt` falso) não o para.
func explode_damage(amount: float, push: Vector3, interrupt := true) -> void:
	if state == "rise" or state == "dead":
		return
	hp -= amount * _damage_factor(true)
	main.fx.blood_hit(global_position + Vector3(0, 1.5, 0), push.normalized(), 20)
	if hp <= 0.0:
		_die(push.normalized())
	elif interrupt:
		_on_grenade_hit()

## Fogo no chão: tira vida sem sangue, sem som de dor e sem interromper.
func burn_damage(amount: float) -> void:
	if state == "rise" or state == "dead":
		return
	hp -= amount
	if hp <= 0.0:
		_die(-global_basis.z)

func _die(dir: Vector3) -> void:
	_set_state("dead")
	collision_layer = 0
	collision_mask = 0
	remove_from_group(GROUP)
	_play("Death", 0.15)
	main.fx.blood_pool(global_transform * spec.lie_at, 3.0, Zombie.DEATH_POOL_TIME)
	main.sfx.play_at(spec.death_sound, global_position, 0.0)
	killed.emit(self)
	_on_death()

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
		"punch": _tick_punch(delta)
		"idle": _set_state("walk") # o soldado voltou (só acontece em teste)
		_: _tick_alive(delta)

func _tick_rise(delta: float) -> void:
	model.position.y = minf(0.0, model.position.y + delta * spec.rise_depth / RISE_TIME)
	_face(_to_target(), delta, 4.0)
	_throw_soldier_off(delta)
	if model.position.y >= 0.0:
		collision_layer = BOSS_LAYER
		_on_risen()

## A terra joga para o lado quem estiver em cima do buraco: ele não sobe por dentro do soldado.
func _throw_soldier_off(delta: float) -> void:
	var gap := spec.capsule_radius + PLAYER_RADIUS
	var to := _to_target()
	if target.dead or to.length() >= gap:
		return
	var away := to.normalized() if to.length() > 0.05 else Vector3.BACK # BACK = a parte de baixo da tela
	var edge := global_position + away * gap
	edge.y = target.global_position.y
	target.global_position = target.global_position.move_toward(edge, RISE_SLIDE_SPEED * delta)

func _tick_idle() -> void:
	if state != "idle":
		_set_state("idle")
		velocity = Vector3.ZERO
		collision_mask = 1 | 2
		_play("Idle", 0.3)

func _tick_dead(delta: float) -> void:
	var down := _length("Death") + DEATH_LIE_TIME
	if _t > down:
		model.position.y -= delta * spec.rise_depth / SINK_TIME
	if _t >= down + SINK_TIME:
		queue_free()

# ---------------- tapa ----------------

## A espera do tapa só corre nos estados em que o boss anda atrás do soldado: quem chama é o `_tick_alive` dele.
func _cool_down(delta: float) -> void:
	punch_cd = maxf(0.0, punch_cd - delta)

## Soldado ao alcance, sem parede no meio e a espera zerada: começa o tapa.
func _try_punch() -> bool:
	if soldier_distance() >= PUNCH_RANGE or punch_cd > 0.0 or not _clear_line():
		return false
	_set_state("punch")
	_punch_hit = false
	velocity = Vector3.ZERO
	var timing := _play_punch()
	_punch_hit_time = timing.x
	_punch_length = timing.y
	main.sfx.play_at("whoosh", global_position, -6.0)
	return true

func _tick_punch(delta: float) -> void:
	var to := _to_target()
	if not _punch_hit:
		_face(to, delta, 6.0)
		velocity = to.normalized() * PUNCH_LUNGE_SPEED if to.length() > PUNCH_RANGE * 0.6 else Vector3.ZERO
		move_and_slide()
		global_position.y = 0.0
		if _t >= _punch_hit_time:
			_punch_hit = true
			velocity = Vector3.ZERO
			if to.length() < PUNCH_RANGE + 0.5 and _clear_line():
				target.take_damage(PUNCH_DAMAGE)
				target.push(to.normalized() * PUNCH_PUSH)
				main.sfx.play_at("boss_hit", global_position, -5.0)
				main.shake(0.3)
	if _t >= _punch_length:
		punch_cd = PUNCH_COOLDOWN
		_set_state("walk")

# ---------------- andar ----------------

## Anda atrás do soldado contornando os obstáculos, olhando para onde vai (ou para ele, se está perto), e toca
## `walk_anim` na velocidade `speed / anim_speed`. Encostado no soldado, para: não fica empurrando ele.
func _chase(speed: float, anim_speed: float, delta: float, walk_anim := "Walk") -> void:
	var to := _to_target()
	var dist := to.length()
	var near := dist < PUNCH_RANGE * 2.0 and _clear_line()
	if near and dist < PUNCH_RANGE * 0.6:
		speed = 0.0
	var dir := _path.direction(main, target.global_position, delta)
	velocity = dir * speed
	move_and_slide()
	global_position.y = 0.0
	_face(to if near else dir, delta, 6.0) # atrás da parede ele olha para onde anda
	if speed == 0.0:
		_play("Idle", 0.25)
	else:
		_play(walk_anim, CHASE_BLEND.get(walk_anim, 0.25), speed / anim_speed)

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
	return anim.get_animation(_anim(n)).length

## Toca a animação `n` (a mesma de antes só muda a velocidade), a partir de `from` segundos.
func _play(n: String, blend := 0.2, speed := 1.0, from := 0.0) -> void:
	anim.speed_scale = speed
	if _cur == n:
		return
	_cur = n
	anim.play(_anim(n), blend)
	if from > 0.0:
		anim.seek(from)
