class_name Zombie
extends CharacterBody3D
## Zumbi: sai do chão, persegue o jogador, ataca e morre.
## O estourador (`burster`) não soca: perto do soldado incha ("swell") e estoura; morto, incha num instante
## ("pop") e estoura do mesmo jeito.

signal killed(z: Zombie)

const BODY_RADIUS := 0.38
const MAX_CRAWLERS := 6 # no máximo tantas metades rastejando ao mesmo tempo
const CRAWL_TIME := 3.0 # quanto tempo a metade rasteja
const CRAWL_SPEED := 0.6 # m/s
const CRAWL_TUNNEL_MARGIN := 0.2 # a metade rastejando não passa para cima da boca de um túnel: para a esta folga da beira
const CRAWL_HEAD_REACH := 0.7 # numa peça ela para com a cabeça do lado de fora (as mãos ainda agarram a beira)
const CRAWL_BODY_REACH := 1.3 # o corpo deitado vai até tanto à frente do quadril (cabeça ~0,6 m, mãos até ~1,3 m)
const CRAWL_SINK_TIME := 1.5 # depois de parar, afunda no chão e some
const DEATH_POOL_TIME := 3.5 # s para a poça debaixo do corpo terminar de crescer
const CRAWL_BLOOD_HEIGHT := 0.9 # altura do jato de sangue na cintura
const RISE_DEPTH := 1.9 # começa tanto abaixo do chão e sobe
const RUN_ANIM_SPEED := 3.0 # velocidade (m/s) em que a animação de correr não escorrega os pés, no zumbi de referência; o _stride corrige para cada modelo
const WALK_ANIM_SPEED := 1.1 # idem para a de andar
const PUNCH_ANIM_SPEED := 2.0 # o soco do Mixamo é longo; acelera para o golpe cair em ~0,35 s
const ATTACK_RANGE := 1.35
const ATTACK_DAMAGE := 12.0
const LUNGE_SPEED := 3.5 # enquanto levanta o braço ele dá um passo à frente: quem só anda para trás ainda leva o golpe
const LUNGE_TIME := 0.35 # até a hora do golpe
const SHADOW_MARGIN_MIN := 2.0 # folga mínima, em volta do corpo, para o zumbi contar como na tela

const MAX_BURSTERS := 4 # estouradores vivos ao mesmo tempo
const BURSTER_SPEED := 0.85 # da velocidade de quem anda
const BURSTER_HP := 1.3 # da vida da fase
const SWELL_RANGE := 2.3 # a esta distância ele para e incha
const SWELL_TIME := 1.1 # o aviso: inchando
const POP_TIME := 0.25 # morto, incha nisto antes de estourar
const BURSTING_GROUP := "bursting" # já morreu e ainda vai estourar
const SELF_BURST := "self" # `last_hit_by` de quem se estourou sozinho: conta para a fase, não para as MORTES
const BELLY := Vector3(0.0, 1.03, 0.02) # meio da barriga no modelo parado
const BELLY_BONE := "Spine"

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
var _wind := Vector3.ZERO # vento da hélice (velocidade em m/s): entra uma vez no próximo quadro e zera
var last_hit_by := "" # quem deu o último dano ("" = soldado, granada...); o sinal killed já sai com o valor certo
var _cur := ""
var _stride := 1.0 # passada do modelo em relação ao de referência (ZombieLook.stride)
var _groan_t := 0.0
var _hurt_cd := 0.0
var _path: ChasePath
var _lift: ZombieHeadRaise
var _shadowless := false
var _fire_dps := 0.0
var _fire_hold := 0.0 # ainda dentro da poça: queima com força inteira
var _fire_after := 0.0 # saiu: continua queimando com metade
var burster := false
var swell := 0.0 # 0 a 1: quanto a barriga está inchada
var _swell_from := 0.0
var _beat := 0.0 # fase do pulso verde
var _skin: MeshInstance3D # só no estourador
var _skeleton: Skeleton3D
var _belly_bone := -1
var _belly_offset := Vector3.ZERO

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

