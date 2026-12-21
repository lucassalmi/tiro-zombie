class_name Zombie
extends CharacterBody3D
## Zumbi: sai do chão, persegue o jogador, ataca e morre.

signal killed(z: Zombie)

enum Kind { ZOMBIEGIRL, ROMERO, PARASITE, PUMPKINHULK, DOG }

## Altura em pé, raio de colisão e velocidades de cada ciclo de passos em m/s.
const PROFILES := {
	Kind.ZOMBIEGIRL: {
		"model": preload("res://assets/models/infectados/zombiegirl.glb"),
		"hp": 100.0, "height": 1.86, "radius": 0.36, "walk": 0.95, "run": 3.0,
	},
	Kind.ROMERO: {
		"model": preload("res://assets/models/infectados/romero.glb"),
		"hp": 100.0, "height": 1.92, "radius": 0.38, "walk": 1.1, "run": 3.5,
	},
	Kind.PARASITE: {
		"model": preload("res://assets/models/infectados/parasite.glb"),
		"hp": 200.0, "height": 2.34, "radius": 0.49, "walk": 1.3, "run": 4.0,
	},
	Kind.PUMPKINHULK: {
		"model": preload("res://assets/models/infectados/pumpkinhulk.glb"),
		"hp": 300.0, "height": 2.64, "radius": 0.58, "walk": 1.3, "run": 4.0,
	},
	Kind.DOG: {
		"model": preload("res://assets/models/infectados/dog.glb"),
		"hp": 65.0, "height": 1.14, "radius": 0.36, "walk": 0.92, "run": 5.3,
	},
}
const DOG_BODY_HEIGHT := 0.56
const RISE_TIME := 0.85
const MAX_CRAWLERS := 8 # no máximo tantas metades rastejando ao mesmo tempo
const CRAWL_TIME := 5.0 # quanto tempo a metade rasteja
const CRAWL_SPEED := 0.6 # m/s
const CRAWL_SINK_TIME := 1.5 # depois de parar, afunda no chão e some
const CRAWL_BLOOD_HEIGHT := 0.9 # altura do jato de sangue na cintura
const CRAWL_TRAIL_STEP := 0.35 # uma mancha de sangue a cada tantos metros arrastados
const CRAWL_CHANCE_SHOT := 0.22 # chance de virar rastejante ao morrer de tiro (granada é sempre)
## Tiro acima desta fração da altura é na cabeça. A cápsula de colisão vai só até 0,91 da altura,
## então a faixa da cabeça é de 0,82 a 0,91 — dá para acertar mirando alto.
const HEAD_ZONE := 0.82
## Com que força a cabeça arrancada sai voando.
const HEAD_POP := 5.0
const ATTACK_RANGE := 1.35
const ATTACK_DAMAGE := 12.0
const REPATH_INTERVAL := 0.3 # de quanto em quanto tempo refaz o caminho (cada zumbi começa com um atraso diferente)
const STRAIGHT_PATH_POINTS := 2 # caminho com até 2 pontos = reto até o soldado

var main: Node
var target: Player
var hp := 100.0
var speed := 2.0
var runner := false
var kind := Kind.ROMERO
var state := "rise"

var model: Node3D
var anim: AnimationPlayer
var _t := 0.0
var _attack_cd := 0.0
var _attack_hit := false
var _stagger := 0.0
var _knock := Vector3.ZERO
var _cur := ""
var _groan_t := 0.0
const FX_COOLDOWN := 0.05 ## sangue e som de impacto no máximo a cada 0,05 s (por causa da shotgun)
var _hurt_cd := 0.0
var _fx_cd := 0.0
var _road := false
var _last_progress := Vector3.ZERO
var _stall := 0.0
var _agent: NavigationAgent3D
var beheaded := false ## levou calibre 12 na cabeça: ela foi arrancada
var _repath_t := 0.0
var _trail_left := 0.0 # quanto falta arrastar até a próxima mancha de sangue

func setup(p_main: Node, p_target: Player, difficulty: float, p_kind: Kind = Kind.ROMERO) -> void:
	main = p_main
	target = p_target
	kind = p_kind
	hp = PROFILES[kind]["hp"] * (1.0 + minf(difficulty * 0.015, 0.6))
	runner = kind == Kind.DOG or randf() < clampf(0.35 + difficulty * 0.02, 0.35, 0.8)
	if kind == Kind.DOG:
		speed = randf_range(5.5, 6.2) + minf(difficulty * 0.02, 0.6)
	elif runner:
		speed = randf_range(3.3, 4.3) + min(difficulty * 0.02, 0.6)
	else:
		speed = randf_range(1.5, 2.2) + min(difficulty * 0.015, 0.5)

