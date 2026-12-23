class_name FinalBombing
extends Node3D
## O bombardeio da cena final, em planta alta, sobre a arena: três passadas de caças, as bombas, os bosses caminhando, e a bomba
## final que apaga tudo no meio. É a prévia aprovada em 18/12 dentro do jogo. Filho do `FinalScene`; tudo o que cria é filho dele,
## menos a horda da segunda parte, que fica em `zombies_node` (onde o jogo guarda os infectados).

const SND := "res://assets/resgate/sons/"
const JET_SCENE := "res://assets/resgate/f35_camo_selva.glb"
const ZOMBIES := 80
const PLAYER_SPOT := Vector3(-3, 0, 2)
const CAM_POS := Vector3(0, 52, 34)
const CAM_LOOK := Vector3(0, 0, 3)
const CAM_FOV := 52.0
const CAM_NEAR := Vector3(2, 31, 22)
const CAM_NEAR_LOOK := Vector3(0, 0, 1)
const CAM_MOVE := Vector2(2.6, 10.0)
const JET_HEIGHT := 24.0
const JET_SPEED := 75.0
const JET_LIFE_DISTANCE := 130.0
const JET_DB := -6.0 # o começo do som do caça estourava
const FALL_TIME := 1.5
const FALL_AHEAD := 22.0
const KILL_RADIUS := 10.0
const FINAL_KILL_RADIUS := 60.0
const TOSS_RADIUS := 6.0
const TOSS_CHANCE := 0.3
const TOSS_MAX_PER_BOMB := 2
const FINAL_TOSS_RADIUS := 8.0
const FINAL_TOSS_MAX := 3
const SLOWMO := 0.22
const SOUND_SPEED := 336.0
const END_AFTER_FINAL := 1.0
const FINAL_POWER := 1.35
## Passadas: [quando (s depois do início), de onde sai, direção, distância entre os dois caças, bombas por caça]
const PASSES := [
	[1.6, Vector3(-60, 0, -24), Vector3(1, 0, 0), 11.0, 4],
	[4.6, Vector3(60, 0, 24), Vector3(-1, 0, 0), 8.0, 4],
	[7.4, Vector3(19, 0, -60), Vector3(0, 0, 1), 38.0, 4],
]
const FINAL_AT := 11.2
const FINAL_POS := Vector3(-3, 0, 2)
## Cópias dos bosses: [qual, de onde sai, velocidade]. O Rei anda devagar no meio e morre na última bomba.
const BOSSES := [["ab", Vector3(-16, 0, 19), 1.2], ["ab", Vector3(23, 0, 1), 1.2], ["rei", Vector3(3.0, 0, -2.0), 0.5]]
const SPORE_FOG_LENGTH := 140.0 # a câmera fica a uns 60 m
const RING_NEAR := 4.0
const RING_FAR := 8.5
const HORDE_SEED := 7
const WHITE_DELAY := 0.18
const WHITE_RISE := 0.55
const TRAUMA_DECAY := 1.6
const TRAUMA_BOMB := 0.45
const CLEAR_RADIUS := 7.5
const BOSS_WALK_SPEED := {"ab": 2.45, "rei": 0.98}

signal finished

var scene: FinalScene
var main: Node
var cam: Camera3D
var cam_pos := CAM_POS
var cam_look := CAM_LOOK
var t0 := 0.0 # o segundo da cena em que o bombardeio começou a contar (BOMB0 - BOMB_LEAD)
var final_t := -1.0
var done := false
## O que aconteceu em cada bomba: {pos, final, killed, tossed, t}. O teste lê.
var bomb_log: Array[Dictionary] = []
var bombs_dropped := 0
var jets_made := 0

var _jet_scene: PackedScene
var _bomb_mesh: Mesh
var _bomb_mat: StandardMaterial3D
var _flying: Array = [] # [nó, ponto de partida, velocidade, quando, quanto dura]
var _bosses: Array = [] # [modelo, AnimationPlayer, qual, velocidade, viva, névoa]
var _trauma := 0.0
var _rt := 0.0
var _wall: Node3D
var _fog_length := 0.0

func start(p_scene: FinalScene) -> void:
	scene = p_scene
	main = scene.main
	cam = scene.cam
	t0 = FinalScene.BOMB0 - FinalScene.BOMB_LEAD
	_jet_scene = load(JET_SCENE)
	_make_bomb_mesh()
	cam.fov = CAM_FOV
	_spawn_horde()
	_spawn_bosses()
	for ps: Array in PASSES:
		var side := Vector3(-ps[2].z, 0, ps[2].x)
		for j in 2:
			var from: Vector3 = ps[1] + side * (ps[3] * j)
			_fly_jet(t0 + ps[0] + j * 0.35, from, ps[2], ps[4])
	scene.later(t0 + FINAL_AT - FALL_TIME, func() -> void: _drop_bomb(FINAL_POS + Vector3(-FALL_AHEAD, 0, 0), FINAL_POS, true))

