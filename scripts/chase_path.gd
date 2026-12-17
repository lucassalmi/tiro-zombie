class_name ChasePath
extends RefCounted
## O caminho até o soldado, usado pelos infectados e pelo Abominação: reto, e só contorna quando há
## obstáculo no meio (com o NavigationAgent3D do corpo).

const REPATH_INTERVAL := 0.3 # de quanto em quanto tempo refaz o caminho (cada um começa com um atraso diferente)
const STRAIGHT_PATH_POINTS := 2 # caminho com até 2 pontos = reto até o soldado

var _body: CharacterBody3D
var _agent: NavigationAgent3D
var _repath_t := randf_range(0.0, REPATH_INTERVAL)

static func attach(body: CharacterBody3D) -> ChasePath:
	var path := ChasePath.new()
	path._body = body
	path._agent = NavigationAgent3D.new()
	path._agent.avoidance_enabled = false
	path._agent.path_desired_distance = 0.6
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
	if _repath_t <= 0.0:
		_repath_t = REPATH_INTERVAL
		_agent.target_position = goal
	var next_point := _agent.get_next_path_position() # também atualiza o caminho depois de mudar o alvo
	if _agent.get_current_navigation_path().size() <= STRAIGHT_PATH_POINTS:
		return straight
	var next := next_point - _body.global_position
	next.y = 0.0
	if next.length() < 0.05:
		return straight
	return next.normalized()
