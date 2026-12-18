extends "res://tools/tests/test_base.gd"
## A boca do túnel dentro do jogo: modelo no lugar, colisão (painel segura tiro, poço baixo deixa passar), luzes que não
## dependem da hora, a lâmpada que falha, fungo e partículas, o gemido de 4 em 4 s (só de jogo) e a granada no poço.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const EPS := 0.001
const SHOT_HEIGHT := 1.35 # de onde o tiro sai
const GROAN_FRAMES := 240 # 4,0 s
const MAX_DRAW_UNITS := 8 # superfícies de uma boca (cada uma é uma chamada de desenho); o modelo cru tem 16

var main: Node
var tunnels: Array[TunnelMouth]
var groans: Array[String] = []

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_boca_tunel.txt" # nunca o recorde de verdade
	root.add_child(main)
	main.start_phase(1)
	main.pending = 0
	await _frames(5)
	tunnels = main.arena.tunnels
	main.sfx.played.connect(func(sound: String, _positional: bool) -> void: groans.append(sound))
	_test_built()
	_test_merged_pieces()
	_test_deep_light_reach()
	_test_collision_shapes()
	await _test_shots()
	await _test_lights()
	await _test_flicker()
	await _test_daylight()
	_test_no_shadow_and_particles()
	await _test_groan()
	await _test_pause()
	await _test_grenade_in_pit()
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _side(t: Dictionary) -> Vector3:
	var d := ArenaLayout.tunnel_dir(t)
	return Vector3(d.z, 0, -d.x)

# ---------------- montada ----------------

func _test_built() -> void:
	check(tunnels.size() == 4, "quatro bocas na arena (%d)" % tunnels.size())
	for i in tunnels.size():
		var row: Dictionary = ArenaLayout.TUNNELS[i]
		var m := tunnels[i]
		check(m.name == row["id"], "%s: o nó leva o id da linha" % row["id"])
		check(m.global_position.distance_to(row["pos"]) < EPS, "%s: na posição da linha" % row["id"])
		check(absf(wrapf(rad_to_deg(m.rotation.y) - float(row["rot_y"]), -180.0, 180.0)) < 0.01, "%s: com o giro da linha" % row["id"])
		check(_has_material(m, "Concreto"), "%s: o modelo tem o concreto (o painel e as muretas)" % row["id"])
		check(m.find_child(TunnelMouth.ENTRANCE_POINT, true, false) != null and m.find_child(TunnelMouth.DEEP_POINT, true, false) != null, "%s: e os dois pontos de luz" % row["id"])
		check(m.get_parent() == main.arena or main.world.is_ancestor_of(m), "%s: dentro do mundo, que pausa com o jogo" % row["id"])

func _has_material(node: Node, material_name: String) -> bool:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var mat := (mi as MeshInstance3D).get_active_material(i)
			if mat != null and mat.resource_name == material_name:
				return true
	return false

## O que há de desenho num modelo: quantas superfícies (cada uma é uma chamada de desenho), triângulos, se tem normal e UV e a caixa
## que envolve os vértices (já no lugar do modelo), tudo por material, e as chaves (material + sombra) de cada superfície.
func _inventory(model: Node3D) -> Dictionary:
	var units := 0
	var tris := {}
	var has_uv := {}
	var has_normal := {}
	var boxes := {}
	var keys := []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var node := mi as MeshInstance3D
		for i in node.mesh.get_surface_count():
			var mat := node.get_active_material(i)
			var arrays := node.mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in verts:
				var p := node.transform * v
				var b: AABB = boxes.get(mat.resource_name, AABB(p, Vector3.ZERO))
				boxes[mat.resource_name] = b.expand(p)
			var index = arrays[Mesh.ARRAY_INDEX]
			var count: int = (index.size() if index != null and index.size() > 0 else verts.size()) / 3
			var nm := mat.resource_name
			tris[nm] = int(tris.get(nm, 0)) + count
			has_uv[nm] = arrays[Mesh.ARRAY_TEX_UV] != null
			has_normal[nm] = arrays[Mesh.ARRAY_NORMAL] != null
			keys.append("%d|%d" % [mat.get_instance_id(), node.cast_shadow])
			units += 1
	return {"units": units, "tris": tris, "uv": has_uv, "normal": has_normal, "boxes": boxes, "keys": keys}

