extends "res://tools/tests/test_base.gd"
## Testa o visual do Abominação: arquivos, altura, material, as 8 animações no esqueleto dele e os créditos.

const DIR := "res://assets/models/bosses/abominacao/"
const HEIGHT := 2.7
const HIPS := "mixamorig_Hips"
const THIGH := "mixamorig_LeftUpLeg"
const HAND := "mixamorig_LeftHand"
const MAX_DRIFT := 0.1 # andar e correr vieram no lugar: o corpo balança, mas termina onde começou
const MAX_HIPS_OFF := 0.3 # o corpo fica em cima do ponto do boss, onde o tiro acerta
const CENTRED := ["Idle", "Walk", "Run", "Dizzy", "HitReact"] # o rugido e o soco avançam e voltam
const COMES_BACK := ["Idle", "Walk", "Run", "Roar", "Swipe", "Dizzy", "HitReact"]
const SAMPLES := 16
const CREDITS := [
	"ItsKrish7", "Bloodthirsty Zombie Monster", "Mixamo", "IcyJim", "Darsycho", "OGsoundFX",
	"Leadstarson", "tschapajew", "Michel88", "mrsoundguy84859983975479387597", "MagnusWaker",
]

func _initialize() -> void:
	await process_frame
	_check_files()
	_check_credits()
	if not ResourceLoader.exists("res://scripts/boss/abominacao_look.gd"):
		check(false, "existe o scripts/boss/abominacao_look.gd")
		finish()
		return
	var look: GDScript = load("res://scripts/boss/abominacao_look.gd")
	var model: Node3D = look.build()
	root.add_child(model)
	await process_frame
	var skel: Skeleton3D = look.skeleton_of(model)
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	_check_height()
	_check_material(look, model)
	_check_library(look, ap, skel)
	_check_motion(look, model, ap, skel)
	_check_placement(look, model, ap, skel)
	_check_foot_speed(look, model, ap, skel)
	model.free()
	finish()

func _check_files() -> void:
	for nm in ["parado", "andar", "correr", "rugido", "soco", "tonto", "dor", "morte"]:
		check(FileAccess.file_exists(DIR + "anims/%s.fbx" % nm), "existe a animação %s.fbx" % nm)
	check(FileAccess.file_exists(DIR + "abominacao.fbx"), "existe o modelo")
	check(FileAccess.file_exists(DIR + "pele_cor.png"), "existe a pele")
	var imported := FileAccess.get_file_as_string(DIR + "pele_cor.png.import")
	for line in ["compress/mode=2", "mipmaps/generate=true", "detect_3d/compress_to=0"]:
		check(imported.contains(line), "a pele é importada com %s" % line)

func _check_credits() -> void:
	var text := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	for who in CREDITS:
		check(text.contains(who), "os créditos citam %s" % who)

## Só a malha do corpo: o feixe dos olhos é preso ao osso da cabeça, sem pele.
func _body_meshes(model: Node3D) -> Array:
	return model.find_children("*", "MeshInstance3D", true, false).filter(func(n: MeshInstance3D) -> bool: return n.skin != null)

## Medida no modelo antes dos efeitos (o feixe não entra na altura).
func _check_height() -> void:
	var model := BossLook.build_model(AbominacaoLook.MODEL, AbominacaoLook.SKIN_TEXTURE, AbominacaoLook.ROUGHNESS, HEIGHT, AbominacaoLook.CULL_MARGIN)
	var zombie: GDScript = load("res://scripts/zombie_look.gd")
	var height: float = zombie.model_height(model) * model.scale.y
	check(absf(height - HEIGHT) <= 0.03, "tem 2,7 m (mediu %.2f)" % height)
	model.free()

func _check_material(look: GDScript, model: Node3D) -> void:
	var meshes := _body_meshes(model)
	check(not meshes.is_empty(), "o modelo tem malha")
	for node in meshes:
		var mi := node as MeshInstance3D
		check(mi.layers == ZombieLook.RENDER_LAYER, "%s: fica na camada que a lanterna ilumina" % mi.name)
		check(mi.extra_cull_margin >= look.CULL_MARGIN, "%s: tem folga para não sumir na borda da tela" % mi.name)
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			check(mat != null and mat.albedo_texture != null and mat.albedo_texture.resource_path == DIR + "pele_cor.png" and mat.roughness_texture != null, "%s: usa a pele, com o brilho do sangue por textura" % mi.name)

func _check_library(look: GDScript, ap: AnimationPlayer, skel: Skeleton3D) -> void:
	var from := ap.get_node(ap.root_node)
	for nm in look.ANIMS:
		check(ap.has_animation(look.anim_name(nm)), "tem a animação %s" % nm)
		if not ap.has_animation(look.anim_name(nm)):
			continue
		var a := ap.get_animation(look.anim_name(nm))
		var looped: bool = nm in ["Idle", "Walk", "Run", "Dizzy"]
		check((a.loop_mode == Animation.LOOP_LINEAR) == looped, "%s: laço certo" % nm)
		var lost: Array[String] = []
		for t in a.get_track_count():
			var path := a.track_get_path(t)
			var target := from.get_node_or_null(NodePath(String(path.get_concatenated_names())))
			if target != skel or skel.find_bone(path.get_concatenated_subnames()) < 0:
				lost.append(String(path))
		check(a.get_track_count() > 0 and lost.is_empty(), "%s: toda faixa aponta para um osso do modelo (%s)" % [nm, str(lost.slice(0, 3))])

