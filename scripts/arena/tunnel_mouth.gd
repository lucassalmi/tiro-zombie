class_name TunnelMouth
extends Node3D
## A boca de um túnel no muro: o modelo (painel colado no muro e poço aberto com escada), a colisão, a luz da entrada que
## falha e a do corredor que não falha, o fungo que brilha, a névoa e os esporos que sobem do poço e o gemido de lá
## de baixo. Onde ela fica e as medidas vêm só do ArenaLayout (TUNNELS e TUNNEL_*); aqui ficam as luzes, a falha, o fungo,
## as partículas e o gemido. As luzes não dependem da hora do dia.

## Os nomes no modelo `boca_tunel.glb`.
const ENTRANCE_POINT := "PontoLuzEntrada"
const DEEP_POINT := "PontoLuzCorredor"
const BULB_NODE := "Lampada"
const BULB_MATERIAL := "LuzLampada"
const FUNGUS_NODE := "Fungo"
const NO_SHADOW_NODES: Array[String] = ["Fungo", "Entulho"]

const LIGHT_COLOR := Color(1.0, 0.70, 0.36)
const ENTRANCE_ENERGY := 1.4
const ENTRANCE_RANGE := 4.0
const DEEP_ENERGY := 1.2
const DEEP_RANGE := 3.5

## A falha da lâmpada da entrada (a do corredor não falha).
const FLICKER_GAP_MIN := 3.0
const FLICKER_GAP_MAX := 9.0
const FLICKER_BURST_MIN := 0.06
const FLICKER_BURST_MAX := 0.4
const FLICKER_LOW_MAX := 0.25

const FUNGUS_GLOW := 1.0 # multiplica o brilho do fungo que vem no modelo

## A névoa sai do pé da escada, sobe pelo poço e se desfaz na frente da boca.
const MIST_AMOUNT := 8
const MIST_POS := Vector3(0, -1.6, 0.9)
const MIST_BOX := Vector3(0.8, 0.3, 0.5)
const MIST_DIR := Vector3(0, 0.6, 1.0)
const MIST_SPEED_MIN := 0.3
const MIST_SPEED_MAX := 0.5
const MIST_LIFETIME := 6.0
const MIST_ALPHA := 0.5

const SPORE_AMOUNT := 12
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

## Põe a boca no lugar da linha da tabela e monta o resto. Chame antes de pôr o nó na cena.
func setup(p_row: Dictionary) -> void:
	row = p_row
	position = row["pos"]
	rotation_degrees.y = row["rot_y"]
	var model := (load(ArenaLayout.TUNNEL_MODEL) as PackedScene).instantiate() as Node3D
	model.name = "Modelo"
	add_child(model)
	_build_collision()
	entrance_light = _build_light(model, ENTRANCE_POINT, ENTRANCE_ENERGY, ENTRANCE_RANGE)
	deep_light = _build_light(model, DEEP_POINT, DEEP_ENERGY, DEEP_RANGE)
	_own_bulb_material(model)
	_own_fungus_material(model)
	_cut_shadows(model)
	_build_mist()
	_build_spores()
	_flicker = LampFlicker.new(FLICKER_GAP_MIN, FLICKER_GAP_MAX, FLICKER_BURST_MIN, FLICKER_BURST_MAX, FLICKER_LOW_MAX)

func _process(delta: float) -> void:
	_clock += delta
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

func _build_light(model: Node3D, point_name: String, energy: float, light_range: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "Luz" + point_name
	l.light_color = LIGHT_COLOR
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.0
	l.shadow_enabled = false
	l.position = (model.find_child(point_name, true, false) as Node3D).position
	add_child(l)
	return l

## A lâmpada da entrada apaga junto com a luz: cada boca tem a sua cópia do material.
func _own_bulb_material(model: Node3D) -> void:
	var bulb := model.find_child(BULB_NODE, true, false) as MeshInstance3D
	for i in bulb.mesh.get_surface_count():
		var mat := bulb.get_active_material(i) as StandardMaterial3D
		if mat != null and mat.resource_name == BULB_MATERIAL:
			_bulb_material = mat.duplicate() as StandardMaterial3D
			_bulb_glow = _bulb_material.emission_energy_multiplier
			bulb.set_surface_override_material(i, _bulb_material)

func _own_fungus_material(model: Node3D) -> void:
	var fungus := model.find_child(FUNGUS_NODE, true, false) as MeshInstance3D
	var mat := fungus.get_active_material(0).duplicate() as StandardMaterial3D
	mat.emission_energy_multiplier *= FUNGUS_GLOW
	fungus.set_surface_override_material(0, mat)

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
