class_name ArenaNavigation
extends NavigationRegion3D
## Mapa de navegação da arena, gerado a partir das colisões fixas (camada 1).
## Os zumbis só usam o mapa quando há obstáculo no caminho.

const AGENT_RADIUS := 0.6 # zumbi (0,38) + folga
const AGENT_HEIGHT := 1.8
const CELL_SIZE := 0.25
const COLLISION_MASK := 1
const PROBE_A := Vector3(-1, 0, 1) # dois pontos livres no meio do mapa, para provar que o mapa já funciona
const PROBE_B := Vector3(1, 0, -1)

var _ready_latched := false

func bake_now() -> void:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = COLLISION_MASK
	nm.agent_radius = AGENT_RADIUS
	nm.agent_height = AGENT_HEIGHT
	nm.cell_size = CELL_SIZE
	nm.cell_height = CELL_SIZE
	var data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, data, get_parent())
	NavigationServer3D.bake_from_source_geometry_data(nm, data)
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