## Vira estourador (antes de entrar na cena): nunca corre, anda mais devagar e aguenta mais. O sorteio é dele,
## para não mexer no dos outros.
func make_burster(walk_bonus: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	burster = true
	runner = false
	speed = (rng.randf_range(1.5, 2.2) + walk_bonus) * BURSTER_SPEED
	hp *= BURSTER_HP
	look = ZombieLook.BURSTER_MODEL
	_beat = rng.randf() * TAU

func _ready() -> void:
	add_to_group("zombies")
	_path = ChasePath.attach(self)
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = BODY_RADIUS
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
	play_anim("Walk", 0.0)
	anim.speed_scale = 1.4
	_groan_t = randf_range(1.0, 6.0)
	collision_layer = 0
	_lift = model.find_child(ZombieHeadRaise.NODE_NAME, true, false) as ZombieHeadRaise
	_watch_screen()
	if burster:
		_prepare_swell()

func _prepare_swell() -> void:
	_skin = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_belly_bone = _skeleton.find_bone(BELLY_BONE)
	_belly_offset = _skeleton.get_bone_global_rest(_belly_bone).affine_inverse() * BELLY
	_show_swell(0.0)

## Pulso fraco e lento andando; inchando, cada vez mais forte e depressa.
func _show_swell(delta: float) -> void:
	_beat += delta * lerpf(2.2, 26.0, swell)
	var wave := 0.5 + 0.5 * sin(_beat)
	_skin.set_instance_shader_parameter("swell", swell)
	_skin.set_instance_shader_parameter("beat", lerpf(0.04 + 0.12 * wave, 0.1 + 0.85 * wave, swell))
	_skin.set_instance_shader_parameter("belly", _skeleton.get_bone_global_pose(_belly_bone) * _belly_offset)

## Quanto a sombra do sol mais baixo do dia se estica: um zumbi fora da tela ainda pode ter a sombra dentro dela.
static func shadow_margin() -> float:
	var lowest := 90.0
	for h: Dictionary in DayCycle.HOURS:
		lowest = minf(lowest, -(h["sun_rot"] as Vector3).x)
	return maxf(SHADOW_MARGIN_MIN, ZombieLook.TARGET_HEIGHT / tan(deg_to_rad(lowest)))

func _watch_screen() -> void:
	var reach := shadow_margin()
	var box := VisibleOnScreenNotifier3D.new()
	box.aabb = AABB(Vector3(-reach, 0.0, -reach), Vector3(reach * 2.0, ZombieLook.TARGET_HEIGHT + 0.5, reach * 2.0))
	box.screen_entered.connect(set_on_screen.bind(true))
	box.screen_exited.connect(set_on_screen.bind(false))
	add_child(box)
	# a caixa só avisa quando algo muda na tela, então quem nasce fora começa parado (sem janela ela nunca avisa)
	if DisplayServer.get_name() != "headless":
		set_on_screen(false)

## Longe da tela só a animação para: o corpo continua andando, perseguindo e atacando.
func set_on_screen(on: bool) -> void:
	anim.active = on
	if _lift != null:
		_lift.active = on

func play_anim(n: String, blend := 0.2) -> void:
	var full := ZombieLook.anim_name(n)
	if _cur != full:
		anim.play(full, blend)
		_cur = full

func _physics_process(delta: float) -> void:
	_t += delta
	var wind_v := _wind # o vento vale só neste quadro, aconteça o que acontecer
	_wind = Vector3.ZERO
	if on_fire():
		_tick_fire(delta)
	if burster:
		_show_swell(delta)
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
		"pop":
			swell = lerpf(_swell_from, 1.0, clampf(_t / POP_TIME, 0.0, 1.0))
			if _t >= POP_TIME:
				_burst()
			return
		"dead":
			if _t > 6.0:
				_drop_shadow()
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
		if state == "swell": # não volta atrás: estoura, sem contar para a fase de quem caiu
			swell = clampf(_t / SWELL_TIME, 0.0, 1.0)
			if _t >= SWELL_TIME:
				_leave_the_horde()
				_burst()
			return
		play_anim("Idle", 0.3)
		velocity = Vector3.ZERO
		return

	if state == "swell":
		_swell_up(delta, wind_v)
		return

	if burster and dist < SWELL_RANGE:
		state = "swell"
		_t = 0.0
		play_anim("Idle", 0.15)
		anim.speed_scale = 1.0
		if main.sfx.has_sound("burster_swell"): # a gravação ainda vai chegar
			main.sfx.play_at("burster_swell", global_position, 0.0)
		return

	if state == "attack":
		_t_attack(delta, dist)
		velocity = _knock + wind_v
		if not runner and _t < LUNGE_TIME and not _attack_hit and dist > ATTACK_RANGE * 0.5: # os corredores, que são muitos, não avançam
			velocity += to.normalized() * LUNGE_SPEED
		_knock = _knock.move_toward(Vector3.ZERO, delta * 12.0)
		_move()
		_face_target(delta, 8.0)
		return

	if not burster and dist < ATTACK_RANGE and _attack_cd <= 0.0 and _stagger <= 0.0:
		state = "attack"
		_t = 0.0
		_attack_hit = false
		main.sfx.play_at("zombie_attack", global_position, -8.0)
		play_anim("Punch", 0.12)
		anim.speed_scale = PUNCH_ANIM_SPEED
		return

	var sp := speed * (0.25 if _stagger > 0.0 else 1.0)
	if dist < ATTACK_RANGE * 0.8:
		sp = 0.0
	velocity = dir * sp + _knock + wind_v
	_knock = _knock.move_toward(Vector3.ZERO, delta * 12.0)
	_move()
	_face_target(delta, 7.0, look_direction(to, dir, dist, ATTACK_RANGE))
	if _stagger > 0.0:
		play_anim("HitReact", 0.08)
		anim.speed_scale = 1.6
	elif runner:
		play_anim("Run", 0.2)
		anim.speed_scale = speed / (RUN_ANIM_SPEED * _stride)
	else:
		play_anim("Walk", 0.2)
		anim.speed_scale = speed / (WALK_ANIM_SPEED * _stride)

## Parado, inchando: não volta atrás. Ao fim, estoura sozinho.
func _swell_up(delta: float, wind_v: Vector3) -> void:
	swell = clampf(_t / SWELL_TIME, 0.0, 1.0)
	velocity = _knock + wind_v
	_knock = _knock.move_toward(Vector3.ZERO, delta * 12.0)
	_move()
	_face_target(delta, 6.0)
	if _t >= SWELL_TIME:
		last_hit_by = SELF_BURST
		_leave_the_horde()
		killed.emit(self)
		_burst()

## Já vai estourar: não é mais alvo nem bloqueia ninguém.
func _leave_the_horde() -> void:
	state = "pop"
	_t = 0.0
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	remove_from_group("zombies")
	add_to_group(BURSTING_GROUP)

func _burst() -> void:
	remove_from_group(BURSTING_GROUP)
	main.spore_burst(global_position)
	queue_free()

## Está fora de combate: morto, rastejando ou já estourando.
func _down() -> bool:
	return state == "dead" or state == "crawl" or state == "pop"

## Direção em que o zumbi anda: reta até o soldado, contornando obstáculo no meio (ChasePath).
func chase_direction(goal: Vector3) -> Vector3:
	return _path.direction(main, goal, get_physics_process_delta_time())

func _t_attack(_delta: float, dist: float) -> void:
	if not _attack_hit and _t >= LUNGE_TIME:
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

func take_damage(amount: float, dir: Vector3, at: Vector3, knock := 1.6, source := "") -> void:
	if _down():
		return
	last_hit_by = source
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
	if _down():
		return
	last_hit_by = ""
	hp -= amount
	_knock += push
	main.fx.blood_hit(global_position + Vector3(0, 1.0, 0), push.normalized(), 16)
	if hp <= 0.0:
		_die(push.normalized(), true)
	else:
		_stagger = 0.6

## Pegou fogo (ou continua na poça): vale a força maior, sem somar.
func catch_fire(dps: float, hold: float, after: float) -> void:
	if _down():
		return
	_fire_dps = maxf(dps, _fire_dps if on_fire() else 0.0)
	_fire_hold = hold
	_fire_after = after

func on_fire() -> bool:
	return not _down() and (_fire_hold > 0.0 or _fire_after > 0.0)

## Fogo: tira vida sem sangue, empurrão nem tropeço, e o corpo cai inteiro.
func burn_damage(amount: float) -> void:
	if _down():
		return
	last_hit_by = ""
	hp -= amount
	if hp <= 0.0:
		die_whole(-global_basis.z)

func _tick_fire(delta: float) -> void:
	if _fire_hold > 0.0:
		_fire_hold -= delta
		burn_damage(_fire_dps * delta)
	else:
		_fire_after -= delta
		burn_damage(_fire_dps * 0.5 * delta)

## Vento da hélice: velocidade (m/s) que entra uma vez no próximo quadro de física, só no chão.
## Quem quer vento chama todo quadro. Morto ou saindo do chão não pega.
func wind(v: Vector3) -> void:
	if _down() or state == "rise":
		return
	_wind += Vector3(v.x, 0.0, v.z)

## Morre inteiro (não pela granada): os corpos que a bomba joga longe.
func die_whole(dir: Vector3) -> void:
	_die(dir, false)

func _die(dir: Vector3, by_grenade: bool) -> void:
	if burster: # morto de qualquer jeito, incha num instante e estoura: sem queda nem metade rastejando
		_swell_from = swell
		_leave_the_horde()
		main.sfx.play_at("zombie_death", global_position, -4.0)
		killed.emit(self)
		return
	state = "dead"
	_t = 0.0
	collision_layer = 0
	collision_mask = 0
	remove_from_group("zombies")
	main.sfx.play_at("zombie_death", global_position, -4.0)
	if by_grenade and get_tree().get_nodes_in_group("crawlers").size() < MAX_CRAWLERS and not _body_over_tunnel(global_position, 0.0):
		main.fx.blood_decal(global_position + dir * 0.6, randf_range(1.4, 2.2))
		# a explosão leva as pernas: a metade de cima rasteja uns segundos e some
		state = "crawl"
		add_to_group("crawlers")
		play_anim("CrawlHalf", 0.1)
		anim.speed_scale = 1.0
		main.fx.blood_hit(global_position + Vector3(0, CRAWL_BLOOD_HEIGHT, 0), dir, 20)
	else:
		main.fx.blood_pool(global_transform * ZombieLook.TORSO, randf_range(1.4, 2.2), DEATH_POOL_TIME) # debaixo do corpo
		play_anim("Death", 0.1)
		anim.speed_scale = 1.0
		ZombieEyeBeam.set_on(model, false)
	killed.emit(self)

## A horda espremida numa quina empurra um corpo através do muro, e lá fora ele fica preso para sempre: quem está
## dentro da arena não passa da face do muro.
func _move() -> void:
	var limit := ArenaLayout.HALF_SIZE - BODY_RADIUS
	var inside := maxf(absf(global_position.x), absf(global_position.z)) < ArenaLayout.HALF_SIZE
	move_and_slide()
	global_position.y = 0.0
	if inside:
		global_position.x = clampf(global_position.x, -limit, limit)
		global_position.z = clampf(global_position.z, -limit, limit)

## O corpo deitado (quadril, cabeça, mãos) vai até CRAWL_BODY_REACH à frente do quadril, na direção do soldado: algum desses pontos
## em cima de uma boca de túnel enfiaria o tronco na mureta e os braços por cima do poço.
func _body_over_tunnel(hip: Vector3, margin: float) -> bool:
	var front := Vector3.ZERO
	if target != null and is_instance_valid(target):
		front = target.global_position - hip
		front.y = 0.0
		front = front.normalized()
	for k in [0.0, 0.5, 1.0]:
		if ArenaLayout.in_any_tunnel(hip + front * (CRAWL_BODY_REACH * float(k)), margin):
			return true
	return false

## Corpo entrando no chão: a sombra dele já não se vê, então as malhas param de desenhá-la.
func _drop_shadow() -> void:
	if _shadowless:
		return
	_shadowless = true
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Do quadril à cabeça, na direção em que rasteja: quem começa rente a uma peça e vai para o lado aberto segue andando.
func _head_in_piece(hip: Vector3, front: Vector3) -> bool:
	return ArenaLayout.is_blocked(hip + front * CRAWL_HEAD_REACH, 0.0) or ArenaLayout.is_blocked(hip + front * CRAWL_HEAD_REACH * 0.5, 0.0)

## Metade rastejando: anda reto para o soldado, sem navegação nem colisão; depois afunda e some.
func _crawl(delta: float) -> void:
	if _t < CRAWL_TIME:
		if target != null and is_instance_valid(target):
			var to := target.global_position - global_position
			to.y = 0.0
			if to.length() > 0.05:
				var step := to.normalized() * CRAWL_SPEED * delta
				var next := global_position + step
				# na beira de uma boca ou de uma peça ela para (nas bocas o corpo todo; nas peças, até a cabeça)
				if not _body_over_tunnel(next, CRAWL_TUNNEL_MARGIN) and not _head_in_piece(next, to.normalized()):
					global_position += step
				_face_target(delta, 6.0)
		global_position.y = 0.0
	elif _t < CRAWL_TIME + CRAWL_SINK_TIME:
		ZombieEyeBeam.set_on(model, false)
		_drop_shadow()
		model.position.y -= delta * (RISE_DEPTH / CRAWL_SINK_TIME)
	else:
		queue_free()
