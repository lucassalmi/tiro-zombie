class_name ArenaNavigation
extends NavigationRegion3D
## Mapa de navegação da arena, gerado a partir das colisões fixas (camada 1).
## Os zumbis só usam o mapa quando há obstáculo no caminho.

# em casas inteiras de CELL_SIZE: o motor arredondava 0,6 e 1,8 para cima (e avisava); o mapa é o mesmo
const AGENT_RADIUS := 0.75 # zumbi (0,38) + folga
const AGENT_HEIGHT := 2.0
const CELL_SIZE := 0.25
const COLLISION_MASK := 1
const PROBE_A := Vector3(-1, 0, 1) # dois pontos livres no meio do mapa, para provar que o mapa já funciona
const PROBE_B := Vector3(1, 0, -1)

var _ready_latched := false
var _generation := 0 # cada refazer soma 1: o resultado de um refazer velho nunca cobre um novo

func _new_mesh() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = COLLISION_MASK
	nm.agent_radius = AGENT_RADIUS
	nm.agent_height = AGENT_HEIGHT
	nm.cell_size = CELL_SIZE
	nm.cell_height = CELL_SIZE
	return nm

func bake_now() -> void:
	_generation += 1
	_ready_latched = false
	var nm := _new_mesh()
	var data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, data, get_parent())
	NavigationServer3D.bake_from_source_geometry_data(nm, data)
	navigation_mesh = nm

## Refaz o caminho sem travar o jogo. A leitura da arena é na linha principal; a conta pesada, em outra.
## `obstruction` é a pegada do helicóptero pousado: entra como obstáculo projetado, e o `false` é de propósito, para
## o raio dos infectados (AGENT_RADIUS) ser somado em volta (eles passam a 0,75 m do casco em vez de raspar nele).
func bake_async(obstruction := PackedVector3Array(), obstruction_height := 0.0) -> void:
	_generation += 1
	_ready_latched = false
	var gen := _generation
	var nm := _new_mesh()
	var data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, data, get_parent())
	if not obstruction.is_empty():
		data.add_projected_obstruction(obstruction, 0.0, obstruction_height, false)
	NavigationServer3D.bake_from_source_geometry_data_async(nm, data, _baked.bind(nm, gen))

## O aviso de "pronto" pode vir de outra linha: o resultado entra na linha principal.
func _baked(nm: NavigationMesh, gen: int) -> void:
	_apply_baked.call_deferred(nm, gen)

## Só entra o resultado da geração atual, e só se a região ainda existe (recarregar a cena no meio não dá erro).
func _apply_baked(nm: NavigationMesh, gen: int) -> void:
	if gen != _generation or not is_inside_tree():
		return
	navigation_mesh = nm

## Pronto = tem polígonos e o servidor de navegação já juntou o mapa (testado com um caminho de prova).
## Depois de pronto, fica pronto (não repete a prova).
func is_ready() -> bool:
	if _ready_latched:
		return true
	if navigation_mesh == null or navigation_mesh.get_polygon_count() == 0:
		return false
	var map := get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	if NavigationServer3D.map_get_path(map, PROBE_A, PROBE_B, true).is_empty():
		return false
	_ready_latched = true
	return true