## Posição de um osso no mundo, num instante da animação.
func _bone_at(look: GDScript, ap: AnimationPlayer, skel: Skeleton3D, nm: String, t: float, bone: String) -> Vector3:
	ap.play(look.anim_name(nm))
	ap.seek(t, true)
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone)).origin

func _check_motion(look: GDScript, model: Node3D, ap: AnimationPlayer, skel: Skeleton3D) -> void:
	var walk := ap.get_animation(look.anim_name("Walk"))
	var thigh := skel.find_bone(THIGH)
	ap.play(look.anim_name("Walk"))
	ap.seek(0.0, true)
	var start := skel.get_bone_pose_rotation(thigh)
	ap.seek(walk.length / 2.0, true)
	check(not start.is_equal_approx(skel.get_bone_pose_rotation(thigh)), "andando, a perna mexe")
	for nm in ["Walk", "Run"]:
		var length := ap.get_animation(look.anim_name(nm)).length
		var drift := _bone_at(look, ap, skel, nm, length * 0.999, HIPS) - _bone_at(look, ap, skel, nm, 0.0, HIPS)
		check(Vector2(drift.x, drift.z).length() < MAX_DRIFT, "%s: anda no lugar (terminou %.2f m adiante)" % [nm, Vector2(drift.x, drift.z).length()])

## Pés no chão e corpo em cima do ponto do boss, que é onde o tiro acerta.
func _check_placement(look: GDScript, model: Node3D, ap: AnimationPlayer, skel: Skeleton3D) -> void:
	_bone_at(look, ap, skel, "Idle", 0.0, HIPS)
	var low := _lowest(model, skel)
	check(absf(low) <= 0.12, "parado, os pés ficam no chão (%.2f m)" % low)
	for nm in COMES_BACK:
		var length := ap.get_animation(look.anim_name(nm)).length
		for t in [0.0, length * 0.999]:
			var p := _bone_at(look, ap, skel, nm, t, HIPS) - model.global_position
			check(Vector2(p.x, p.z).length() < MAX_HIPS_OFF, "%s: começa e termina em cima do ponto (%.2f m fora)" % [nm, Vector2(p.x, p.z).length()])
	for nm in CENTRED:
		var length := ap.get_animation(look.anim_name(nm)).length
		var mean := Vector2.ZERO
		for i in SAMPLES:
			var p := _bone_at(look, ap, skel, nm, length * i / SAMPLES, HIPS) - model.global_position
			mean += Vector2(p.x, p.z) / SAMPLES
		check(mean.length() < MAX_HIPS_OFF, "%s: o corpo fica em cima do ponto do boss (%.2f m fora)" % [nm, mean.length()])
	model.rotation.y = PI
	var hand := _bone_at(look, ap, skel, "Idle", 0.0, HAND) - model.global_position
	check(hand.x < 0.0, "virado como no jogo, a mão esquerda fica à esquerda (x %.2f)" % hand.x)
	model.rotation.y = 0.0

func _lowest(model: Node3D, skel: Skeleton3D) -> float:
	var lo := 99.0
	for node in _body_meshes(model):
		var mi := node as MeshInstance3D
		var binds: Array[Transform3D] = []
		for j in mi.skin.get_bind_count():
			var nm := mi.skin.get_bind_name(j)
			var bone := skel.find_bone(nm) if nm != &"" else mi.skin.get_bind_bone(j)
			binds.append(skel.global_transform * skel.get_bone_global_pose(bone) * mi.skin.get_bind_pose(j))
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / verts.size()
			for i in verts.size():
				var y := 0.0
				for k in per:
					if weights[i * per + k] > 0.0:
						y += (binds[bones[i * per + k]] * verts[i]).y * weights[i * per + k]
				lo = minf(lo, y)
	return lo - model.global_position.y

## A velocidade escrita no boss é a do pé apoiado: é ela que evita o pé escorregar no andar e na corrida.
func _check_foot_speed(look: GDScript, model: Node3D, ap: AnimationPlayer, skel: Skeleton3D) -> void:
	if not ResourceLoader.exists("res://scripts/boss/abominacao.gd"):
		check(false, "existe o scripts/boss/abominacao.gd")
		return
	var boss: GDScript = load("res://scripts/boss/abominacao.gd")
	for pair in [["Walk", boss.WALK_ANIM_SPEED], ["Run", boss.RUN_ANIM_SPEED]]:
		var length := ap.get_animation(look.anim_name(pair[0])).length
		var speeds: Array[float] = []
		for bone in ["mixamorig_LeftFoot", "mixamorig_RightFoot"]:
			var at: Array[Vector3] = []
			var low := 1e9
			for i in 120:
				at.append(model.global_transform.affine_inverse() * _bone_at(look, ap, skel, pair[0], length * i / 120.0, bone))
				at[i] *= model.scale.y
				low = minf(low, at[i].y)
			for i in 120:
				var p0 := at[i]
				var p1 := at[(i + 1) % 120]
				if p0.y < low + 0.06 and p1.y < low + 0.06 and p1.z < p0.z:
					speeds.append((p0.z - p1.z) / (length / 120.0))
		speeds.sort()
		check(speeds.size() > 20, "%s: o pé passa tempo apoiado (%d amostras)" % [pair[0], speeds.size()])
		var measured: float = speeds[speeds.size() / 2] if not speeds.is_empty() else 0.0
		check(absf(pair[1] - measured) <= measured * 0.15, "%s: a velocidade da animação é %.2f m/s, o pé apoiado anda a %.2f" % [pair[0], pair[1], measured])