func _ready() -> void:
	add_to_group("zombies")
	_agent = NavigationAgent3D.new()
	_agent.avoidance_enabled = false
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 0.5
	add_child(_agent)
	_repath_t = randf_range(0.0, REPATH_INTERVAL)
	collision_layer = 0
	collision_mask = 1 | 2 | 4
	_road = target != null and target.shoulder != null
	if _road:
		_agent.path_height_offset = 0.38
		_agent.path_desired_distance = 0.8
		_last_progress = global_position
	else:
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	var profile: Dictionary = PROFILES[kind]
	cap.radius = profile["radius"]
	if kind == Kind.DOG:
		cap.height = 1.35
		shape.rotation.x = PI / 2.0
		shape.position.y = cap.radius if _road else DOG_BODY_HEIGHT
	else:
		cap.height = profile["height"] * 0.91
		shape.position.y = cap.height * 0.5 + (0.0 if _road else 0.04)
	shape.shape = cap
	add_child(shape)
	model = ZombieLook.build(profile["model"], profile["height"])
	add_child(model)
	model.rotation_degrees.y = 180.0
	anim = model.get_node("AnimationPlayer")
	state = "rise"
	model.position.y = -profile["height"]
	_play("Rise", 0.0)
	_groan_t = randf_range(1.0, 6.0)

func _play(n: String, blend := 0.2, rate := 1.0) -> void:
	var full := ZombieLook.anim_name(n)
	anim.speed_scale = rate
	if _cur != full:
		anim.play(full, blend)
		_cur = full

func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		"rise":
			model.position.y = -PROFILES[kind]["height"] * maxf(0.0, 1.0 - _t / RISE_TIME)
			if model.position.y >= 0.0:
				state = "chase"
				collision_layer = 4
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
	_fx_cd = max(0.0, _fx_cd - delta)
	_groan_t -= delta
	if _groan_t <= 0.0:
		_groan_t = randf_range(4.0, 10.0)
		main.sfx.play_at("groan", global_position, -14.0, 0.25)

	var to := target.global_position - global_position
	to.y = 0.0
	var dist := global_position.distance_to(target.global_position) if _road else to.length()
	var dir := chase_direction(target.global_position)

	if target.dead:
		_play("Idle", 0.3)
		velocity = Vector3.ZERO
		return

	if state == "attack":
		_t_attack(delta, dist)
		velocity = _knock
		_knock = _knock.move_toward(Vector3.ZERO, delta * 12.0)
		_move_body()
		_face_target(delta, 8.0)
		return

	var can_reach := not _road or dist >= ATTACK_RANGE or HighwayArena.clear_path(self, global_position, target.global_position)
	if dist < ATTACK_RANGE and can_reach and _attack_cd <= 0.0 and _stagger <= 0.0:
		state = "attack"
		_t = 0.0
		_attack_hit = false
		main.sfx.play_at("zombie_attack", global_position, -8.0)
		_play("Attack", 0.12)
		return

	var sp := speed * (0.25 if _stagger > 0.0 else 1.0)
	if dist < ATTACK_RANGE * 0.8 and can_reach:
		sp = 0.0
	velocity = dir * sp + _knock
	_knock = _knock.move_toward(Vector3.ZERO, delta * 12.0)
	_move_body()
	if _road:
		_check_progress(delta, dist)
	_face_target(delta, 7.0, look_direction(to, dir, dist, ATTACK_RANGE))
	if _stagger > 0.0:
		_play("HitReact", 0.08, 1.6)
	elif sp == 0.0:
		_play("Idle")
	elif runner:
		_play("Run", 0.15, speed / PROFILES[kind]["run"])
	else:
		_play("Walk", 0.2, speed / PROFILES[kind]["walk"])

func _move_body() -> void:
	if _road:
		HighwayArena.move_on_road(self)
	else:
		move_and_slide()
		global_position.y = 0.0

## Se o soldado atravessou o viaduto, um inimigo que ficou longe ou
## preso na pista inferior não deve deixar a onda esperando para sempre.
func _check_progress(delta: float, distance: float) -> void:
	if distance < 75.0 and _last_progress.distance_to(global_position) > 1.0:
		_last_progress = global_position
		_stall = 0.0
		return
	_stall += delta
	if _stall >= 7.0:
		_stall = 0.0
		_repath_t = 0.0
		var cam := target.shoulder
		if cam.is_position_in_frustum(global_position + Vector3.UP) and HighwayArena.clear_path(self, global_position, target.global_position):
			return
		var point: Vector3 = main._pick_spawn_point()
		if point.is_finite() and not cam.is_position_in_frustum(point + Vector3.UP):
			global_position = point
			_last_progress = point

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
			if _road and not HighwayArena.clear_path(self, global_position, target.global_position):
				return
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

