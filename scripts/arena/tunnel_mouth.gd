class_name TunnelMouth
extends Node3D
## A boca de um túnel no muro, tomada pelo fungo: o modelo (painel de concreto velho colado no muro e poço aberto com
## escada, raízes, dentes e goela), a colisão, a lâmpada fraca da entrada que falha, o verde doente que vem de baixo e
## não falha, o fungo que pulsa, a névoa e os esporos que sobem do poço e o gemido de lá de baixo. Onde ela fica e as
## medidas vêm só do ArenaLayout (TUNNELS e TUNNEL_*); aqui ficam as luzes, a falha, o fungo, as partículas e o gemido.
## As luzes não dependem da hora do dia.

## Os nomes no modelo `boca_tunel.glb`.
const ENTRANCE_POINT := "PontoLuzEntrada"
const DEEP_POINT := "PontoLuzCorredor"
const BULB_NODE := "Lampada"
const BULB_MATERIAL := "LuzLampada"
const ROOTS_NODE := "Raizes" # raízes, veias, dentes e a goela
const FUNGUS_NODE := "Fungo" # as bolsas de esporo, os olhos e o que mais brilha
const METAL_MATERIAL := "Metal" # a grade: a ferrugem vem na cor dos vértices
const ORGANIC_NODES: Array[String] = ["Raizes", "Fungo"] # cada boca tem a sua cópia do material deles (o do pulso)
const NO_SHADOW_NODES: Array[String] = ["Raizes", "Fungo"] # sem sombra (as raízes são a maior parte dos triângulos), fora da junção das peças

## Camada de render só das peças da boca: a luz do corredor acende só ela (fica 2,4 m atrás do muro, do lado de fora, e não tem
## sombra: acendendo tudo pintaria de laranja a cara de fora do muro e a cerca). A 1 é a do jogo; a 2 é dos infectados e a 4 do soldado.
const MODEL_LIGHT_LAYER := 8

## A lâmpada da entrada é fraca e suja; quem manda é o verde que vem de baixo (a luz do corredor).
const ENTRANCE_COLOR := Color(0.88, 0.64, 0.34)
const ENTRANCE_ENERGY := 0.85
const ENTRANCE_RANGE := 4.2
const DEEP_COLOR := Color(0.46, 0.80, 0.12)
const DEEP_ENERGY := 1.6
const DEEP_RANGE := 2.7

## A falha da lâmpada da entrada (a do corredor não falha).
const FLICKER_GAP_MIN := 1.6
const FLICKER_GAP_MAX := 6.0
const FLICKER_BURST_MIN := 0.06
const FLICKER_BURST_MAX := 0.45
const FLICKER_LOW_MAX := 0.15

## O fungo: as raízes e a carne (veias fracas) e as bolsas que brilham. O relógio do pulso é o do jogo.
const ORGANIC_SHADER := preload("res://scripts/arena/tunnel_fungus.gdshader")
const FUNGUS_GLOW := 1.5 # a força do brilho das bolsas

## A névoa sai do pé da escada, sobe pelo poço e se desfaz na frente da boca.
const MIST_AMOUNT := 11
const MIST_POS := Vector3(0, -1.6, 0.9)
const MIST_BOX := Vector3(0.8, 0.3, 0.5)
const MIST_DIR := Vector3(0, 0.6, 1.0)
const MIST_SPEED_MIN := 0.3
const MIST_SPEED_MAX := 0.5
const MIST_LIFETIME := 6.0
const MIST_ALPHA := 0.5
const MIST_TINT := Color(0.72, 0.95, 0.60) # puxa a névoa do poço para o verde sujo (a do Rei é mais viva e anda com ele)

const SPORE_AMOUNT := 18
const SPORE_POS := Vector3(0, -1.0, 1.8)
const SPORE_BOX := Vector3(1.0, 0.9, 1.4)
const SPORE_SPEED_MIN := 0.1
const SPORE_SPEED_MAX := 0.25
const SPORE_LIFETIME := 6.0
const SPORE_ALPHA := 0.6

