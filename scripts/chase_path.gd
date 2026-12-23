class_name ChasePath
extends RefCounted
## O caminho até o soldado, usado pelos infectados e pelo Abominação: reto, e só contorna quando há
## obstáculo no meio (com o NavigationAgent3D do corpo).

const REPATH_INTERVAL := 0.3 # de quanto em quanto tempo refaz o caminho (cada um começa com um atraso diferente)
const STRAIGHT_PATH_POINTS := 2 # caminho com até 2 pontos = reto até o soldado
# Com um obstáculo comprido no meio, os dois lados quase empatam e o caminho troca de lado a cada refazer: o corpo
# fica indo e voltando para sempre. Se o caminho refeito manda voltar várias vezes seguidas, guarda um e segue.
const TURN_BACK := -0.25 # cosseno entre o rumo de antes e o do caminho refeito: abaixo disto é voltar
const TURNS_TO_COMMIT := 3 # tantas voltas dentro de TURNS_TIME
const TURNS_TIME := 2.0
const COMMIT_TIME := 4.0 # s seguindo o mesmo caminho: dá para passar da ponta do obstáculo
const COMMIT_GOAL_MOVE := 4.0 # m: o soldado saiu de onde estava, o caminho guardado não vale mais

var _body: CharacterBody3D
var _agent: NavigationAgent3D
var _repath_t := randf_range(0.0, REPATH_INTERVAL)
var _heading := Vector3.ZERO # o rumo que o último caminho refeito mandou
var _turns := 0
var _turns_t := 0.0
var _commit_t := 0.0

static func attach(body: CharacterBody3D) -> ChasePath:
	var path := ChasePath.new()
	path._body = body
	path._agent = NavigationAgent3D.new()
	path._agent.avoidance_enabled = false
	path._agent.path_desired_distance = 0.6
	path._agent.path_height_offset = 0.5 # o mapa fica 0,5 m acima do chão: sem isto o ponto só conta a 0,33 m, e a fila embola nele
	path._agent.target_desired_distance = 0.5
	body.add_child(path._agent)
	return path

## Direção em que o corpo anda até `goal`. Sem malha pronta (ou sem obstáculo no meio), em linha reta.
func direction(main: Node, goal: Vector3, delta: float) -> Vector3:
	var straight := goal - _body.global_position
	straight.y = 0.0
	if straight.length() < 0.001:
		return Vector3.ZERO
	straight = straight.normalized()
	var arena = main.get("arena") if main != null else null
	if arena == null or arena.navigation == null or not arena.navigation.is_ready():
		return straight
	_repath_t -= delta
	_commit_t -= delta
	_turns_t -= delta
	if _commit_t > 0.0 and goal.distance_to(_agent.target_position) > COMMIT_GOAL_MOVE:
		_commit_t = 0.0
	var repath := _repath_t <= 0.0 and _commit_t <= 0.0
	if repath:
		_repath_t = REPATH_INTERVAL
		_agent.target_position = goal
	var next_point := _agent.get_next_path_position() # também atualiza o caminho depois de mudar o alvo
	var around := _agent.get_current_navigation_path().size() > STRAIGHT_PATH_POINTS
	var next := next_point - _body.global_position
	next.y = 0.0
	var dir := next.normalized() if around and next.length() >= 0.05 else straight
	if repath:
		_count_turn(dir, around)
	return dir

## Conta as vezes em que o caminho refeito mandou voltar; na terceira seguida, o atual é guardado.
func _count_turn(dir: Vector3, around: bool) -> void:
	if _turns_t <= 0.0:
		_turns = 0
	if dir.dot(_heading) < TURN_BACK:
		if _turns == 0:
			_turns_t = TURNS_TIME
		_turns += 1
	_heading = dir
	if _turns >= TURNS_TO_COMMIT and around:
		_turns = 0
		_commit_t = COMMIT_TIME
