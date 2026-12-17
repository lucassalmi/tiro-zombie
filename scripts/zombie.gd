class_name Zombie
extends CharacterBody3D
## Zumbi: sai do chão, persegue o jogador, ataca e morre.

signal killed(z: Zombie)

const MAX_CRAWLERS := 6 # no máximo tantas metades rastejando ao mesmo tempo
const CRAWL_TIME := 3.0 # quanto tempo a metade rasteja
const CRAWL_SPEED := 0.6 # m/s
const CRAWL_SINK_TIME := 1.5 # depois de parar, afunda no chão e some
const CRAWL_BLOOD_HEIGHT := 0.9 # altura do jato de sangue na cintura
const RISE_DEPTH := 1.9 # começa tanto abaixo do chão e sobe
const RUN_ANIM_SPEED := 3.0 # velocidade (m/s) em que a animação de correr não escorrega os pés, no zumbi de referência; o _stride corrige para cada modelo
const WALK_ANIM_SPEED := 1.1 # idem para a de andar
const PUNCH_ANIM_SPEED := 2.0 # o soco do Mixamo é longo; acelera para o golpe cair em ~0,35 s
const ATTACK_RANGE := 1.35
const ATTACK_DAMAGE := 12.0
const REPATH_INTERVAL := 0.3 # de quanto em quanto tempo refaz o caminho (cada zumbi começa com um atraso diferente)
const STRAIGHT_PATH_POINTS := 2 # caminho com até 2 pontos = reto até o soldado

var main: Node
var target: Player
var hp := 100.0
var speed := 2.0
var runner := false
var look := "" # modelo do zumbi (o magro é quem corre)
var state := "rise"

var model: Node3D
var anim: AnimationPlayer
var _t := 0.0
var _attack_cd := 0.0
var _attack_hit := false
var _stagger := 0.0
var _knock := Vector3.ZERO
var _cur := ""
var _stride := 1.0 # passada do modelo em relação ao de referência (ZombieLook.stride)
var _groan_t := 0.0
var _hurt_cd := 0.0
var _agent: NavigationAgent3D
var _repath_t := 0.0

## Dificuldade em número (testes e ferramentas); o jogo usa setup_phase com a linha da fase.
func setup(p_main: Node, p_target: Player, difficulty: float) -> void:
	setup_phase(p_main, p_target, {
		"runner": clampf(0.35 + difficulty * 0.02, 0.35, 0.8),
		"run_bonus": minf(difficulty * 0.02, 0.6),
		"walk_bonus": minf(difficulty * 0.015, 0.5),
		"hp": 100.0 + minf(difficulty * 1.5, 60.0),
	})

## Nasce com a força da fase (chaves de Phases.TABLE). A ordem dos sorteios não muda.
func setup_phase(p_main: Node, p_target: Player, stats: Dictionary) -> void:
	main = p_main
	target = p_target
	runner = randf() < stats["runner"]
	if runner:
		speed = randf_range(3.3, 4.3) + stats["run_bonus"]
	else:
		speed = randf_range(1.5, 2.2) + stats["walk_bonus"]
	hp = stats["hp"]
	_pick_look()

## O modelo vem de um sorteador próprio, para não mexer no sorteio de runner/speed/hp.
func _pick_look() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	look = ZombieLook.pick_model(runner, rng)

func _ready() -> void:
	add_to_group("zombies")
	_agent = NavigationAgent3D.new()
	_agent.avoidance_enabled = false
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 0.5
	add_child(_agent)
	_repath_t = randf_range(0.0, REPATH_INTERVAL)
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.92
	add_child(shape)
	if look == "":
		_pick_look()
	model = ZombieLook.build(look)
	_stride = ZombieLook.stride(look)
	add_child(model)
	model.rotation_degrees.y = 180.0
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	# sai do chão
	state = "rise"
	model.position.y = -RISE_DEPTH
	_play("Walk", 0.0)
	anim.speed_scale = 1.4
	_groan_t = randf_range(1.0, 6.0)
	collision_layer = 0

func _play(n: String, blend := 0.2) -> void:
	var full := ZombieLook.anim_name(n)
	if _cur != full:
		anim.play(full, blend)
		_cur = full

func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		"rise":
			model.position.y = min(0.0, model.position.y + delta * 2.4)
			if model.position.y >= 0.0:
				state = "chase"
				collision_layer = 4
				ZombieEyeBeam.set_on(model, true)
			_face_target(delta, 4.0)
			return
		"crawl":
			_crawl(delta)
			return
		"dead":
			if _t > 6.0:
				model.position.y -= delta * 0.5
				if _t > 9.0:
					queue_free()
			return

	if target == null or not is_instance_valid(target):
		return

	_attack_cd -= delta
	_stagger = max(0.0, _stagger - delta)
	_hurt_cd = max(0.0, _hurt_cd - delta)
	_groan_t -= delta
	if _groan_t <= 0.0:
		_groan_t = randf_range(4.0, 10.0)
		main.sfx.play_at("groan", global_position, -14.0, 0.25)

	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := chase_direction(target.global_position)

	if target.dead:
		_play("Idle", 0.3)
		velocity = Vector3.ZERO
		return

	if state == "attack":
		_t_attack(delta, dist)
		velocity = _knock
		_knock = _knock.move_toward(Vector3.ZERO, delta * 12.0)
		move_and_slide()
		global_position.y = 0.0
		_face_target(delta, 8.0)
		return

	if dist < ATTACK_RANGE and _attack_cd <= 0.0 and _stagger <= 0.0:
		state = "attack"
		_t = 0.0
		_attack_hit = false
		main.sfx.play_at("zombie_attack", global_position, -8.0)
		_play("Punch", 0.12)
		anim.speed_scale = PUNCH_ANIM_SPEED
		return

	var sp := speed * (0.25 if _stagger > 0.0 else 1.0)
	if dist < ATTACK_RANGE * 0.8:
		sp = 0.0
	velocity = dir * sp + _knock
	_knock = _knock.move_toward(Vector3.ZERO, delta * 12.0)
	move_and_slide()
	global_position.y = 0.0
	_face_target(delta, 7.0, look_direction(to, dir, dist, ATTACK_RANGE))
	if _stagger > 0.0:
		_play("HitReact", 0.08)
		anim.speed_scale = 1.6
	elif runner:
		_play("Run", 0.2)
		anim.speed_scale = speed / (RUN_ANIM_SPEED * _stride)
	else:
		_play("Walk", 0.2)
		anim.speed_scale = speed / (WALK_ANIM_SPEED * _stride)

