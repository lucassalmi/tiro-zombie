class_name FinalScene
extends Node3D
## O diretor da cena final: o soldado chega à porta e sobe, o atirador segura a horda e sobe também, o helicóptero decola e
## vai embora, e a cena termina em "VOCÊ FOI RESGATADO" / "VOCÊ SOBREVIVEU". É a prévia que o Lucas aprovou em 18/12, dentro do
## jogo: os números, as câmeras e a ordem das coisas são os dela. Filho de `main.world`.

# Linha do tempo, em segundos de cena (0 = o corte para a tomada 0)
const RUN_FROM := 6.8 # o soldado corre tanto até a porta
const CLIMB := 2.2 # o soldado começa a subir
const TURN_BACK := CLIMB + 2.4 # o atirador volta a olhar para fora (antes do corte)
const VOLTA := CLIMB + 3.0 # o atirador guarda a M4 e anda até a porta
const GSUB := CLIMB + 5.6 # o atirador sobe
const LIFT0 := GSUB + 9.0 # o helicóptero sobe 3 m...
const LIFT1 := GSUB + 12.0 # ...e daqui vai embora
const BOMB0 := 25.0 # corta para o bombardeio
const BOMB_LEAD := 1.4 # o bombardeio já começou faz tanto tempo quando a câmera corta para ele
## O atirador sentado: rajadas curtas, só em quem vai chegar nele. Espaçadas enquanto a horda está longe e uma atrás da outra
## quando ela chega (antes disso, muitas rajadas deixavam pouca gente correndo para baixo dele)
const SEATED_FROM := GSUB + DoorGunner.SEAT_AIM_T # o primeiro tiro
const SEATED_CLOSE := GSUB + 7.66 # daqui as rajadas vêm uma atrás da outra (cedo: de perto e de cima o cano já não alcança)
const SEATED_FAR_GAP := 1.1 # s entre o começo de uma e o da outra, antes disso
const SEATED_UNTIL := THREAT_UNTIL # nenhuma rajada começa depois disto
const SEATED_BURST_SHOTS := 3
const SEATED_BURST_PAUSE := 0.22
const SEATED_AIM_LEAD := 0.25 # escolhe o alvo antes da rajada, para o corpo virar
## Até quando alguém no chão ainda alcança os pés dele: a cabeça fica a HEAD_HEIGHT, então só com os pés a mais de
## HEAD_HEIGHT + FEET_CLEAR ninguém chega a FEET_CLEAR. A subida do começo é RISE_HEIGHT * smoothstep(t / RISE_TIME); a conta
## aqui é a volta dela
const HEAD_HEIGHT := 1.75
const FEET_CLEAR := 1.2 # m: mais perto que isto dos pés é encostar
const SEAT_FEET_UP := 0.5 # os pés dele, sentado, com o helicóptero no chão
const OUT_OF_REACH_RISE := (HEAD_HEIGHT + FEET_CLEAR - SEAT_FEET_UP) / Helicopter.RISE_HEIGHT # parte da subida de 3 m
const THREAT_UNTIL := LIFT0 + Helicopter.RISE_TIME * (0.5 - sin(asin(1.0 - 2.0 * OUT_OF_REACH_RISE) / 3.0))
const THREAT_REACH := 1.5 # m no chão, de debaixo dos pés: chegar aqui já é encostar
const AIM_SLACK_DEG := 8.0 # na escolha: o quanto o cano pode sobrar fora da linha
const AIM_FIRE_DEG := 11.5 # só dispara com o cano a menos disto da linha da bala
const LEAN_DEG := 8.0 # o quanto o corpo se inclina no assento para o cano acompanhar o alvo
const CHEST := 1.25 # altura média onde a bala pega
const AIM_HOLD_FROM := 7.3 # s na subida_atirador: dali a animação anda bem devagar, mirando, até a última rajada
const AIM_HOLD_SPAN := 0.3
const SHOT_GAP := 0.09 # a cadência da M4
const HORDE_A := 40
## Quando começa cada tomada: chegar e subir, o atirador subir, a horda chegando, ele atirar sentado, a decolagem, o voo e o
## bombardeio (a cena não tem legenda: o único texto é o do fim)
const SHOTS := [0.0, 4.9, 10.2, 13.6, 16.8, 20.9, BOMB0]
const FOG_CINEMA := 0.0028
const BARS_IN := 0.8 # as faixas entram sobre a câmera do jogo antes do corte
const CAM_FAR := 400.0
const CAM_POSTS_OFF := 5 # a tomada em que os postes somem (de baixo, um ficava atrás do bico)
const FLY_CAM := Vector3(19.71, 3.0, 7.07) # a câmera da tomada 5, no espaço do helicóptero (a prévia tinha (10; 3; 0) no mundo)
const FIRST_FADE := 0.5 # o preto do corte para a tomada 0 não existe: o corte é seco
const GUNNER_AIM_LEAD := 0.35 # o atirador escolhe o alvo um pouco antes da rajada
const GUNNER_BURST_PAUSE := 0.62
const GUNNER_BURST_SHOTS := 4
const NEAR_DISTANCES := [8.5, 12.5, 16.5, 21.0] # os corredores da frente: chegam antes da hora
const HORDE_SEED := 11
const RUSH_SEED := 5
const RUSH_AT := LIFT0 - 0.4
const ZOMBIE_REACH := 0.9 # chegou ao ponto da cena
const ZOMBIE_DIE_SPEED := 1.7 # a queda da morte é lenta: de tiro, ele cai logo
const SHOT_MAX_DISTANCE := 38.0
const SHOT_MARGIN := Vector4(0.05, 0.95, 0.14, 0.86) # o que conta como "na tela, entre as faixas": u mín/máx, v mín/máx