## Outra horda, espalhada pela arena (a da chegada sumiu com o helicóptero).
func _spawn_horde() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = HORDE_SEED
	var lim := ArenaLayout.HALF_SIZE - 3.0
	var stats: Dictionary = main.campaign.stats()
	var made := 0
	var tries := 0
	while made < ZOMBIES and tries < 2000:
		tries += 1
		var pos := Vector3(rng.randf_range(-lim, lim), 0, rng.randf_range(-lim, lim))
		if pos.distance_to(PLAYER_SPOT) < 9.0 or ArenaLayout.is_blocked(pos, 1.0):
			continue
		var z := Zombie.new()
		z.setup_phase(main, main.player, stats)
		z.position = pos
		z.rotation.y = rng.randf() * TAU
		main.zombies_node.add_child(z)
		z.model.position.y = -0.02 # já saiu do chão
		made += 1

func _spawn_bosses() -> void:
	var lighting: ArenaLighting = main.arena.lighting
	for spec: Array in BOSSES:
		var rei: bool = spec[0] == "rei"
		if rei:
			lighting.set_spore_fog(true)
			_fog_length = lighting.env.volumetric_fog_length
			lighting.env.volumetric_fog_length = SPORE_FOG_LENGTH
		var look: Node3D = ReiLook.build() if rei else AbominacaoLook.build()
		if rei:
			SporeJets.attach(look, ReiLook.skeleton_of(look))
		add_child(look)
		var p: Vector3 = spec[1]
		look.global_position = p
		var d := (FINAL_POS - p).normalized()
		look.rotation.y = atan2(d.x, d.z)
		var ap := BossLook.player_of(look)
		ap.play(ReiLook.anim_name("Walk") if rei else AbominacaoLook.anim_name("Walk"))
		var speed: float = spec[2]
		ap.speed_scale = speed / float(BOSS_WALK_SPEED[spec[0]])
		var fog: SporeFog = null
		if rei:
			SporeJets.set_on(look, true)
			ZombieEyeBeam.set_on(look, true)
			fog = SporeFog.new()
			add_child(fog)
			fog.setup(3.0, 2.0)
			fog.follow(look)
		_bosses.append([look, ap, spec[0], speed, true, fog])

# ---------------------------------------------------------------- quadro a quadro

## Devolve `true` quando o bombardeio acabou (a bomba final caiu e o branco cobriu a tela).
func update(delta: float, real: float) -> bool:
	_rt += real
	var t := scene.t
	var bt := t - t0
	for f in _flying.duplicate():
		var n: Node3D = f[0]
		var age := t - float(f[3])
		if age > float(f[4]) or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_flying.erase(f)
			continue
		n.global_position = f[1] + f[2] * age
	_update_bosses(delta)
	_hold_ring()
	_trauma = maxf(0.0, _trauma - real * TRAUMA_DECAY)
	var s := _trauma * _trauma
	var tt := _rt
	var off := Vector3(sin(tt * 41.0) + sin(tt * 23.0), sin(tt * 37.0 + 1.0), cos(tt * 29.0) + sin(tt * 17.0)) * 0.5 * s * 1.1
	var k := smoothstep(CAM_MOVE.x, CAM_MOVE.y, bt)
	cam_pos = CAM_POS.lerp(CAM_NEAR, k)
	cam_look = CAM_LOOK.lerp(CAM_NEAR_LOOK, k)
	cam.global_position = cam_pos + off
	cam.look_at(cam_look + off * 0.4)
	if final_t >= 0.0:
		var since := t - final_t
		var wk := clampf((since - WHITE_DELAY) / WHITE_RISE, 0.0, 1.0)
		scene.overlay.set_white(wk * wk)
		if since > END_AFTER_FINAL:
			Engine.time_scale = 1.0
			_clear_center()
			done = true
			finished.emit()
			return true
	return false

func _update_bosses(delta: float) -> void:
	for b: Array in _bosses:
		if not b[4]:
			continue
		var look: Node3D = b[0]
		var to := FINAL_POS - look.global_position
		to.y = 0.0
		if to.length() < 2.5:
			continue
		look.global_position += to.normalized() * float(b[3]) * delta