## Direção em que o zumbi anda. Reta até o soldado (como sempre foi); só contorna quando há obstáculo no meio.
func chase_direction(goal: Vector3) -> Vector3:
	var straight := goal - global_position
	straight.y = 0.0
	if straight.length() < 0.001:
		return Vector3.ZERO
	straight = straight.normalized()
	var arena = main.get("arena") if main != null else null
	if arena == null or arena.navigation == null or not arena.navigation.is_ready():
		return straight
	_repath_t -= get_physics_process_delta_time()
	if _repath_t <= 0.0:
		_repath_t = REPATH_INTERVAL
		_agent.target_position = goal
	var next_point := _agent.get_next_path_position() # também atualiza o caminho depois de mudar o alvo
	if _agent.get_current_navigation_path().size() <= STRAIGHT_PATH_POINTS:
		return straight
	var next := next_point - global_position
	next.y = 0.0
	if next.length() < 0.05:
		return straight
	return next.normalized()

func _t_attack(_delta: float, dist: float) -> void:
	if not _attack_hit and _t >= 0.35:
		_attack_hit = true
		if dist < ATTACK_RANGE + 0.45 and not target.dead:
			target.take_damage(ATTACK_DAMAGE)
			main.shake(0.25)
	if _t >= 0.85:
		state = "chase"
		_attack_cd = 0.35

## Para onde o zumbi olha: para onde anda (assim, ao contornar um obstáculo ele não anda de lado);
## perto do soldado ou parado, olha para o soldado.
static func look_direction(to_target: Vector3, move_dir: Vector3, dist: float, attack_range: float) -> Vector3:
	if dist < attack_range or move_dir.length() < 0.001:
		return to_target
	return move_dir

func _face_target(delta: float, rate: float, look_dir := Vector3.ZERO) -> void:
	if target == null:
		return
	var to := look_dir
	if to == Vector3.ZERO:
		to = target.global_position - global_position
	to.y = 0.0
	if to.length() < 0.05:
		return
	var yaw := atan2(-to.x, -to.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-delta * rate))

func take_damage(amount: float, dir: Vector3, at: Vector3, knock := 1.6) -> void:
	if state == "dead" or state == "crawl":
		return
	hp -= amount
	main.fx.blood_hit(at, dir, 10)
	main.sfx.play("hit", -12.0)
	_knock += dir * knock
	if randf() < 0.45:
		_stagger = 0.22
	if hp <= 0.0:
		_die(dir, false)
	elif _hurt_cd <= 0.0 and randf() < 0.3:
		_hurt_cd = 0.5
		main.sfx.play_at("zombie_hurt", global_position, -8.0)

func explode_damage(amount: float, push: Vector3) -> void:
	if state == "dead" or state == "crawl":
		return
	hp -= amount
	_knock += push
	main.fx.blood_hit(global_position + Vector3(0, 1.0, 0), push.normalized(), 16)
	if hp <= 0.0:
		_die(push.normalized(), true)
	else:
		_stagger = 0.6

func _die(dir: Vector3, by_grenade: bool) -> void:
	state = "dead"
	_t = 0.0
	collision_layer = 0
	collision_mask = 0
	remove_from_group("zombies")
	main.fx.blood_decal(global_position + dir * 0.6, randf_range(1.4, 2.2))
	main.sfx.play_at("zombie_death", global_position, -4.0)
	if by_grenade and get_tree().get_nodes_in_group("crawlers").size() < MAX_CRAWLERS:
		# a explosão leva as pernas: a metade de cima rasteja uns segundos e some
		state = "crawl"
		add_to_group("crawlers")
		_play("CrawlHalf", 0.1)
		anim.speed_scale = 1.0
		main.fx.blood_hit(global_position + Vector3(0, CRAWL_BLOOD_HEIGHT, 0), dir, 20)
	else:
		_play("Death", 0.1)
		anim.speed_scale = 1.0
		ZombieEyeBeam.set_on(model, false)
	killed.emit(self)

## Metade rastejando: anda reto para o soldado, sem navegação nem colisão; depois afunda e some.
func _crawl(delta: float) -> void:
	if _t < CRAWL_TIME:
		if target != null and is_instance_valid(target):
			var to := target.global_position - global_position
			to.y = 0.0
			if to.length() > 0.05:
				global_position += to.normalized() * CRAWL_SPEED * delta
				_face_target(delta, 6.0)
		global_position.y = 0.0
	elif _t < CRAWL_TIME + CRAWL_SINK_TIME:
		ZombieEyeBeam.set_on(model, false)
		model.position.y -= delta * (RISE_DEPTH / CRAWL_SINK_TIME)
	else:
		queue_free()