signal gunner_fired(target: Zombie) # um tiro do atirador da cena

var main: Node
var rescue: Rescue
var heli: Helicopter
var rest := Transform3D.IDENTITY
var cam: Camera3D
var overlay: CinemaOverlay
var t := -BARS_IN
var soldier: Player
var soldier_gun: GunMount
var gunner: SoldierRig
var gunner_gun: GunMount
var bombing: FinalBombing

var _events: Array = [] # [hora, Callable]
var _horde: Array[Zombie] = [] # os infectados da chegada: a cena os guia
var _cut_done := false
var _climbing := false
var _ended := false
var _aim_target: Zombie
var _gunner_giro := Helicopter.STAND_GIRO
var _gunner_lean := 0.0 # graus, sentado: positivo = cano para cima
var _track: Array[Transform3D] = []
var _heli_snd: AudioStreamPlayer
var _shot := -1
var _cam_look := Vector3.ZERO
var _saved := {}

func start(p_main: Node, p_rescue: Rescue) -> void:
	main = p_main
	rescue = p_rescue
	heli = rescue.heli
	rest = ArenaLayout.heli_rest(rescue.corner)
	overlay = CinemaOverlay.new()
	main.add_child(overlay)
	_plan()

func H(v: Vector3) -> Vector3:
	return rest * v

## Põe uma coisa na fila para o segundo `at` da cena.
func later(at: float, f: Callable) -> void:
	_events.append([at, f])
	_events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])

func enter_ready() -> bool:
	return overlay != null and overlay.enter_ready()

# ---------------------------------------------------------------- o corte

## Some tudo do jogo que está solto, monta a cena e passa para a câmera dela.
func _cut() -> void:
	_cut_done = true
	_clear_loose()
	ArenaLayout.clear_temp_blocks() # a horda corre para baixo do helicóptero na decolagem
	main.arena.navigation.bake_async()
	_set_world_look()
	cam = Camera3D.new()
	cam.far = CAM_FAR
	main.world.add_child(cam)
	cam.current = true
	_build_gunner()
	_build_soldier()
	_spawn_horde_a()
	_build_sound()

func _clear_loose() -> void:
	for z in main.zombies_node.get_children():
		z.remove_from_group("zombies")
		z.queue_free()
	for n in main.world.get_children():
		if n is Pickup or n is Grenade:
			n.queue_free()
	main.fx.burst.clear() # quem já inchava estoura antes do corte: a nuvem não vai para a cena

func _set_world_look() -> void:
	var lighting: ArenaLighting = main.arena.lighting
	_saved["fog"] = lighting.env.fog_density
	lighting.env.fog_density = FOG_CINEMA
	BombFx.fog_density = FOG_CINEMA
	BombFx.fog_color = lighting.env.fog_light_color
	lighting.set_leaves(false) # a câmera daqui é baixa: as folhas passariam na frente dela

func _build_sound() -> void:
	_heli_snd = AudioStreamPlayer.new()
	var st: AudioStream = (load(Helicopter.LOOP) as AudioStream).duplicate()
	st.set("loop", true)
	_heli_snd.stream = st
	_heli_snd.volume_db = Helicopter.LOOP_DB
	main.add_child(_heli_snd)
	_heli_snd.play()

