class_name BossFight
extends Node3D
## A luta com o boss: espera um instante, escolhe onde ele nasce (inteiro na tela), abre a terra, põe o boss,
## enche a munição e avisa quando ele morre. A barra de vida lê daqui.

signal boss_killed

const BOSSES := { # cada boss tem `make_spec()` e entra aqui
	"abominacao": preload("res://scripts/boss/abominacao.gd"),
	"rei_dos_esporos": preload("res://scripts/boss/rei_dos_esporos.gd"),
}
const EXTRA_GROUP := "boss_extras" # os infectados que o boss chama: não contam na fase
const ARRIVAL_DELAY := 1.0
const ARRIVAL_MESSAGE_TIME := 3.0
const MIN_GRENADES := 3
const ARRIVAL_MIN := 6.0
const ARRIVAL_MAX := 8.0
const FALLBACK_MIN := 4.0
const FALLBACK_MAX := 10.0
const WALL_KEEP := 3.0
const UP_HALF_ANGLE := 60.0 # primeiro tenta o meio de cima da tela
const ANGLE_STEP := 6.0
const RADIUS_STEP := 0.5
const BAR_IN := 0.4
const BAR_OUT := 0.6
const BAR_LAG_RATE := 8.0 # o pedaço que acabou de perder encolhe em uns 0,4 s

var spec: BossSpec # o cartão do boss da vez (nulo antes de `start`)
var boss: Boss # null até o estouro (e depois que ele some)
var ground: GroundBreak
var lag_ratio := 1.0

var _main: Node
var _id := ""
var _t := 0.0
var _since_burst := 0.0
var _since_death := -1.0
var _opened := false # a terra abre uma vez só (depois que a cratera some, `ground` volta a ser nulo)
var _ratio := 1.0
var _rng := RandomNumberGenerator.new()
var _seed := 0
var _prepared := {} # as rachaduras, desenhadas numa thread enquanto a chegada espera
var _task := -1

## O cartão de dados do boss, montado na hora (cada boss entrega o dele).
static func spec_of(boss_id: String) -> BossSpec:
	return BOSSES[boss_id].make_spec()

static func title(boss_id: String) -> String:
	return spec_of(boss_id).title if BOSSES.has(boss_id) else ""

## Cabe na tela inteiro (chão em volta e o alto da cabeça), na arena e longe de obstáculo.
## Quantos extras ainda estão vivos. A metade rastejando sai de "zombies" ao morrer, então não conta.
static func count_extras(tree: SceneTree) -> int:
	var n := 0
	for z in tree.get_nodes_in_group(EXTRA_GROUP):
		if z.is_in_group("zombies"):
			n += 1
	return n

static func arrival_ok(p: Vector3, cam: Camera3D, height: float) -> bool:
	var radius := GroundBreak.SLAB_RADIUS_PER_HEIGHT * height
	var limit := ArenaLayout.HALF_SIZE - WALL_KEEP
	if absf(p.x) > limit or absf(p.z) > limit or ArenaLayout.is_blocked(p, radius + 0.3):
		return false
	for offset in [Vector3.ZERO, Vector3(radius, 0, 0), Vector3(-radius, 0, 0), Vector3(0, 0, radius), Vector3(0, 0, -radius), Vector3(0, height, 0)]:
		if not BossScreen.on_screen(cam, p + offset):
			return false
	return true

## De preferência em cima na tela, a 6–8 m; se não couber, qualquer lado; por último, de 4 a 10 m.
static func pick_arrival_point(player_pos: Vector3, cam: Camera3D, height: float, rng: RandomNumberGenerator) -> Vector3:
	for ring in [[ARRIVAL_MIN, ARRIVAL_MAX, UP_HALF_ANGLE], [ARRIVAL_MIN, ARRIVAL_MAX, 180.0], [FALLBACK_MIN, FALLBACK_MAX, 180.0]]:
		var found := _ring_points(player_pos, cam, height, ring[0], ring[1], ring[2])
		if not found.is_empty():
			return found[rng.randi() % found.size()]
	return _last_resort(player_pos, height)