## Leva um tiro. "gauge12" = cartucho de calibre 12: acertando a cabeça, arranca ela fora.
func take_damage(amount: float, dir: Vector3, at: Vector3, gauge12 := false) -> void:
	if state == "dead" or state == "crawl":
		return
	if gauge12 and is_head_hit(at):
		_behead(dir, at)
		return
	hp -= amount
	# a shotgun manda 9 bolinhas no mesmo quadro: sangue e som uma vez só por disparo
	if _fx_cd <= 0.0:
		_fx_cd = FX_COOLDOWN
		main.fx.blood_hit(at, dir, 10)
		main.sfx.play("hit", -12.0)
	_knock += dir * 1.6
	if randf() < 0.45:
		_stagger = 0.22
	if hp <= 0.0:
		_die(dir, false)
	elif _hurt_cd <= 0.0 and randf() < 0.3:
		_hurt_cd = 0.5
		main.sfx.play_at("zombie_hurt", global_position, -8.0)

## Verdadeiro se o ponto atingido está na altura da cabeça deste infectado.
func is_head_hit(at: Vector3) -> bool:
	return at.y - global_position.y >= PROFILES[kind]["height"] * HEAD_ZONE

## Arranca a cabeça: ela vira um pedaço solto, o pescoço jorra e o corpo cai na hora.
func _behead(dir: Vector3, at: Vector3) -> void:
	var skel := model.find_children("*", "Skeleton3D", true, false)
	var head := -1
	if not skel.is_empty():
		head = (skel[0] as Skeleton3D).find_bone(ZombieLook.HEAD_BONE)
	var piece: ArrayMesh = null
	if head >= 0:
		piece = ZombieLook.head_mesh(PROFILES[kind]["model"], model)
	if piece == null:
		# modelo sem osso de cabeça (o cachorro): o tiro vale como tiro normal
		hp -= 100.0
		main.fx.blood_hit(at, dir, 16)
		if hp <= 0.0:
			_die(dir, false)
		return
	beheaded = true
	var bone: Skeleton3D = skel[0]
	var at_head: Transform3D = bone.global_transform * bone.get_bone_global_pose(head)
	var push := (dir + Vector3.UP * 1.1).normalized() * HEAD_POP + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	HeadChunk.spawn(main.world, piece, at_head, push)
	var cut := BoneShrink.new()
	cut.bones = PackedStringArray([ZombieLook.HEAD_BONE])
	bone.add_child(cut)
	main.fx.blood_gush(at_head.origin - Vector3.UP * 0.12, dir)
	main.shake(0.22)
	hp = 0.0
	_die(dir, false)

func explode_damage(amount: float, push: Vector3) -> void:
	if state == "dead" or state == "crawl":
		return
	hp -= amount
	_knock += push
	var hit_height := DOG_BODY_HEIGHT if kind == Kind.DOG else 1.0
	main.fx.blood_hit(global_position + Vector3.UP * hit_height, push.normalized(), 16)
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
	if not beheaded and _becomes_crawler(by_grenade):
		# perdeu as pernas: a metade de cima rasteja uns segundos, deixando rastro, e some
		state = "crawl"
		add_to_group("crawlers")
		_trail_left = 0.0
		_play("CrawlHalf", 0.1)
		main.fx.blood_hit(global_position + Vector3(0, CRAWL_BLOOD_HEIGHT, 0), dir, 20)
	else:
		_play("Death", 0.1)
	killed.emit(self)

## Só humanoides rastejam, e só até MAX_CRAWLERS ao mesmo tempo.
## Granada sempre arranca as pernas; tiro, de vez em quando.
func _becomes_crawler(by_grenade: bool) -> bool:
	if kind == Kind.DOG:
		return false
	if get_tree().get_node_count_in_group("crawlers") >= MAX_CRAWLERS:
		return false
	return by_grenade or randf() < CRAWL_CHANCE_SHOT

## Metade rastejando: anda reto para o soldado, sem navegação nem colisão; depois afunda e some.
func _crawl(delta: float) -> void:
	if _t < CRAWL_TIME:
		if target != null and is_instance_valid(target):
			var to := target.global_position - global_position
			to.y = 0.0
			if to.length() > 0.05:
				var step := to.normalized() * CRAWL_SPEED * delta
				if _road:
					var hit := HighwayArena.ground_below(self, global_position + step)
					if not hit.is_empty():
						global_position = hit.position
				else:
					global_position += step
				_face_target(delta, 6.0)
				_trail_left -= step.length()
				if _trail_left <= 0.0:
					_trail_left = CRAWL_TRAIL_STEP
					main.fx.blood_trail(global_position, to.normalized())
		if not _road:
			global_position.y = 0.0
	elif _t < CRAWL_TIME + CRAWL_SINK_TIME:
		model.position.y -= delta * (PROFILES[kind]["height"] / CRAWL_SINK_TIME)
	else:
		queue_free()