## O soldado de verdade vira o boneco da cena: o mesmo modelo, no mesmo lugar da prévia.
func _build_soldier() -> void:
	soldier = main.player
	_saved["primaries"] = soldier.primaries.duplicate()
	_saved["primary"] = soldier.primary
	_saved["weapon"] = soldier.weapon
	_saved["ammo"] = soldier.ammo.duplicate()
	_saved["reserve"] = soldier.reserve.duplicate()
	soldier.set_physics_process(false) # a cena move o soldado (o jogo o prende no chão)
	soldier.set_process_unhandled_input(false)
	soldier.controls_locked = true
	soldier.untouchable = true
	soldier.collision_layer = 0
	soldier.collision_mask = 0
	soldier.flashlight.visible = false
	soldier.set_primaries(["rifle"]) # a cena é toda de M4
	RescuePuppet.add_anims(soldier.rig, ["subida_soldado"] as Array[String], [] as Array[String])
	soldier_gun = GunMount.attach(soldier.rig, self)
	_place_soldier_run(0.0)

## O soldado chega correndo à porta e diminui o passo no fim.
func _run_dist(at: float) -> float:
	var v0 := 2.0 * RUN_FROM / CLIMB - 1.2
	var acc := (1.2 - v0) / CLIMB
	at = clampf(at, 0.0, CLIMB)
	return v0 * at + 0.5 * acc * at * at

func _place_soldier_run(at: float) -> void:
	var left := RUN_FROM - _run_dist(at)
	soldier.global_transform = rest * RescuePuppet.root_xf(Helicopter.CLIMB_ROOT + Vector3(left, 0, 0), Helicopter.CLIMB_GIRO)

func _build_gunner() -> void:
	gunner = SoldierRig.new()
	heli.add_child(gunner)
	gunner.transform = RescuePuppet.root_xf(Helicopter.STAND_ROOT, Helicopter.STAND_GIRO)
	RescuePuppet.make(gunner)
	RescuePuppet.add_anims(gunner, ["volta_atirador", "subida_atirador"] as Array[String], [] as Array[String])
	gunner_gun = GunMount.attach(gunner, self)
	gunner_gun.set_mode("hands")
	gunner.anim.play(DoorGunner.IDLE_ANIM)

# ---------------------------------------------------------------- a horda da chegada

func _spawn_horde_a() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = HORDE_SEED
	var door := H(Helicopter.DOOR)
	var out := rest.basis * Vector3.RIGHT # para fora da porta
	for d: float in NEAR_DISTANCES:
		var ang := deg_to_rad(rng.randf_range(-14.0, 14.0))
		var pos := door + out.rotated(Vector3.UP, ang) * d
		if not ArenaLayout.is_blocked(pos, 1.0):
			_add_horde_zombie(rng, pos, 4.0)
	var tries := 0
	while _horde.size() < HORDE_A and tries < 6000: # o resto vem andando e chega à porta da hora da decolagem em diante
		tries += 1
		var pos := Vector3(rng.randf_range(-25.0, 25.0), 0, rng.randf_range(-25.0, 25.0))
		var to := pos - door
		var dist := to.length()
		if dist < 18.0 or to.normalized().dot(out) < 0.78 or ArenaLayout.is_blocked(pos, 1.0):
			continue
		_add_horde_zombie(rng, pos, clampf(dist / rng.randf_range(16.5, 28.0), 0.9, 3.0))

func _add_horde_zombie(rng: RandomNumberGenerator, pos: Vector3, v: float) -> void:
	var to := H(Helicopter.DOOR) - pos
	var z := Zombie.new()
	z.setup_phase(main, main.player, main.campaign.stats())
	z.runner = v > 2.6
	z.look = ZombieLook.pick_model(z.runner, rng)
	z.speed = v
	z.position = pos
	z.rotation.y = atan2(-to.x, -to.z)
	main.zombies_node.add_child(z)
	z.set_physics_process(false) # quem anda é a cena
	z.model.position.y = 0.0 # já saiu do chão
	z.state = "chase"
	z.collision_layer = 4
	if z.runner:
		ZombieEyeBeam.set_on(z.model, true)
	z.play_anim("Run" if z.runner else "Walk", 0.0)
	var off := Vector2(rng.randf_range(0.0, 3.2), 0).rotated(rng.randf() * TAU)
	z.set_meta("goal", H(Helicopter.DOOR + Vector3(absf(off.x) * 0.9, 0, off.y)))
	_horde.append(z)