## Todos os pontos do anel que servem (varre o anel inteiro: num canto apertado sobram poucos).
static func _ring_points(player_pos: Vector3, cam: Camera3D, height: float, near: float, far: float, half_angle: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var angle := -half_angle
	while angle <= half_angle:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(angle)) # -Z é o "em cima" da tela
		var radius := near
		while radius <= far:
			var p := player_pos + dir * radius
			if arrival_ok(p, cam, height):
				out.append(p)
			radius += RADIUS_STEP
		angle += ANGLE_STEP
	return out

static func _last_resort(player_pos: Vector3, height: float) -> Vector3:
	var limit := ArenaLayout.HALF_SIZE - WALL_KEEP
	var p := player_pos + Vector3(0, 0, -ARRIVAL_MIN)
	p = Vector3(clampf(p.x, -limit, limit), 0.0, clampf(p.z, -limit, limit))
	var radius := GroundBreak.SLAB_RADIUS_PER_HEIGHT * height
	for i in 100:
		if not ArenaLayout.is_blocked(p, radius):
			break
		p = p.move_toward(Vector3.ZERO, 0.5)
	return p

func start(p_main: Node, boss_id: String) -> void:
	_main = p_main
	_id = boss_id
	spec = spec_of(boss_id)
	_rng.randomize()
	_seed = _rng.randi()
	_task = WorkerThreadPool.add_task(GroundBreak.prepare_into.bind(_prepared, spec.height, _seed))

## Morto e ainda caindo: a loja espera.
func boss_falling() -> bool:
	return is_instance_valid(boss) and boss.is_falling()

func bar_alpha() -> float:
	if _since_death >= 0.0:
		return maxf(0.0, 1.0 - _since_death / BAR_OUT)
	return clampf(_since_burst / BAR_IN, 0.0, 1.0) if is_instance_valid(boss) else 0.0

func bar_name() -> String:
	return spec.bar_name if spec != null else ""

## Vida do boss de 0 a 1, para a barra.
func health_ratio() -> float:
	return _ratio

## A fase fechou: a cratera some; o corpo dele termina a própria morte.
func clear() -> void:
	if is_instance_valid(ground):
		ground.clear()

## Troca de fase no meio: tira o boss e a terra na hora e devolve o mato.
func free_now() -> void:
	if is_instance_valid(boss):
		boss.free()
	if is_instance_valid(ground):
		ground.free()
	_main.arena.vegetation.restore_grass()
	set_process(false)
	queue_free() # o Godot não deixa um nó se apagar na hora de dentro dele mesmo

## Espera a thread das rachaduras (quase sempre já acabou). Obrigatório antes de a luta sair da cena.
func _wait_prepare() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

func _exit_tree() -> void:
	_wait_prepare()

func _process(delta: float) -> void:
	if _main == null:
		return
	_t += delta
	if not _opened and _t >= ARRIVAL_DELAY:
		_opened = true
		_open_ground()
	if _since_death >= 0.0:
		_since_death += delta
		_ratio = 0.0
	elif is_instance_valid(boss):
		_since_burst += delta
		_ratio = HudBossBar.fill(boss.hp, spec.max_hp)
	lag_ratio = maxf(_ratio, lerpf(lag_ratio, _ratio, 1.0 - exp(-delta * BAR_LAG_RATE)))

func _open_ground() -> void:
	var height := spec.height
	var point := pick_arrival_point(_main.player.global_position, _main.cam, height, _rng)
	ground = GroundBreak.new()
	add_child(ground)
	ground.burst.connect(_on_burst.bind(point))
	_wait_prepare()
	ground.start(_main, point, height, _seed, _prepared)

## O chão estourou: ele sai do buraco, a munição enche (a vida não) e o aviso aparece.
func _on_burst(point: Vector3) -> void:
	boss = BOSSES[_id].new()
	boss.setup(_main, _main.player)
	boss.position = point # antes de entrar na cena: nascer em cima do soldado arrastaria ele junto
	boss.killed.connect(_on_boss_killed)
	add_child(boss)
	_main.sfx.play_at(spec.arrival_sound, point, 4.0, 0.03)
	_main.hud.notify(spec.arrival_text, ARRIVAL_MESSAGE_TIME)
	var p: Player = _main.player
	p.refill_ammo()
	p.grenades = maxi(p.grenades, MIN_GRENADES)

func _on_boss_killed(_boss: Boss) -> void:
	_since_death = 0.0
	boss_killed.emit()