## A horda cerca o lugar do soldado escondido numa roda solta, em vez de virar um bolo em cima dele.
func _hold_ring() -> void:
	for z: Zombie in main.get_tree().get_nodes_in_group("zombies"):
		if not z.is_physics_processing():
			continue
		var r: float = z.get_meta("ring", -1.0)
		if r < 0.0:
			r = randf_range(RING_NEAR, RING_FAR)
			z.set_meta("ring", r)
		var to := PLAYER_SPOT - z.global_position
		to.y = 0.0
		if to.length() < r:
			z.set_physics_process(false)
			z.velocity = Vector3.ZERO
			z.rotation.y = atan2(-to.x, -to.z)
			z.play_anim("Idle", 0.3)
			z.anim.speed_scale = randf_range(0.8, 1.2)

# ---------------------------------------------------------------- caças e bombas

func _fly_jet(at: float, from: Vector3, dir: Vector3, bombs: int) -> void:
	scene.later(at, func() -> void:
		var jet: Node3D = _jet_scene.instantiate()
		add_child(jet)
		var p0 := from + Vector3(0, JET_HEIGHT, 0)
		jet.global_position = p0
		jet.look_at(p0 + dir)
		_flying.append([jet, p0, dir * JET_SPEED, scene.t, JET_LIFE_DISTANCE / JET_SPEED])
		jets_made += 1
		var snd := AudioStreamPlayer.new()
		var which := 1 + randi() % 2
		snd.stream = load(SND + "jato_%d.ogg" % which)
		snd.volume_db = JET_DB
		add_child(snd)
		var peak := 6.0 if which == 1 else 4.8
		snd.play(maxf(0.0, peak - 60.0 / JET_SPEED)))
	var enter := from.dot(dir)
	for i in bombs:
		var along := -20.0 + 40.0 * float(i) / float(maxi(bombs - 1, 1)) + randf_range(-2.0, 2.0)
		var hit := from + dir * (along - enter) + Vector3(-dir.z, 0, dir.x) * randf_range(-1.5, 1.5)
		hit.y = 0.0
		var release := hit - dir * FALL_AHEAD
		var release_t := at + ((release - from).dot(dir)) / JET_SPEED
		scene.later(release_t, func() -> void: _drop_bomb(release, hit, false))

func _make_bomb_mesh() -> void:
	var c := CapsuleMesh.new()
	c.radius = 0.17
	c.height = 2.0
	_bomb_mesh = c
	_bomb_mat = StandardMaterial3D.new()
	_bomb_mat.albedo_color = Color(0.16, 0.18, 0.12)
	_bomb_mat.roughness = 0.6

func _drop_bomb(from: Vector3, hit: Vector3, final: bool) -> void:
	bombs_dropped += 1
	var b := MeshInstance3D.new()
	b.mesh = _bomb_mesh
	b.material_override = _bomb_mat
	add_child(b)
	b.global_position = Vector3(from.x, JET_HEIGHT - 1.2, from.z)
	var tw := b.create_tween()
	tw.tween_method(func(k: float) -> void:
		var flat := from.lerp(hit, 1.0 - pow(1.0 - k, 3.0))
		var y := lerpf(JET_HEIGHT - 1.2, 0.0, k * k)
		var pos := Vector3(flat.x, y, flat.z)
		var vel := pos - b.global_position
		b.global_position = pos
		if Vector2(vel.x, vel.z).length() > 0.001:
			b.look_at(pos + vel, Vector3.UP)
			b.rotate_object_local(Vector3.RIGHT, PI / 2.0), 0.0, 1.0, FALL_TIME)
	tw.tween_callback(func() -> void:
		b.queue_free()
		explode(hit, final))

## A bomba cai em `pos`: o fogo, o estrondo (que chega depois, na velocidade do som), os mortos e os corpos jogados.
func explode(pos: Vector3, final: bool) -> void:
	BombFx.spawn(self, pos, FINAL_POWER if final else 1.0)
	var boom := func() -> void:
		var snd := AudioStreamPlayer.new()
		snd.stream = load(SND + ("bomba_final.ogg" if final else "bomba_%d.ogg" % (1 + randi() % 2)))
		snd.volume_db = 0.0 if final else -4.0
		snd.pitch_scale = 1.0 if final else randf_range(0.9, 1.08)
		add_child(snd)
		snd.play()
		_trauma = minf(1.0, _trauma + (1.0 if final else TRAUMA_BOMB))
		sounds_started += 1
	var delay := cam.global_position.distance_to(pos) / SOUND_SPEED
	scene.later(scene.t + delay, boom)
	var radius := FINAL_KILL_RADIUS if final else KILL_RADIUS
	var tossed := _kill_around(pos, radius)
	var rest := _kill_bosses(pos, radius)
	bomb_log.append({"pos": pos, "final": final, "tossed": tossed, "bosses": rest, "t": scene.t, "sound_at": scene.t + delay})
	if final:
		final_t = scene.t
		Engine.time_scale = SLOWMO