## A horda da chegada anda até a porta; quem chega fica parado olhando para o helicóptero.
func _walk(z: Zombie, delta: float) -> void:
	var goal: Vector3 = z.get_meta("goal")
	var to := goal - z.global_position
	to.y = 0.0
	if to.length() < ZOMBIE_REACH:
		z.play_anim("Idle")
		z.anim.speed_scale = 1.0
		var face := heli.global_position - z.global_position
		z.rotation.y = lerp_angle(z.rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-delta * 5.0))
		return
	var d := z.chase_direction(goal)
	z.velocity = d * z.speed
	z.move_and_slide()
	z.global_position.y = 0.0
	z.rotation.y = lerp_angle(z.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * 7.0))
	var real := Vector2(z.get_real_velocity().x, z.get_real_velocity().z).length()
	var sp := lerpf(float(z.get_meta("sp", z.speed)), real, 1.0 - exp(-delta * 6.0)) # suave: não pisca entre andar e parar
	z.set_meta("sp", sp)
	if sp < 0.35:
		z.play_anim("Idle")
		z.anim.speed_scale = 1.0
		return
	z.play_anim("Run" if z.runner else "Walk")
	z.anim.speed_scale = sp / ((Zombie.RUN_ANIM_SPEED if z.runner else Zombie.WALK_ANIM_SPEED) * ZombieLook.stride(z.look))

## Na decolagem a horda corre para baixo do helicóptero (o alvo era a porta, e quem vinha atrás parava no gramado).
func _rush_under() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = RUSH_SEED
	for z: Zombie in _horde:
		if is_instance_valid(z) and z.state != "dead":
			var p := H(Helicopter.HULL_CENTER + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-3.4, 3.4)))
			z.set_meta("goal", Vector3(p.x, 0, p.z))

# ---------------------------------------------------------------- linha do tempo

func _plan() -> void:
	# o atirador de pé, ao lado da porta: rajadas curtas na horda que vem
	var b := 0.25
	while b + GUNNER_BURST_SHOTS * SHOT_GAP < TURN_BACK - 0.25:
		var last := b + GUNNER_BURST_SHOTS * SHOT_GAP >= TURN_BACK - 1.3 # a última rajada é quase para fora: ele quase não vira de volta
		later(b - GUNNER_AIM_LEAD, _aim_next.bind(last))
		for i in GUNNER_BURST_SHOTS:
			later(b + i * SHOT_GAP, _fire_standing.bind(i == GUNNER_BURST_SHOTS - 1))
		b += GUNNER_BURST_SHOTS * SHOT_GAP + GUNNER_BURST_PAUSE
	later(TURN_BACK, func() -> void: _aim_target = null)
	later(VOLTA, func() -> void:
		_gunner_giro = Helicopter.CLIMB_GIRO
		gunner.transform = RescuePuppet.root_xf(Helicopter.CLIMB_ROOT, Helicopter.CLIMB_GIRO)
		gunner.anim.play("r/volta_atirador", 0.0))
	later(VOLTA + 1.88, func() -> void: gunner_gun.set_mode("hand_r"))
	later(VOLTA + 2.27, func() -> void: gunner_gun.set_mode("back", 0.45))
	later(GSUB, func() -> void: gunner.anim.play("r/subida_atirador", 0.0))
	later(GSUB + 5.3, func() -> void: gunner_gun.set_mode("hands"))
	_plan_seated()
	later(CLIMB, _start_climb)
	later(RUSH_AT, _rush_under)
	later(LIFT0, _start_takeoff)
	later(BOMB0, _start_bombing)

## Sentado na porta: rajadas em quem chega primeiro, com a M4 na mira até a última.
func _plan_seated() -> void:
	var b := SEATED_FROM
	var end := b
	while b <= SEATED_UNTIL:
		later(b - SEATED_AIM_LEAD, func() -> void: _aim_target = _pick_threat())
		for i in SEATED_BURST_SHOTS:
			later(b + i * SHOT_GAP, _fire_seated.bind(i == SEATED_BURST_SHOTS - 1))
		end = b + (SEATED_BURST_SHOTS - 1) * SHOT_GAP
		var close := SEATED_BURST_SHOTS * SHOT_GAP + SEATED_BURST_PAUSE
		b = b + close if b >= SEATED_CLOSE - 0.001 else minf(b + SEATED_FAR_GAP, SEATED_CLOSE)
	later(GSUB + AIM_HOLD_FROM, func() -> void: gunner.anim.speed_scale = AIM_HOLD_SPAN / (end - GSUB - AIM_HOLD_FROM))
	later(end + 0.1, func() -> void:
		gunner.anim.speed_scale = 1.0
		_aim_target = null)

