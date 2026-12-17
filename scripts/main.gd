extends Node3D
## Cena principal: monta o mapa teste, câmera, jogador, HUD e a horda.
## Regra da horda: começa com 1 zumbi; cada zumbi morto faz nascer +2.

const MAX_ALIVE := 90 # limite de zumbis vivos ao mesmo tempo (o resto espera na fila)
const CAM_OFFSET := Vector3(0, 14.5, 8.0)
const BEST_PATH := "user://recorde.txt"
## Cada grupo de dez nasce em ordem aleatória, com os cinco tipos garantidos.
const HORDE: Array[Zombie.Kind] = [
	Zombie.Kind.ZOMBIEGIRL, Zombie.Kind.ZOMBIEGIRL, Zombie.Kind.ZOMBIEGIRL,
	Zombie.Kind.ROMERO, Zombie.Kind.ROMERO, Zombie.Kind.ROMERO,
	Zombie.Kind.PARASITE, Zombie.Kind.PUMPKINHULK, Zombie.Kind.DOG, Zombie.Kind.DOG,
]

## Fica verdadeiro depois da primeira abertura; sobrevive ao reload_current_scene.
static var intro_done := false

var fx: Fx
var sfx: Sfx
var hud: Hud
var player: Player
var cam: Camera3D
var listener: AudioListener3D
var world: Node3D
var arena: Arena
var zombies_node: Node3D

var kills := 0
var pending := 1
var best := 0
var _spawn_cd := 1.5
var _spawn_order: Array[Zombie.Kind] = []
var _trauma := 0.0
var _cam_pos := Vector3.ZERO
var auto_aim: Variant = null # usado só pelo teste automático (tools/playtest.gd)
var in_intro := false
var max_infected := 0 # maior número de infectados da partida (tela de morte)
var _intro: Intro
var _release_lock := false # soldado continua travado até soltar as teclas de ação
var _intro_end_frame := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameInput.setup()
	randomize()
	_load_best()

	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	arena = Arena.new()
	arena.name = "Arena"
	world.add_child(arena)
	arena.build()

	fx = Fx.new()
	fx.name = "Fx"
	world.add_child(fx)
	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	zombies_node = Node3D.new()
	zombies_node.name = "Zombies"
	world.add_child(zombies_node)

	player = Player.new()
	player.name = "Player"
	player.main = self
	world.add_child(player)
	player.hurt.connect(func(_a): hud.flash_hurt())
	player.hit_enemy.connect(func(): hud.flash_hit())
	player.died.connect(_on_player_died)

	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 200.0
	world.add_child(cam)
	_cam_pos = player.global_position
	cam.global_position = _cam_pos + CAM_OFFSET
	cam.look_at(_cam_pos)
	cam.current = true

	# Ouvinte do som 3D: na cabeça do soldado, mas virado como a câmera (esquerda da tela = esquerda do som)
	listener = AudioListener3D.new()
	listener.name = "Listener"
	world.add_child(listener)
	listener.make_current()
	_update_listener()

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	hud.player = player
	layer.add_child(hud)

	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if should_play_intro():
		start_intro()

# ---------------- abertura ----------------

## Só a cena que o jogo abriu toca a abertura (testes e ferramentas não), e só uma vez.
func should_play_intro() -> bool:
	return get_tree().current_scene == self and not intro_done

func start_intro() -> void:
	in_intro = true
	hud.visible = false
	player.controls_locked = true
	_intro = Intro.new()
	_intro.name = "Intro"
	_intro.main = self
	_intro.finished.connect(end_intro)
	add_child(_intro)

func end_intro() -> void:
	if not in_intro:
		return
	in_intro = false
	intro_done = true
	_intro_end_frame = Engine.get_process_frames()
	_cam_pos = player.global_position
	cam.global_position = _cam_pos + CAM_OFFSET
	cam.look_at(_cam_pos)
	hud.visible = true
	hud.show_controls()
	_release_lock = true # o soldado é solto no _process, quando as ações estiverem soltas

func _actions_held() -> bool:
	for a in ["shoot", "grenade", "slide", "reload"]:
		if Input.is_action_pressed(a):
			return true
	return false

# ---------------- loop ----------------

func infected_count() -> int:
	return alive_count() + pending