var sounds_started := 0

func _kill_around(pos: Vector3, radius: float) -> int:
	var tossed_here := 0
	var final := radius > KILL_RADIUS
	var toss_radius := FINAL_TOSS_RADIUS if final else TOSS_RADIUS
	var toss_max := FINAL_TOSS_MAX if final else TOSS_MAX_PER_BOMB
	var list := main.get_tree().get_nodes_in_group("zombies")
	list.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(pos) < b.global_position.distance_to(pos))
	for z: Zombie in list:
		var d := z.global_position.distance_to(pos)
		if d > radius:
			break
		var away := z.global_position - pos
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
		if d < toss_radius and tossed_here < toss_max and randf() < TOSS_CHANCE:
			tossed_here += 1
			_toss(z, away, d / toss_radius)
		else:
			z.explode_damage(9999.0, away * 6.0)
			if z.state == "dead":
				z.set_physics_process(false)
	return tossed_here

func _toss(z: Zombie, away: Vector3, near: float) -> void:
	main.fx.blood_hit(z.global_position + Vector3(0, 1.0, 0), away, 16)
	z.hp = 0.0
	z.die_whole(away)
	z.set_physics_process(false)
	var k := clampf(1.0 - near, 0.0, 1.0)
	var up := lerpf(6.0, 11.0, k)
	var air := 2.0 * up / 9.8
	var room := _room_to_wall(z.global_position, away)
	var side := minf(lerpf(5.0, 10.0, k), room / air)
	var launch := away * side + Vector3.UP * up
	var spin := away.cross(Vector3.UP) * -lerpf(4.0, 9.0, k)
	RagdollToss.toss(z.model, z.anim, launch, spin)

func _room_to_wall(from: Vector3, dir: Vector3) -> float:
	var lim := ArenaLayout.HALF_SIZE - 1.5
	var room := INF
	if absf(dir.x) > 0.01:
		room = minf(room, (lim * signf(dir.x) - from.x) / dir.x)
	if absf(dir.z) > 0.01:
		room = minf(room, (lim * signf(dir.z) - from.z) / dir.z)
	return maxf(room, 0.0)

func _kill_bosses(pos: Vector3, radius: float) -> int:
	var killed := 0
	for b: Array in _bosses:
		if not b[4]:
			continue
		var look: Node3D = b[0]
		if look.global_position.distance_to(pos) > radius:
			continue
		b[4] = false
		killed += 1
		var ap: AnimationPlayer = b[1]
		ap.speed_scale = 1.0
		var rei: bool = b[2] == "rei"
		ap.play(ReiLook.anim_name("Death") if rei else AbominacaoLook.anim_name("Death"), 0.15)
		main.sfx.play("rei_death" if rei else "boss_death", -8.0)
		ZombieEyeBeam.set_on(look, false)
		if not rei:
			AbominacaoLook.set_aura(look, 0.0)
		if rei:
			SporeJets.set_on(look, false)
			var fog: SporeFog = b[5]
			if fog != null:
				fog.dissolve()
	return killed

## Com a tela toda branca: a bomba final apagou o meio (a pilha de corpos iguais sai) e a barreira de concreto, que encostava
## no "O" de RESGATADO e virava uma barra no título.
func _clear_center() -> void:
	for z in main.zombies_node.get_children():
		if z is Zombie and (z as Zombie).state in ["dead", "crawl"] and (z as Node3D).global_position.distance_to(FINAL_POS) < CLEAR_RADIUS:
			z.queue_free()
	_wall = main.arena.find_child("barreira", true, false) as Node3D
	if _wall != null:
		_wall.visible = false

## Desfaz o que saiu da cena: a barreira volta e a névoa de esporos do Rei também. Os nós filhos vão embora com o nó.
func free_now() -> void:
	Engine.time_scale = 1.0
	if _wall != null and is_instance_valid(_wall):
		_wall.visible = true
	if _fog_length > 0.0:
		main.arena.lighting.env.volumetric_fog_length = _fog_length
	main.arena.lighting.set_spore_fog(false)