## Escolhe quem o atirador de pé vai derrubar: o mais perto da porta, na frente dele.
func _aim_next(nearly_out: bool) -> void:
	var door := H(Helicopter.DOOR)
	var out := rest.basis * Vector3.RIGHT
	var best: Zombie = null
	var best_score := INF
	for z: Zombie in _horde:
		if not is_instance_valid(z) or z.state == "dead":
			continue
		var to := z.global_position - door
		var d := to.length()
		var c := to.normalized().dot(out)
		if d > 40.0 or c < (0.93 if nearly_out else 0.55):
			continue
		if d < best_score:
			best_score = d
			best = z
	_aim_target = best

func _fire_standing(lethal: bool) -> void:
	if _aim_target == null or not is_instance_valid(_aim_target) or _aim_target.state == "dead":
		return
	_shoot(gunner_gun.muzzle(), _aim_target, Vector3.ZERO, lethal)

func _fire_seated(lethal: bool) -> void:
	if _aim_target == null or not is_instance_valid(_aim_target) or _aim_target.state == "dead":
		return
	var line := _aim_target.global_position + Vector3(0, CHEST, 0) - gunner_gun.muzzle()
	if rad_to_deg(gunner_gun.gun.global_basis.x.angle_to(line)) <= AIM_FIRE_DEG: # o corpo ainda está virando: espera
		_fire_standing(lethal)

## Quantos graus o cano precisa subir para apontar para o peito do alvo (negativo = descer).
func _pitch_error(z: Zombie) -> float:
	var line := (z.global_position + Vector3(0, CHEST, 0) - gunner_gun.muzzle()).normalized()
	return rad_to_deg(asin(line.y) - asin(gunner_gun.gun.global_basis.x.normalized().y))

## Quem o atirador sentado derruba: dos que o cano alcança, o que chega primeiro debaixo dos pés dele. Ameaça é quem chega
## antes de o helicóptero sair do alcance; sem nenhuma, antes da decolagem vale o primeiro a chegar, depois ele não atira.
func _pick_threat() -> Zombie:
	var sk := gunner.skel
	var feet := GunMount.bone_pos(sk, "LeftToeBase").lerp(GunMount.bone_pos(sk, "RightToeBase"), 0.5)
	var muzzle := gunner_gun.muzzle()
	var best: Zombie = null
	var best_score := INF
	for z: Zombie in _horde:
		if not is_instance_valid(z) or z.state == "dead":
			continue
		if muzzle.distance_to(z.global_position) > SHOT_MAX_DISTANCE or absf(_seat_giro(z) - Helicopter.CLIMB_GIRO) > DoorGunner.SEAT_TURN_DEG + AIM_SLACK_DEG:
			continue
		if absf(_pitch_error(z) + _gunner_lean) > LEAN_DEG + AIM_SLACK_DEG:
			continue
		var d := Vector2(z.global_position.x - feet.x, z.global_position.z - feet.z).length()
		var arrive := maxf(0.0, d - THREAT_REACH) / z.speed
		var threat := arrive <= THREAT_UNTIL - t
		if not threat and t + SEATED_AIM_LEAD >= LIFT0:
			continue
		var score := arrive - (0.1 if _in_shot(z.global_position + Vector3(0, 1.3, 0)) else 0.0) # empate: o que aparece na tela
		if score < best_score:
			best_score = score
			best = z
	return best

## O giro (sem o limite do assento) que põe o cano em cima do alvo.
func _seat_giro(z: Zombie) -> float:
	var inv := heli.global_transform.affine_inverse()
	var to_local := inv * z.global_position - Helicopter.CLIMB_ROOT
	var barrel_local := inv.basis * gunner_gun.gun.global_basis.x
	var barrel_yaw := rad_to_deg(atan2(barrel_local.x, barrel_local.z))
	var target_yaw := rad_to_deg(atan2(to_local.x, to_local.z))
	return _gunner_giro + wrapf(target_yaw - barrel_yaw, -180.0, 180.0)

## O ponto aparece na tela, entre as faixas pretas (com folga)? A conta é feita à mão, com o formato de verdade da tela.
func _in_shot(p: Vector3) -> bool:
	var l := cam.global_transform.affine_inverse() * p
	if l.z >= -0.05:
		return false
	var vs := cam.get_viewport().get_visible_rect().size
	var th := tan(deg_to_rad(cam.fov) * 0.5)
	var u := 0.5 + 0.5 * (l.x / -l.z) / (th * vs.x / vs.y)
	var v := 0.5 - 0.5 * (l.y / -l.z) / th
	return u > SHOT_MARGIN.x and u < SHOT_MARGIN.y and v > SHOT_MARGIN.z and v < SHOT_MARGIN.w