const GROAN_SOUND := "tunnel_groan"
const GROAN_GAP := 4.0 # no máximo um gemido a cada tanto, por boca (segundos de jogo)
const GROAN_DB := -8.0
const GROAN_POINT := Vector3(0, -1.0, 0.6) # na porta, lá embaixo

var row: Dictionary
var body: StaticBody3D
var entrance_light: OmniLight3D
var deep_light: OmniLight3D

var _flicker: LampFlicker
var _factor := 1.0 # a fração da luz da entrada agora (1,0 acesa)
var _shown_factor := -1.0 # o que já foi para a luz e para a lâmpada
var _clock := 0.0 # tempo de jogo: pausa junto com o mundo
var _last_groan := -GROAN_GAP
var _bulb_material: StandardMaterial3D
var _bulb_glow := 0.0
var _organic_materials: Array[ShaderMaterial] = []
var _pulse_offset := 0.0 # cada boca pulsa no seu tempo

## As malhas já juntadas, montadas uma vez e divididas pelas 4 bocas (chave -> ArrayMesh).
static var _merged_meshes := {}
## O modelo carregado, guardado aqui: sem isto o Godot solta a cena entre uma boca e outra e carrega tudo de novo, com malhas
## novas, e as bocas deixam de dividir as mesmas malhas.
static var _model_scene: PackedScene

## Põe a boca no lugar da linha da tabela e monta o resto. Chame antes de pôr o nó na cena.
func setup(p_row: Dictionary) -> void:
	row = p_row
	position = row["pos"]
	rotation_degrees.y = row["rot_y"]
	if _model_scene == null:
		_model_scene = load(ArenaLayout.TUNNEL_MODEL) as PackedScene
	var model := _model_scene.instantiate() as Node3D
	model.name = "Modelo"
	_show_rust(model)
	_merge_pieces(model)
	add_child(model)
	_build_collision()
	body.set_meta("mark", "concrete") # só o concreto do painel leva marca de tiro
	body.set_meta("mark_root", model)
	body.set_meta("mark_only", ["Concreto"])
	body.add_to_group(BulletMarks.GROUP)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers |= MODEL_LIGHT_LAYER # segue na camada 1 e entra na da luz do corredor
	entrance_light = _build_light(model, ENTRANCE_POINT, ENTRANCE_COLOR, ENTRANCE_ENERGY, ENTRANCE_RANGE)
	deep_light = _build_light(model, DEEP_POINT, DEEP_COLOR, DEEP_ENERGY, DEEP_RANGE)
	deep_light.light_cull_mask = MODEL_LIGHT_LAYER
	_own_bulb_material(model)
	_own_organic_materials(model)
	_cut_shadows(model)
	_build_mist()
	_build_spores()
	_flicker = LampFlicker.new(FLICKER_GAP_MIN, FLICKER_GAP_MAX, FLICKER_BURST_MIN, FLICKER_BURST_MAX, FLICKER_LOW_MAX)

func _process(delta: float) -> void:
	_clock += delta
	for mat in _organic_materials:
		mat.set_shader_parameter("pulse_time", _clock + _pulse_offset)
	_factor = _flicker.step(delta)
	if _factor == _shown_factor:
		return
	_shown_factor = _factor
	entrance_light.light_energy = ENTRANCE_ENERGY * _factor
	_bulb_material.emission_energy_multiplier = _bulb_glow * _factor

## O último valor da falha da lâmpada da entrada (1,0 = acesa).
func flicker_factor() -> float:
	return _factor

## Toca o gemido se já passou o tempo (de jogo) desde o último. Devolve se tocou.
func try_groan(sfx: Sfx) -> bool:
	if _clock - _last_groan < GROAN_GAP:
		return false
	_last_groan = _clock
	sfx.play_at(GROAN_SOUND, groan_position(), GROAN_DB)
	return true

func groan_position() -> Vector3:
	return to_global(GROAN_POINT)

# ---------------- montagem ----------------