func _process(delta: float) -> void:
	max_infected = maxi(max_infected, infected_count())
	if _release_lock and not in_intro and not _actions_held():
		player.controls_locked = false
		_release_lock = false
	# Esc que pulou a abertura neste mesmo quadro não pausa
	if Input.is_action_just_pressed("pause") and not player.dead and not in_intro and Engine.get_process_frames() != _intro_end_frame:
		get_tree().paused = not get_tree().paused
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_HIDDEN
	if player.dead and Input.is_action_just_pressed("restart"):
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if get_tree().paused:
		return
	if in_intro:
		return # a abertura cuida da câmera; nada nasce e a mira fica parada

	# mira: projeta o mouse num plano na altura da arma
	if auto_aim != null:
		player.aim_point = auto_aim
	else:
		var mouse := get_viewport().get_mouse_position()
		var o := cam.project_ray_origin(mouse)
		var n := cam.project_ray_normal(mouse)
		if absf(n.y) > 0.001:
			var tt := (Player.GUN_HEIGHT - o.y) / n.y
			if tt > 0.0:
				player.aim_point = o + n * tt

	# câmera seguindo com um pouco de antecipação na direção da mira
	var lead := player.aim_point - player.global_position
	lead.y = 0.0
	lead = lead.limit_length(4.0) * 0.3
	var target := player.global_position + lead
	_cam_pos = _cam_pos.lerp(target, 1.0 - exp(-delta * 6.0))
	_trauma = max(0.0, _trauma - delta * 1.8)
	var s := _trauma * _trauma
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * s * 0.6
	cam.global_position = _cam_pos + CAM_OFFSET + off
	cam.look_at(_cam_pos + off * 0.5)
	_update_listener()

	# horda
	_spawn_cd -= delta
	if pending > 0 and _spawn_cd <= 0.0 and not player.dead and alive_count() < MAX_ALIVE:
		_spawn_zombie()
		pending -= 1
		_spawn_cd = 0.12 if pending > 6 else 0.35

func _update_listener() -> void:
	listener.global_position = player.global_position + Vector3(0, 1.6, 0)
	listener.global_basis = cam.global_basis

func shake(amount: float) -> void:
	_trauma = min(1.0, _trauma + amount)

func notify(t: String) -> void:
	hud.notify(t)

func alive_count() -> int:
	return get_tree().get_nodes_in_group("zombies").size()

# ---------------- zumbis ----------------

## Ponto de nascimento: dentro do mapa, longe do soldado e fora dos obstáculos.
func _pick_spawn_point() -> Vector3:
	var lim := ArenaLayout.HALF_SIZE - ArenaLayout.SPAWN_WALL_MARGIN
	var pos := Vector3.ZERO
	for i in 30:
		pos = Vector3(randf_range(-lim, lim), 0, randf_range(-lim, lim))
		if pos.distance_to(player.global_position) > 13.0 and not ArenaLayout.is_blocked(pos, ArenaLayout.SPAWN_OBSTACLE_MARGIN):
			break
	return pos

func _spawn_zombie() -> void:
	if _spawn_order.is_empty():
		_spawn_order = HORDE.duplicate()
		_spawn_order.shuffle()
	var pos := _pick_spawn_point()
	var z := Zombie.new()
	z.setup(self, player, float(kills), _spawn_order.pop_back())
	z.position = pos
	z.rotation.y = randf() * TAU
	z.killed.connect(_on_zombie_killed)
	zombies_node.add_child(z)
	fx.dirt_burst(pos)
	sfx.play_at("zombie_rise", pos, -12.0)

func _on_zombie_killed(z: Zombie) -> void:
	kills += 1
	pending += 2
	hud.on_kill()
	var r := randf()
	if r < 0.16 and player.reserve["rifle"] < player.max_reserve["rifle"]:
		_drop("ammo", z.global_position)
	elif r < 0.22 and player.grenades < 6:
		_drop("grenade", z.global_position)

func _drop(kind: String, pos: Vector3) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.main = self
	p.player = player
	p.position = Vector3(pos.x, 0, pos.z)
	world.add_child(p)

# ---------------- granada ----------------

func spawn_grenade(pos: Vector3, vel: Vector3) -> void:
	var g := Grenade.new()
	g.main = self
	g.position = pos
	g.linear_velocity = vel
	world.add_child(g)

func explode(pos: Vector3) -> void:
	fx.explosion(pos)
	sfx.play("explosion", 0.0, 0.1)
	var d_player := pos.distance_to(player.global_position)
	shake(clamp(1.1 - d_player / 25.0, 0.3, 1.0))
	var R := 5.5
	for z in get_tree().get_nodes_in_group("zombies"):
		var zz := z as Zombie
		var d := zz.global_position.distance_to(pos)
		if d < R:
			var k := 1.0 - d / R
			var push := zz.global_position - pos
			push.y = 0.0
			push = push.normalized() * (2.0 + 9.0 * k)
			zz.explode_damage(70.0 + 200.0 * k, push)
	if d_player < 4.0 and not player.dead:
		player.take_damage(45.0 * (1.0 - d_player / 4.0))

# ---------------- fim de jogo ----------------

func _on_player_died() -> void:
	if kills > best:
		best = kills
		var f := FileAccess.open(BEST_PATH, FileAccess.WRITE)
		if f:
			f.store_string(str(best))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _load_best() -> void:
	if FileAccess.file_exists(BEST_PATH):
		var f := FileAccess.open(BEST_PATH, FileAccess.READ)
		if f:
			best = int(f.get_as_text())