## Um tiro da M4 do atirador da cena: o som cai com a distância à câmera; o último tiro de cada alvo o derruba na hora.
func _shoot(muzzle: Vector3, z: Zombie, ground: Vector3, lethal: bool) -> void:
	var d := cam.global_position.distance_to(muzzle)
	var db := DoorGunner.SOUND_DB - 20.0 * log(maxf(1.0, d / 6.0)) / log(10.0)
	var damage := DoorGunner.DAMAGE
	if z != null and lethal:
		damage = z.hp + 1.0
	gunner_fired.emit(z)
	if DoorGunner.shoot(main, muzzle, z, ground, damage, "cine", db, false, gunner_gun.pivot_frame(), gunner_gun.muzzle_node()):
		z.set_physics_process(false)
		z.anim.speed_scale = ZOMBIE_DIE_SPEED

func _start_climb() -> void:
	_climbing = true
	var rig := soldier.rig
	var holder: Node3D = rig.gun_models["rifle"]["node"] # a arma vai das mãos para as costas enquanto ele chega à porta
	var from := Transform3D(holder.global_basis.orthonormalized(), holder.global_position)
	rig.gun_pivot.visible = false
	soldier_gun.set_mode("back", 0.45, from, true, true)
	rig.set_game_layers(false, 0.3)
	rig.anim.speed_scale = 1.0
	rig.anim.play("r/subida_soldado", 0.3)
	soldier.global_transform = rest * RescuePuppet.root_xf(Helicopter.CLIMB_ROOT, Helicopter.CLIMB_GIRO)

func _start_takeoff() -> void:
	_track = Helicopter.takeoff_track(rest, BOMB0 - LIFT0 + 1.0)

## Corta para o bombardeio: o helicóptero já foi embora e outra horda, espalhada pela arena, espera as bombas.
func _start_bombing() -> void:
	heli.visible = false
	main.arena.set_posts_visible(true)
	_heli_snd.stop()
	rescue.smoke.emitting = false
	rescue.smoke.visible = false
	for z in main.zombies_node.get_children():
		z.remove_from_group("zombies")
		z.queue_free()
	_horde.clear()
	soldier.visible = false # escondido no meio, onde a bomba final cai: a horda o cerca
	soldier.global_transform = Transform3D(Basis.IDENTITY, FinalBombing.PLAYER_SPOT)
	soldier.collision_layer = 2
	soldier.collision_mask = 1 | 4
	bombing = FinalBombing.new()
	add_child(bombing)
	bombing.start(self)

## O branco abre e aparece o texto do fim; a campanha acaba e o Enter passa a valer quando a dica aparece.
func _end_scene() -> void:
	_ended = true
	overlay.show_end()
	main.finish_campaign()

# ---------------------------------------------------------------- quadro a quadro

func _process(delta: float) -> void:
	if main == null or _ended:
		return
	t += delta
	if not _cut_done:
		overlay.set_bars((t + BARS_IN) / BARS_IN)
		if t >= 0.0:
			_cut()
		else:
			return
	while not _events.is_empty() and _events[0][0] <= t:
		var e: Array = _events.pop_front()
		e[1].call()
	if _ended:
		return
	if bombing != null:
		var real := delta / maxf(Engine.time_scale, 0.001)
		if bombing.update(delta, real):
			_end_scene()
		main.listener.global_transform = cam.global_transform
		return
	_update_heli()
	_update_soldier(delta)
	_update_gunner(delta)
	_update_cam(delta)
	for z: Zombie in _horde:
		if is_instance_valid(z) and z.state != "dead":
			_walk(z, delta)
	main.listener.global_transform = cam.global_transform # os sons com posição são ouvidos da câmera
	overlay.set_bars(1.0)

func _update_heli() -> void:
	heli.spin()
	if not _track.is_empty():
		heli.global_transform = Helicopter.track_at(_track, t - LIFT0)
	# o som: mais forte quando sobe, e some com a distância
	var d := cam.global_position.distance_to(heli.global_position)
	var base := Helicopter.LOOP_DB + (3.0 if t >= LIFT0 else 0.0)
	_heli_snd.volume_db = base - 20.0 * log(maxf(1.0, d / 16.0)) / log(10.0)