## Cada superfície do modelo é uma chamada de desenho. As peças que usam o mesmo material (e a mesma regra de sombra) viram uma
## malha só, com os vértices já no lugar (o entulho entra nos degraus e passa a fazer sombra com eles). Ficam como estão o fungo
## e as raízes (NO_SHADOW_NODES) e a superfície da luz da lâmpada (cada boca troca o material dela); o metal da lâmpada entra no metal do resto.
## O concreto e as raízes já vêm do modelo numa malha só cada um.
func _merge_pieces(model: Node3D) -> void:
	var nodes: Array[MeshInstance3D] = []
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if not NO_SHADOW_NODES.has(String(n.name)):
			nodes.append(n as MeshInstance3D)
	var groups := {} # chave -> {"material", "shadow", "parts": [{"mesh", "surface", "xform", "node"}]}
	for node in nodes:
		var xform := _transform_in(model, node)
		for i in node.mesh.get_surface_count():
			var mat := node.get_active_material(i)
			if mat == null or mat.resource_name == BULB_MATERIAL:
				continue
			var key := "%d|%d" % [mat.get_instance_id(), node.cast_shadow]
			if not groups.has(key):
				groups[key] = {"material": mat, "shadow": node.cast_shadow, "parts": []}
			groups[key]["parts"].append({"mesh": node.mesh, "surface": i, "xform": xform, "node": node})
	var consumed := {} # nó -> as superfícies que já foram para uma malha junta
	for key in groups:
		var group: Dictionary = groups[key]
		var parts: Array = group["parts"]
		if parts.size() < 2:
			continue # sozinha, fica onde está
		var piece := MeshInstance3D.new()
		piece.name = "Junto_" + String(group["material"].resource_name)
		piece.mesh = _merged_mesh(key, group["material"], parts)
		piece.cast_shadow = group["shadow"]
		model.add_child(piece)
		for part in parts:
			var node: MeshInstance3D = part["node"]
			if not consumed.has(node):
				consumed[node] = []
			consumed[node].append(part["surface"])
	for node in consumed:
		var left: Array = []
		for i in node.mesh.get_surface_count():
			if not consumed[node].has(i):
				left.append(i)
		if left.is_empty():
			node.get_parent().remove_child(node)
			node.free()
		else:
			node.mesh = _subset_mesh(node.mesh, left)

## A malha que junta as superfícies de `parts` (cada uma com a sua posição no modelo). Montada uma vez só.
static func _merged_mesh(key: String, material: Material, parts: Array) -> ArrayMesh:
	if _merged_meshes.has(key):
		return _merged_meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		st.append_from(part["mesh"], part["surface"], part["xform"])
	st.set_material(material)
	var merged := st.commit()
	_merged_meshes[key] = merged
	return merged

## Uma cópia da malha só com as superfícies `left` (as que não foram para a malha junta). Montada uma vez só.
static func _subset_mesh(mesh: Mesh, left: Array) -> ArrayMesh:
	var key := "resto|%d|%s" % [mesh.get_instance_id(), str(left)]
	if _merged_meshes.has(key):
		return _merged_meshes[key]
	var out := ArrayMesh.new()
	for s in left:
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), mesh.surface_get_arrays(s))
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	_merged_meshes[key] = out
	return out

