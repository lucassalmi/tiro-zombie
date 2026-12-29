class_name GroundHazard
extends Node3D
## Um pedaço de chão que queima (a poça do molotov; a nuvem do estourador). Só cuida do dano: o que se vê é
## de quem a criou. Duas no mesmo lugar não somam: vale a mais forte.
## Fica no `main.world` e anda no `_physics_process`, então pausa junto com o jogo.

const GROUP := "ground_hazards"
const TICK := 0.25 # de quanto em quanto tempo o infectado dentro é marcado

var radius := 0.0
var life := 0.0
var infected_dps := 0.0 # 0 = não fere infectados
var boss_dps := 0.0
var player_dps := 0.0
var afterburn := 0.0 # s que o infectado continua em chamas depois de sair, com metade da força
var main: Node

var _age := 0.0
var _until_tick := 0.0

func setup(p_main: Node, p_radius: float, p_life: float, p_infected: float, p_boss: float, p_player: float, p_afterburn: float) -> void:
	main = p_main
	radius = p_radius
	life = p_life
	infected_dps = p_infected
	boss_dps = p_boss
	player_dps = p_player
	afterburn = p_afterburn

func _ready() -> void:
	add_to_group(GROUP)

## Dentro da poça, medido no chão; `extra` é a largura de um corpo grande.
func covers(point: Vector3, extra := 0.0) -> bool:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length() <= radius + extra

func _physics_process(delta: float) -> void:
	_until_tick -= delta
	if _until_tick <= 0.0:
		_until_tick += TICK
		_mark_infected()
	_burn_bosses(delta)
	_burn_soldier(delta)
	_age += delta
	if _age >= life:
		remove_from_group(GROUP)
		queue_free()

## A lista é uma cópia: o infectado que morre no meio sai dela sem atrapalhar o resto.
func _mark_infected() -> void:
	if infected_dps <= 0.0:
		return
	for z: Zombie in get_tree().get_nodes_in_group("zombies"):
		if covers(z.global_position):
			z.catch_fire(infected_dps, TICK, afterburn)

func _burn_bosses(delta: float) -> void:
	if boss_dps <= 0.0:
		return
	for b: Boss in get_tree().get_nodes_in_group(Boss.GROUP):
		if covers(b.global_position, b.spec.capsule_radius) and _strongest_on(b.global_position, &"boss_dps", b.spec.capsule_radius):
			b.burn_damage(boss_dps * delta)

func _burn_soldier(delta: float) -> void:
	var player: Player = main.player
	if player_dps <= 0.0 or main.campaign.state == "won": # depois de ganhar, nada tira a vitória
		return
	if covers(player.global_position) and _strongest_on(player.global_position, &"player_dps"):
		player.burn(player_dps * delta)

## Verdadeiro se nenhuma outra poça em cima deste ponto é mais forte (empate: a primeira).
func _strongest_on(point: Vector3, key: StringName, extra := 0.0) -> bool:
	var mine: float = get(key)
	var passed_me := false
	for other: GroundHazard in get_tree().get_nodes_in_group(GROUP):
		if other == self:
			passed_me = true
			continue
		if not other.covers(point, extra):
			continue
		var theirs: float = other.get(key)
		if theirs > mine or (theirs == mine and not passed_me):
			return false
	return true