func _update_soldier(delta: float) -> void:
	if _climbing:
		soldier.global_transform = heli.global_transform * RescuePuppet.root_xf(Helicopter.CLIMB_ROOT, Helicopter.CLIMB_GIRO) # sobe junto
		return
	_place_soldier_run(t)
	# o passo cai com a distância à câmera como o tiro da cena, e com a mesma folga abaixo da M4 que no jogo
	var d := cam.global_position.distance_to(soldier.global_position)
	soldier.step_trim_db = DoorGunner.SOUND_DB - Weapons.TABLE["rifle"]["volume"] - 20.0 * log(maxf(1.0, d / 6.0)) / log(10.0)
	var at := clampf(t, 0.0, CLIMB)
	var v0 := 2.0 * RUN_FROM / CLIMB - 1.2
	soldier.rig.state = "sprint"
	soldier.rig.move_local = Vector2(0, 1)
	soldier.rig.move_speed = lerpf(v0, 1.2, at / CLIMB)
	soldier.rig.update_rig(delta)

## Vira o corpo para o alvo, de leve (o cano é quem mira): de pé ao lado da porta e, depois de subir, no assento.
func _update_gunner(delta: float) -> void:
	if t >= GSUB + 5.3: # sentado, com a M4 nas mãos
		var seat := Helicopter.CLIMB_GIRO
		var lean := 0.0
		if _aim_target != null and is_instance_valid(_aim_target):
			seat = clampf(_seat_giro(_aim_target), seat - DoorGunner.SEAT_TURN_DEG, seat + DoorGunner.SEAT_TURN_DEG)
			lean = clampf(_gunner_lean + _pitch_error(_aim_target), -LEAN_DEG, LEAN_DEG)
		var k := 1.0 - exp(-delta * DoorGunner.TURN_RATE)
		_gunner_giro = lerpf(_gunner_giro, seat, k)
		_gunner_lean = lerpf(_gunner_lean, lean, k)
		_place_seated()
		return
	if t >= VOLTA:
		return
	var want := Helicopter.STAND_GIRO
	if t < TURN_BACK and _aim_target != null and is_instance_valid(_aim_target):
		var inv := rest.affine_inverse()
		var to_local := inv * _aim_target.global_position - Helicopter.STAND_ROOT
		var barrel_local := rest.basis.inverse() * gunner_gun.gun.global_basis.x
		var barrel_yaw := rad_to_deg(atan2(barrel_local.x, barrel_local.z))
		var target_yaw := rad_to_deg(atan2(to_local.x, to_local.z))
		want = _gunner_giro + wrapf(target_yaw - barrel_yaw, -180.0, 180.0)
		want = clampf(want, Helicopter.STAND_GIRO - DoorGunner.STAND_TURN_DEG, Helicopter.STAND_GIRO + DoorGunner.STAND_TURN_DEG)
	var rate := DoorGunner.TURN_RATE if t < TURN_BACK else DoorGunner.TURN_BACK_RATE
	_gunner_giro = lerpf(_gunner_giro, want, 1.0 - exp(-delta * rate))
	gunner.transform = RescuePuppet.root_xf(Helicopter.STAND_ROOT, _gunner_giro)

## No assento: gira na raiz da subida e inclina em torno do quadril (que fica no lugar), na direção do cano.
func _place_seated() -> void:
	var xf := RescuePuppet.root_xf(Helicopter.CLIMB_ROOT, _gunner_giro)
	var barrel := heli.global_basis.inverse() * gunner_gun.gun.global_basis.x
	var axis := Vector3(barrel.x, 0.0, barrel.z).cross(Vector3.UP).normalized()
	var sk := gunner.skel
	var bone := sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips")).origin
	var hips := xf * (gunner.global_transform.affine_inverse() * (sk.global_transform * bone))
	var tilt := Basis(axis, deg_to_rad(_gunner_lean))
	gunner.transform = Transform3D(tilt, hips - tilt * hips) * xf

# ---------------------------------------------------------------- câmera

func _shot_index() -> int:
	var i := 0
	for k in SHOTS.size():
		if t >= SHOTS[k]:
			i = k
	return i

func _ease(a: float, b: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - a) / (b - a), 0.0, 1.0))