## A posição de `node` dentro de `model` (os nós do modelo ainda não estão na cena).
static func _transform_in(model: Node3D, node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != model and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

## O painel segura tiro e granada como o muro; o poço é baixo (o tiro sai a 1,35 m e passa por cima), mas segura o
## soldado, os infectados e a granada.
func _build_collision() -> void:
	body = StaticBody3D.new()
	body.name = "Colisao"
	body.collision_layer = Arena.WALL_COLLISION_LAYER
	body.collision_mask = 0
	body.set_meta("surface", "stone") # tiro no painel faz poeira e lascas
	add_child(body)
	var panel_height := ArenaLayout.WALL_HEIGHT + Arena.WALL_COLLISION_EXTRA_HEIGHT
	_add_box(Vector3(ArenaLayout.TUNNEL_WIDTH, panel_height, ArenaLayout.TUNNEL_PANEL_DEPTH), 0.0)
	var pit_depth := ArenaLayout.TUNNEL_DEPTH - ArenaLayout.TUNNEL_PANEL_DEPTH
	_add_box(Vector3(ArenaLayout.TUNNEL_WIDTH, ArenaLayout.TUNNEL_PIT_HEIGHT, pit_depth), ArenaLayout.TUNNEL_PANEL_DEPTH)

## Uma caixa com o pé no chão, começando em `z_start` e indo para dentro da arena.
func _add_box(size: Vector3, z_start: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0.0, size.y / 2.0, z_start + size.z / 2.0)
	body.add_child(cs)

func _build_light(model: Node3D, point_name: String, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "Luz" + point_name
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.0
	l.shadow_enabled = false
	l.position = (model.find_child(point_name, true, false) as Node3D).position
	add_child(l)
	return l

## O importador traz a cor dos vértices do metal, mas não liga o uso dela (o material é o mesmo para as 4 bocas).
func _show_rust(model: Node3D) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as StandardMaterial3D
			if mat != null and mat.resource_name == METAL_MATERIAL:
				mat.vertex_color_use_as_albedo = true

## A lâmpada da entrada apaga junto com a luz: cada boca tem a sua cópia do material.
func _own_bulb_material(model: Node3D) -> void:
	var bulb := model.find_child(BULB_NODE, true, false) as MeshInstance3D
	for i in bulb.mesh.get_surface_count():
		var mat := bulb.get_active_material(i) as StandardMaterial3D
		if mat != null and mat.resource_name == BULB_MATERIAL:
			_bulb_material = mat.duplicate() as StandardMaterial3D
			_bulb_glow = _bulb_material.emission_energy_multiplier
			bulb.set_surface_override_material(i, _bulb_material)

## Troca o material das raízes e das bolsas pelo shader que pulsa: cada boca com a sua cópia e o seu tempo.
func _own_organic_materials(model: Node3D) -> void:
	_pulse_offset = float(absi(String(row["id"]).hash()) % 1000) * 0.01
	for node_name in ORGANIC_NODES:
		var node := model.find_child(node_name, true, false) as MeshInstance3D
		var mat := ShaderMaterial.new()
		mat.shader = ORGANIC_SHADER
		mat.resource_name = node.get_active_material(0).resource_name
		var shine := 1.0 if node_name == FUNGUS_NODE else 0.0
		mat.set_shader_parameter("shine", shine)
		mat.set_shader_parameter("glow", FUNGUS_GLOW)
		mat.set_shader_parameter("pulse_time", _pulse_offset)
		node.set_surface_override_material(0, mat)
		_organic_materials.append(mat)

func _cut_shadows(model: Node3D) -> void:
	for n in NO_SHADOW_NODES:
		(model.find_child(n, true, false) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_mist() -> void:
	var p := SporeFog.wisp_emitter(MIST_AMOUNT, MIST_ALPHA)
	p.name = "Nevoa"
	p.position = MIST_POS
	p.direction = MIST_DIR.normalized()
	p.initial_velocity_min = MIST_SPEED_MIN
	p.initial_velocity_max = MIST_SPEED_MAX
	p.color = p.color * MIST_TINT
	_emit_from_box(p, MIST_BOX, MIST_LIFETIME)

func _build_spores() -> void:
	var p := SporeFog.spore_emitter(SPORE_AMOUNT, SPORE_ALPHA)
	p.name = "Esporos"
	p.position = SPORE_POS
	p.initial_velocity_min = SPORE_SPEED_MIN
	p.initial_velocity_max = SPORE_SPEED_MAX
	_emit_from_box(p, SPORE_BOX, SPORE_LIFETIME)

## As partículas saem de uma caixa e já começam cheias (preprocess = a vida inteira).
func _emit_from_box(p: CPUParticles3D, box: Vector3, lifetime: float) -> void:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.lifetime = lifetime
	p.preprocess = lifetime
	add_child(p)