## Cada superfície da boca é uma chamada de desenho: as peças que usam o mesmo material (e a mesma regra de sombra) viram uma
## malha só, sem perder triângulo, UV, normal nem um centímetro do tamanho, e as 4 bocas dividem as mesmas malhas.
func _test_merged_pieces() -> void:
	var original := (load(ArenaLayout.TUNNEL_MODEL) as PackedScene).instantiate() as Node3D
	var want := _inventory(original)
	original.free()
	check(int(want["units"]) == 16, "o modelo cru tem 16 superfícies (%d)" % int(want["units"]))
	var mesh_ids := {}
	for m in tunnels:
		var got := _inventory(m.get_node("Modelo") as Node3D)
		var id := String(m.name)
		check(int(got["units"]) <= MAX_DRAW_UNITS, "%s: no máximo %d superfícies (%d)" % [id, MAX_DRAW_UNITS, int(got["units"])])
		check(got["tris"] == want["tris"], "%s: os mesmos triângulos por material (%s)" % [id, str(got["tris"])])
		check(got["uv"] == want["uv"] and got["normal"] == want["normal"], "%s: com UV e normal onde havia" % id)
		for nm in want["boxes"]:
			var wb: AABB = want["boxes"][nm]
			var gb: AABB = got["boxes"].get(nm, AABB())
			check(gb.position.distance_to(wb.position) < EPS and gb.size.distance_to(wb.size) < EPS, "%s: %s fica no mesmo lugar e do mesmo tamanho (%s)" % [id, nm, str(gb)])
		var keys: Array = got["keys"]
		var seen := {}
		var repeated := 0
		for k in keys:
			repeated += 1 if seen.has(k) else 0
			seen[k] = true
		check(repeated == 0, "%s: nenhum material repetido com a mesma sombra (%d repetidos)" % [id, repeated])
		var joined := 0
		var joined_cast := 0
		for mi in (m.get_node("Modelo") as Node3D).find_children("*", "MeshInstance3D", true, false):
			mesh_ids[(mi as MeshInstance3D).mesh.get_instance_id()] = true
			if String(mi.name).begins_with("Junto_"):
				joined += 1
				joined_cast += 1 if (mi as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON else 0
		check(joined == 3 and joined_cast == joined, "%s: 3 malhas juntas (degrau, concreto e metal), todas projetam sombra como antes (%d de %d)" % [id, joined_cast, joined])
	check(mesh_ids.size() <= MAX_DRAW_UNITS, "as 4 bocas dividem as mesmas malhas (%d malhas no total)" % mesh_ids.size())

## A luz do corredor fica 2,4 m para trás do muro (do lado de fora da arena) e não tem sombra: se acendesse tudo, pintaria de
## laranja a cara de fora do muro e a cerca. Ela só acende as peças da própria boca.
func _test_deep_light_reach() -> void:
	for m in tunnels:
		var id := String(m.name)
		var mask := m.deep_light.light_cull_mask
		check(mask != 0 and mask & 1 == 0, "%s: a luz do corredor não acende a camada normal do jogo (máscara %d)" % [id, mask])
		var model_meshes := 0
		var model_ok := 0
		for mi in (m.get_node("Modelo") as Node3D).find_children("*", "MeshInstance3D", true, false):
			model_meshes += 1
			var layers := (mi as MeshInstance3D).layers
			model_ok += 1 if layers & mask != 0 and layers & 1 != 0 else 0
		check(model_meshes > 0 and model_ok == model_meshes, "%s: todas as peças da boca recebem a luz do corredor e seguem na camada normal (%d de %d)" % [id, model_ok, model_meshes])
		check(m.entrance_light.light_cull_mask & 1 != 0, "%s: a luz da entrada segue acendendo a arena" % id)
	var mask := tunnels[0].deep_light.light_cull_mask
	var walls := 0
	var wall_hit := 0
	var other_hit := 0
	for child in main.arena.get_children():
		if child is StaticBody3D:
			for mi in child.find_children("*", "MeshInstance3D", true, false):
				walls += 1
				wall_hit += 1 if (mi as MeshInstance3D).layers & mask != 0 else 0
	for g in main.arena.find_children("*", "GeometryInstance3D", true, false):
		var node := g as GeometryInstance3D
		if not tunnels.any(func(t: TunnelMouth) -> bool: return t.is_ancestor_of(node)) and node.layers & mask != 0:
			other_hit += 1
	var fence := main.arena.find_child("Fence", true, false) as GeometryInstance3D
	check(walls >= 4 and wall_hit == 0, "a luz do corredor não acende os muros nem os obstáculos (%d peças sólidas achadas, %d acesas)" % [walls, wall_hit])
	check(fence != null and fence.layers & mask == 0, "nem a cerca em cima do muro")
	check(other_hit == 0, "e nenhuma outra peça da arena (chão, mato, obstáculos...): %d acesas" % other_hit)

func _test_collision_shapes() -> void:
	for m in tunnels:
		var body := m.body
		check(body.collision_layer == Arena.WALL_COLLISION_LAYER and body.collision_mask == 0, "%s: colisão na camada do muro, sem máscara" % m.name)
		check(body.get_meta("surface", "") == "stone", "%s: tiro faz poeira e lascas" % m.name)
		var boxes: Array[Vector3] = []
		for c in body.get_children():
			if c is CollisionShape3D:
				boxes.append(((c as CollisionShape3D).shape as BoxShape3D).size)
		check(boxes.size() == 2, "%s: duas caixas de colisão (%d)" % [m.name, boxes.size()])
		if boxes.size() == 2:
			var panel := Vector3(ArenaLayout.TUNNEL_WIDTH, ArenaLayout.WALL_HEIGHT + Arena.WALL_COLLISION_EXTRA_HEIGHT, ArenaLayout.TUNNEL_PANEL_DEPTH)
			var pit := Vector3(ArenaLayout.TUNNEL_WIDTH, ArenaLayout.TUNNEL_PIT_HEIGHT, ArenaLayout.TUNNEL_DEPTH - ArenaLayout.TUNNEL_PANEL_DEPTH)
			check(boxes[0].distance_to(panel) < EPS and boxes[1].distance_to(pit) < EPS, "%s: painel %s e poço %s (%s e %s)" % [m.name, str(panel), str(pit), str(boxes[0]), str(boxes[1])])

# ---------------- tiro ----------------

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return main.get_world_3d().direct_space_state.intersect_ray(q)

func _test_shots() -> void:
	await physics_frame
	await physics_frame
	for m in tunnels:
		var t: Dictionary = ArenaLayout.TUNNELS[tunnels.find(m)]
		var pos: Vector3 = t["pos"]
		var d := ArenaLayout.tunnel_dir(t)
		var side := _side(t)
		var along_high := _ray(pos + d * 2.0 - side * 5.0 + Vector3(0, SHOT_HEIGHT, 0), pos + d * 2.0 + side * 5.0 + Vector3(0, SHOT_HEIGHT, 0))
		check(along_high.is_empty() or along_high["collider"] != m.body, "%s: o tiro rente ao muro a 1,35 m passa por cima do poço" % m.name)
		var along_low := _ray(pos + d * 2.0 - side * 5.0 + Vector3(0, 0.4, 0), pos + d * 2.0 + side * 5.0 + Vector3(0, 0.4, 0))
		check(not along_low.is_empty() and along_low["collider"] == m.body, "%s: a 0,4 m o poço segura" % m.name)
		var toward := _ray(pos + d * 6.0 + Vector3(0, SHOT_HEIGHT, 0), pos - d * 0.3 + Vector3(0, SHOT_HEIGHT, 0))
		check(not toward.is_empty() and toward["collider"] == m.body, "%s: o tiro de frente bate na boca" % m.name)
		if not toward.is_empty():
			var depth: float = ((toward["position"] as Vector3) - pos).dot(d)
			check(absf(depth - ArenaLayout.TUNNEL_PANEL_DEPTH) < 0.02, "%s: bate no painel, a %.2f m do muro" % [m.name, depth])

# ---------------- luzes ----------------

func _test_lights() -> void:
	for m in tunnels:
		var entrance := m.find_child(TunnelMouth.ENTRANCE_POINT, true, false) as Node3D
		var deep := m.find_child(TunnelMouth.DEEP_POINT, true, false) as Node3D
		check(m.entrance_light.global_position.distance_to(entrance.global_position) < 0.01, "%s: a luz da entrada no ponto do modelo" % m.name)
		check(m.deep_light.global_position.distance_to(deep.global_position) < 0.01, "%s: a luz do corredor no ponto do modelo" % m.name)
		for l in [m.entrance_light, m.deep_light]:
			check(not (l as OmniLight3D).shadow_enabled and (l as OmniLight3D).light_color.is_equal_approx(TunnelMouth.LIGHT_COLOR), "%s: sem sombra e cor âmbar" % m.name)
		check(is_equal_approx(m.entrance_light.omni_range, TunnelMouth.ENTRANCE_RANGE) and is_equal_approx(m.deep_light.omni_range, TunnelMouth.DEEP_RANGE), "%s: os alcances das const" % m.name)
	var steady := true
	for i in 1800: # 30 s
		await process_frame
		for m in tunnels:
			if not is_equal_approx(m.deep_light.light_energy, TunnelMouth.DEEP_ENERGY):
				steady = false
	check(steady, "a luz do corredor não falha em 30 s")

func _bulb_material(m: TunnelMouth) -> StandardMaterial3D:
	var mi := m.find_child(TunnelMouth.BULB_NODE, true, false) as MeshInstance3D
	for i in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(i)
		if mat != null and mat.resource_name == TunnelMouth.BULB_MATERIAL:
			return mat as StandardMaterial3D
	return null

func _test_flicker() -> void:
	var m := tunnels[0]
	var low := 0
	var full := 0
	var follows := true
	var bulb_follows := true
	var bulb := _bulb_material(m)
	var base_glow := _model_bulb_glow()
	for i in 3600: # 60 s
		await process_frame
		var f := m.flicker_factor()
		low += 1 if f < 0.5 else 0
		full += 1 if f == 1.0 else 0
		if not is_equal_approx(m.entrance_light.light_energy, TunnelMouth.ENTRANCE_ENERGY * f):
			follows = false
		if bulb != null and not is_equal_approx(bulb.emission_energy_multiplier, base_glow * f):
			bulb_follows = false
	check(low >= 1, "a lâmpada da entrada falhou pelo menos uma vez em 60 s (%d quadros abaixo de 0,5)" % low)
	check(full >= int(3600 * 0.8), "e ficou acesa em pelo menos 80%% dos quadros (%d de 3600)" % full)
	check(follows, "a energia da luz é ENTRANCE_ENERGY × falha em todo quadro")
	check(bulb != null and bulb_follows, "a lâmpada do modelo apaga junto (%.1f no modelo)" % base_glow)
	check(_bulb_material(tunnels[0]) != _bulb_material(tunnels[1]), "cada boca tem a sua cópia do material da lâmpada")
	check(is_equal_approx(m.deep_light.light_energy, TunnelMouth.DEEP_ENERGY), "a do corredor segue firme")

func _model_bulb_glow() -> float:
	var original := (load(ArenaLayout.TUNNEL_MODEL) as PackedScene).instantiate()
	var mi := original.find_child(TunnelMouth.BULB_NODE, true, false) as MeshInstance3D
	var glow := 0.0
	for i in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(i) as StandardMaterial3D
		if mat != null and mat.resource_name == TunnelMouth.BULB_MATERIAL:
			glow = mat.emission_energy_multiplier
	original.free()
	return glow

func _test_daylight() -> void:
	main.arena.lighting.set_hour(1) # fim de tarde: os postes apagam
	await _frames(120)
	for m in tunnels:
		check(is_equal_approx(m.deep_light.light_energy, TunnelMouth.DEEP_ENERGY), "%s: de tarde a luz do corredor segue acesa" % m.name)
		check(m.entrance_light.light_energy > 0.0 or m.flicker_factor() < 1.0, "%s: de tarde a da entrada só apaga na falha" % m.name)
	var lit := false
	for i in 600:
		await process_frame
		if tunnels[1].flicker_factor() == 1.0 and is_equal_approx(tunnels[1].entrance_light.light_energy, TunnelMouth.ENTRANCE_ENERGY):
			lit = true
	check(lit, "de tarde a luz da entrada fica na energia cheia fora da falha")

# ---------------- sombra, fungo e partículas ----------------

func _test_no_shadow_and_particles() -> void:
	for m in tunnels:
		for n in TunnelMouth.NO_SHADOW_NODES:
			var mi := m.find_child(n, true, false) as MeshInstance3D
			check(mi != null and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: %s sem sombra" % [m.name, n])
		for label in ["Nevoa", "Esporos"]:
			var p := m.get_node_or_null(label) as CPUParticles3D
			check(p != null and p.emitting and not p.local_coords and p.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: %s soltando, no mundo e sem sombra" % [m.name, label])
	var fungus := tunnels[0].find_child(TunnelMouth.FUNGUS_NODE, true, false) as MeshInstance3D
	var mat := fungus.get_active_material(0) as StandardMaterial3D
	var other := (tunnels[1].find_child(TunnelMouth.FUNGUS_NODE, true, false) as MeshInstance3D).get_active_material(0)
	check(mat != other, "cada boca tem a sua cópia do material do fungo")
	check(is_equal_approx(mat.emission_energy_multiplier, 2.2 * TunnelMouth.FUNGUS_GLOW), "o fungo brilha o do modelo × FUNGUS_GLOW (%.2f)" % mat.emission_energy_multiplier)

# ---------------- gemido ----------------

func _test_groan() -> void:
	var m := tunnels[2]
	groans.clear()
	check(m.try_groan(main.sfx), "o primeiro gemido toca")
	check(groans == ["tunnel_groan"], "e o som é o tunnel_groan (%s)" % str(groans))
	check(not m.try_groan(main.sfx), "logo em seguida não toca de novo")
	await _frames(GROAN_FRAMES - 1)
	check(not m.try_groan(main.sfx), "depois de 239 quadros ainda não")
	await _frames(2)
	check(m.try_groan(main.sfx), "depois de 241 quadros (4,0 s) toca")
	check(m.groan_position().distance_to(m.to_global(TunnelMouth.GROAN_POINT)) < EPS, "o gemido sai da porta lá embaixo")

func _test_pause() -> void:
	var m := tunnels[3]
	m.try_groan(main.sfx)
	var before := m.flicker_factor()
	paused = true
	var still := true
	for i in 300:
		await process_frame
		if m.flicker_factor() != before:
			still = false
	check(not m.try_groan(main.sfx), "pausado 5 s, o gemido segue esperando")
	check(still, "pausado, a falha da lâmpada não anda")
	paused = false
	await _frames(GROAN_FRAMES - 2)
	check(not m.try_groan(main.sfx), "de volta ao jogo, ainda faltam 2 quadros")
	await _frames(4)
	check(m.try_groan(main.sfx), "4,0 s de jogo depois do último, o gemido volta")

# ---------------- granada no poço ----------------

func _test_grenade_in_pit() -> void:
	var t: Dictionary = ArenaLayout.TUNNELS[0]
	var pos: Vector3 = t["pos"]
	var d := ArenaLayout.tunnel_dir(t)
	main.player.global_position = pos + d * 12.0
	TestImmortal.set_on(main.player, true)
	main.spawn_grenade(pos + d * 1.9 + Vector3(0, 3, 0), Vector3.ZERO)
	var grenade: Node3D = null
	for c in main.world.get_children():
		if c is Grenade:
			grenade = c
	check(grenade != null, "a granada foi jogada")
	if grenade == null:
		return
	var lowest := 99.0
	var time := 0.0
	while is_instance_valid(grenade) and time < Grenade.FUSE + 0.5:
		await physics_frame
		time += 1.0 / Engine.physics_ticks_per_second
		if is_instance_valid(grenade):
			lowest = minf(lowest, grenade.global_position.y)
	check(not is_instance_valid(grenade), "a granada explodiu em até %.1f s (%.2f s)" % [Grenade.FUSE + 0.5, time])
	check(lowest >= ArenaLayout.TUNNEL_PIT_HEIGHT - 0.1, "e ficou na altura das muretas, sem cair na escada (mais baixa: %.2f m)" % lowest)