func _update_cam(delta: float) -> void:
	var i := mini(_shot_index(), SHOTS.size() - 2) # a tomada 6 é a do bombardeio
	var cut := i != _shot
	_shot = i
	var pos := Vector3.ZERO
	var look := Vector3.ZERO
	var fov := 45.0
	match i:
		0: # de lado, pelo nariz: o soldado chega à porta, o atirador derruba os corredores que vêm da arena
			var k := _ease(0.0, 4.9)
			pos = H(Vector3(9.0, 4.5, -15.0).lerp(Vector3(7.5, 3.6, -12.5), k))
			look = H(Vector3(5.0, 1.0, 0.5).lerp(Vector3(4.0, 1.2, 0.0), k))
			fov = 48.0
		1: # perto da porta: o atirador guarda a M4 e sobe
			var k := _ease(4.9, 10.2)
			pos = H(Vector3(8.0, 3.2, -7.0).lerp(Vector3(7.4, 3.0, -6.2), k))
			look = H(Vector3(2.0, 1.4, -0.4).lerp(Vector3(2.0, 1.6, -0.4), k))
			fov = 44.0
		2: # por cima do ombro dele: a horda atravessa a arena
			var k := _ease(10.2, 13.6)
			pos = H(Vector3(1.0, 5.5, -9.5).lerp(Vector3(1.6, 5.0, -9.0), k))
			look = H(Vector3(12.0, 0.3, 2.0).lerp(Vector3(10.0, 0.4, 1.5), k))
			fov = 50.0
		3: # da arena: sentado na porta, ele atira na horda que chega
			var k := _ease(13.6, 16.8)
			pos = H(Vector3(16.0, 5.0, -8.0).lerp(Vector3(14.5, 4.4, -7.0), k))
			look = H(Vector3(2.0, 1.4, -0.4))
			fov = 38.0
		4: # a decolagem, de baixo
			pos = H(Vector3(6.0, 2.0, -11.0))
			look = heli.global_transform * Vector3(0, 2.0, 0)
			fov = 52.0
		5: # ele vai embora: de lado e de baixo, o poste fica longe do helicóptero na tela
			pos = H(FLY_CAM)
			look = heli.global_transform * Vector3(0, 2.0, 0)
			fov = 36.0
	if cut and i == CAM_POSTS_OFF:
		main.arena.set_posts_visible(false)
	if cut or i < 4:
		_cam_look = look
	else:
		_cam_look = _cam_look.lerp(look, 1.0 - exp(-delta * 6.0))
	cam.fov = fov
	cam.global_position = pos
	cam.look_at(_cam_look)

# ---------------------------------------------------------------- desfazer

## Desfaz tudo: a cena acabou no meio (outra fase, recomeço) ou o jogo está saindo dela.
func free_now() -> void:
	set_process(false)
	Engine.time_scale = 1.0
	if bombing != null:
		bombing.free_now()
	if overlay != null:
		overlay.queue_free()
	if _cut_done:
		_restore_soldier()
		_free_actors()
		_restore_world()
		main.cam.make_current()
	if not _cut_done: # recomeçou antes do corte: o soldado só estava travado e intocável, o resto da cena nem existia
		soldier_free_early()
	main.hud.visible = true
	main.hud.logic.clear_message()
	if _ended:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()

func soldier_free_early() -> void:
	var pl: Player = main.player
	pl.controls_locked = false
	pl.untouchable = false

## O soldado volta a ser o de sempre, em pé e num ponto seguro dentro do muro.
func _restore_soldier() -> void:
	var rig := soldier.rig
	rig.anim.stop() # a biblioteca "r" sai logo abaixo: com a animação dela tocando, o AnimationPlayer quebra
	RescuePuppet.release(rig)
	soldier.visible = true
	soldier.collision_layer = 2
	soldier.collision_mask = 1 | 4
	soldier.set_physics_process(true)
	soldier.set_process_unhandled_input(true)
	soldier.controls_locked = false
	soldier.untouchable = false
	soldier.flashlight.visible = false
	var yaw := atan2(soldier.global_basis.z.x, soldier.global_basis.z.z)
	var spot := rest * Helicopter.DOOR
	soldier.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(spot.x, 0.0, spot.z))
	soldier.set_primaries(_saved["primaries"])
	soldier.primary = _saved["primary"]
	soldier.ammo = _saved["ammo"]
	soldier.reserve = _saved["reserve"]
	soldier.weapon = _saved["weapon"]
	rig.set_weapon(soldier.weapon)

func _free_actors() -> void:
	for m in [soldier_gun, gunner_gun]:
		if m != null:
			if m.gun != null:
				m.gun.queue_free()
			m.queue_free()
	if gunner != null:
		gunner.get_parent().remove_child(gunner)
		gunner.queue_free()
	for c in main.zombies_node.get_children():
		c.remove_from_group("zombies")
		c.queue_free()
	if _heli_snd != null:
		_heli_snd.queue_free()
	if cam != null:
		cam.queue_free()

func _restore_world() -> void:
	var lighting: ArenaLighting = main.arena.lighting
	lighting.env.fog_density = _saved["fog"]
	lighting.set_leaves(true)
	lighting.set_spore_fog(false)
	main.arena.set_posts_visible(true)
