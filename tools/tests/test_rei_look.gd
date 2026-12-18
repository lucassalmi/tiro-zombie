extends "res://tools/tests/test_base.gd"
## O visual do Rei dos Esporos: arquivos, altura, pele com olhos que brilham, o feixe verde, as 9 animações no
## esqueleto dele (3 delas montadas à mão no Blender) e os créditos.

const LOOK := "res://scripts/boss/rei_look.gd"
const DIR := "res://assets/models/bosses/rei_dos_esporos/"
const POSE_FILE := "res://tools/tests/dados/rei_pose_conferencia.json"
const HEIGHT := 3.0
const HIPS := "mixamorig_Hips"
const HEAD := "mixamorig_Head"
const THIGH := "mixamorig_LeftUpLeg"
const HAND := "mixamorig_LeftHand"
const FEET := ["mixamorig_LeftFoot", "mixamorig_RightFoot"]
const TOES := ["mixamorig_LeftToeBase", "mixamorig_RightToeBase"]
const SAMPLES := 24
const WALK_SWAY := 0.3 # o balanço do corpo no ciclo, no lugar (m)
const RUN_SWAY := 0.15
const GAIT_TOLERANCE := 0.15 # a velocidade que o boss usa para andar fica a 15% da medida na animação
const HURT_FEET := 0.02 # pés presos na dor (m)
const LIE_HEIGHT := 0.6 # deitado: quadril e cabeça abaixo disto (m)
const BLENDER_LIMIT := 0.5 # a maior diferença para o Blender, em cm do arquivo
const BLENDER_ANIMS := {"Walk": "andar", "HitReact": "dor", "Death": "morte"}
const CREDITS := [
	"adhamasalah", "Necromorph Horror Creature", "Mixamo",
	"Wolfsinger", "Joao_Janz", "Andromadax24", "rubberduck9999", "goony124",
	"nebulasnails", "mrickey13", "pengo_au", "Planman", "baidonovan",
]

var look: GDScript

func _initialize() -> void:
	await process_frame
	_check_credits()
	if not ResourceLoader.exists(LOOK):
		check(false, "existe o scripts/boss/rei_look.gd")
		finish()
		return
	look = load(LOOK)
	_check_files()
	var model: Node3D = look.build()
	root.add_child(model)
	await process_frame
	var skel: Skeleton3D = look.skeleton_of(model)
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	_check_height()
	_check_material(model)
	_check_eyes(model)
	_check_library(ap, skel)
	_check_blender(ap, skel)
	_check_motion(model, ap, skel)
	_check_placement(model, ap, skel)
	model.free()
	finish()

func _check_files() -> void:
	for game_name in look.ANIMS:
		check(FileAccess.file_exists(look.ANIM_DIR + look.ANIMS[game_name]), "existe a animação %s" % look.ANIMS[game_name])
	check(FileAccess.file_exists(look.MODEL), "existe o modelo")
	for tex in [look.SKIN_TEXTURE, look.EYES_TEXTURE]:
		check(FileAccess.file_exists(tex), "existe %s" % tex.get_file())
		var imported := FileAccess.get_file_as_string(tex + ".import")
		for line in ["compress/mode=2", "mipmaps/generate=true", "detect_3d/compress_to=0"]:
			check(imported.contains(line), "%s é importada com %s" % [tex.get_file(), line])

func _check_credits() -> void:
	var text := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	for who in CREDITS:
		check(text.contains(who), "os créditos citam %s" % who)

## A altura se mede no modelo sem o feixe: os cones dos olhos não têm esqueleto, e o `model_height` só mede malha com pele.
func _check_height() -> void:
	var bare: Node3D = BossLook.build_model(look.MODEL, look.SKIN_TEXTURE, look.ROUGHNESS, look.TARGET_HEIGHT, look.CULL_MARGIN)
	root.add_child(bare)
	var height: float = ZombieLook.model_height(bare) * bare.scale.y
	check(absf(height - HEIGHT) <= 0.03, "tem 3 m (mediu %.2f)" % height)
	bare.free()

func _check_material(model: Node3D) -> void:
	var meshes := model.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.name != ZombieEyeBeam.NODE_NAME and n.get_parent().name != ZombieEyeBeam.NODE_NAME)
	check(not meshes.is_empty(), "o modelo tem malha")
	for node in meshes:
		var mi := node as MeshInstance3D
		check(mi.layers == ZombieLook.RENDER_LAYER, "%s: fica na camada que a lanterna ilumina" % mi.name)
		check(mi.extra_cull_margin >= look.CULL_MARGIN, "%s: tem folga para não sumir na borda da tela" % mi.name)
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			var ok: bool = mat != null and mat.albedo_texture != null and mat.albedo_texture.resource_path == look.SKIN_TEXTURE and is_equal_approx(mat.roughness, 0.8)
			check(ok, "%s: usa a pele com aspereza 0,8" % mi.name)
			var glows: bool = mat != null and mat.emission_enabled and mat.emission == Color.BLACK and mat.emission_operator == BaseMaterial3D.EMISSION_OP_ADD and mat.emission_energy_multiplier == look.EYE_GLOW
			check(glows and mat.emission_texture != null and mat.emission_texture.resource_path == look.EYES_TEXTURE, "%s: só os olhos brilham (textura de brilho preta, a não ser nos olhos)" % mi.name)

func _beam(model: Node3D) -> Node3D:
	return model.find_child(ZombieEyeBeam.NODE_NAME, true, false) as Node3D

func _check_eyes(model: Node3D) -> void:
	var beam := _beam(model)
	check(beam != null, "o Rei tem o feixe dos olhos")
	if beam == null:
		return
	var cones := beam.find_children("*", "MeshInstance3D", true, false)
	check(cones.size() == 2 and not beam.visible, "2 cones, apagados ao montar")
	if cones.size() != 2:
		return
	var mat := (cones[0] as MeshInstance3D).get_active_material(0) as ShaderMaterial
	check(mat != null and (mat.get_shader_parameter("beam_color") as Color).is_equal_approx(look.EYE_COLOR), "o feixe é verde (beam_color)")
	var magro := ZombieLook.build("magro")
	var magro_mat := (_beam(magro).find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0)
	check(mat != magro_mat, "o material do feixe do Rei não é o do magro")
	magro.free()
	var sides := {}
	for cone in cones:
		var mi := cone as MeshInstance3D
		var eye := mi.global_transform * Vector3(0, (mi.mesh as CylinderMesh).height * 0.5, 0)
		var best := 99.0
		var which := 0
		for i in look.EYES.size():
			var d := eye.distance_to(look.EYES[i] * model.scale.x)
			if d < best:
				best = d
				which = i
		check(best < 0.03, "o feixe sai do olho (a %.3f m do ponto medido)" % best)
		sides[which] = true
	check(sides.size() == 2, "um cone em cada olho")

func _check_library(ap: AnimationPlayer, skel: Skeleton3D) -> void:
	var from := ap.get_node(ap.root_node)
	for game_name in look.ANIMS:
		var full: String = look.anim_name(game_name)
		check(ap.has_animation(full), "tem a animação %s" % game_name)
		if not ap.has_animation(full):
			continue
		var a := ap.get_animation(full)
		check((a.loop_mode == Animation.LOOP_LINEAR) == (game_name in look.LOOPED), "%s: laço certo" % game_name)
		var lost: Array[String] = []
		for t in a.get_track_count():
			var path := a.track_get_path(t)
			var target := from.get_node_or_null(NodePath(String(path.get_concatenated_names())))
			if target != skel or skel.find_bone(path.get_concatenated_subnames()) < 0:
				lost.append(String(path))
		check(a.get_track_count() > 0 and lost.is_empty(), "%s: toda faixa aponta para um osso do modelo (%s)" % [game_name, str(lost.slice(0, 3))])

## As .res foram montadas no Blender: tocadas aqui, cada osso tem de cair onde o Blender guardou.
func _check_blender(ap: AnimationPlayer, skel: Skeleton3D) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POSE_FILE))
	check(not data.is_empty(), "o arquivo de conferência existe")
	for game_name in BLENDER_ANIMS:
		var pose: Dictionary = data["anims"][BLENDER_ANIMS[game_name]]
		var rest := Vector3(pose["rest_hips"][0], pose["rest_hips"][1], pose["rest_hips"][2])
		var s := skel.get_bone_global_rest(skel.find_bone(HIPS)).origin.length() / rest.length()
		ap.play(look.anim_name(game_name))
		var worst := 0.0
		var last := ap.get_animation(look.anim_name(game_name)).length - 0.0001 # no tempo exato do fim, o laço volta ao quadro 0
		for frame in pose["frames"]:
			ap.seek(minf(float(frame) / float(pose["fps"]), last), true)
			for bone in pose["frames"][frame]:
				var p: Array = pose["frames"][frame][bone]
				var want := Vector3(p[0], p[1], p[2]) * s
				worst = maxf(worst, skel.get_bone_global_pose(skel.find_bone(bone)).origin.distance_to(want))
		check(worst / s < BLENDER_LIMIT, "%s: igual ao Blender (maior diferença %.3f cm do arquivo)" % [game_name, worst / s])

## Posição de um osso no mundo, num instante da animação.
func _bone_at(ap: AnimationPlayer, skel: Skeleton3D, anim_name: String, t: float, bone: String) -> Vector3:
	ap.play(look.anim_name(anim_name))
	ap.seek(t, true)
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone)).origin

func _span(ap: AnimationPlayer, skel: Skeleton3D, anim_name: String, bone: String) -> float:
	var length := ap.get_animation(look.anim_name(anim_name)).length
	var pts: Array[Vector2] = []
	for i in SAMPLES:
		var p := _bone_at(ap, skel, anim_name, length * i / SAMPLES, bone)
		pts.append(Vector2(p.x, p.z))
	var span := 0.0
	for a in pts:
		for b in pts:
			span = maxf(span, a.distance_to(b))
	return span

## A velocidade do pé apoiado, em m/s do jogo: a média da velocidade do pé para trás nos quadros em que ela passa de
## 60% do pico (o percentil 90), dos dois pés. É o que o boss usa para tocar a animação na velocidade em que anda.
func _stance_speed(ap: AnimationPlayer, skel: Skeleton3D, anim_name: String) -> float:
	var length := ap.get_animation(look.anim_name(anim_name)).length
	var frames := int(length * 60.0)
	var total := 0.0
	for foot in FEET:
		var zs: Array[float] = []
		for i in frames:
			zs.append(_bone_at(ap, skel, anim_name, minf(float(i) / 60.0, length - 0.0001), foot).z)
		var vel: Array[float] = []
		for i in range(1, zs.size()):
			vel.append((zs[i - 1] - zs[i]) * 60.0)
		var sorted := vel.duplicate()
		sorted.sort()
		var peak: float = sorted[int(sorted.size() * 0.9)]
		var sum := 0.0
		var n := 0
		for v in vel:
			if v >= peak * 0.6:
				sum += v
				n += 1
		total += sum / maxf(float(n), 1.0)
	return total / float(FEET.size())

func _check_motion(_model: Node3D, ap: AnimationPlayer, skel: Skeleton3D) -> void:
	var walk := ap.get_animation(look.anim_name("Walk"))
	var thigh := skel.find_bone(THIGH)
	ap.play(look.anim_name("Walk"))
	ap.seek(0.0, true)
	var start := skel.get_bone_pose_rotation(thigh)
	ap.seek(walk.length / 2.0, true)
	check(not start.is_equal_approx(skel.get_bone_pose_rotation(thigh)), "andando, a perna mexe")
	var sway := _span(ap, skel, "Walk", HIPS)
	check(sway < WALK_SWAY, "Walk: anda no lugar (o quadril passeia %.2f m)" % sway)
	sway = _span(ap, skel, "Run", HIPS)
	check(sway < RUN_SWAY, "Run: anda no lugar (o quadril passeia %.2f m)" % sway)
	var rei: GDScript = load("res://scripts/boss/rei_dos_esporos.gd")
	var walked := _stance_speed(ap, skel, "Walk")
	check(absf(rei.WALK_ANIM_SPEED - walked) <= walked * GAIT_TOLERANCE, "Walk: o pé apoiado anda %.2f m/s e o boss usa %.2f" % [walked, rei.WALK_ANIM_SPEED])
	var ran := _stance_speed(ap, skel, "Run")
	check(absf(rei.RUN_ANIM_SPEED - ran) <= ran * GAIT_TOLERANCE, "Run: o pé apoiado anda %.2f m/s e o boss usa %.2f" % [ran, rei.RUN_ANIM_SPEED])
	var length := ap.get_animation(look.anim_name("HitReact")).length
	for foot in FEET:
		var first := _bone_at(ap, skel, "HitReact", 0.0, foot)
		var worst := 0.0
		for i in SAMPLES:
			worst = maxf(worst, _bone_at(ap, skel, "HitReact", length * i / SAMPLES, foot).distance_to(first))
		check(worst < HURT_FEET, "dor: %s fica preso no chão (andou %.3f m)" % [foot, worst])

func _check_placement(model: Node3D, ap: AnimationPlayer, skel: Skeleton3D) -> void:
	var low := 99.0
	for toe in TOES:
		low = minf(low, _bone_at(ap, skel, "Idle", 0.0, toe).y - model.global_position.y)
	check(absf(low) <= 0.12, "parado, os pés ficam no chão (%.2f m)" % low)
	var death := ap.get_animation(look.anim_name("Death"))
	for bone in [HIPS, HEAD]:
		var y := _bone_at(ap, skel, "Death", death.length, bone).y - model.global_position.y
		check(y < LIE_HEIGHT, "morto, %s fica deitado (%.2f m do chão)" % [bone, y])
	model.rotation.y = PI
	var hand := _bone_at(ap, skel, "Idle", 0.0, HAND) - model.global_position
	check(hand.x < 0.0, "virado como no jogo, a mão esquerda fica à esquerda (x %.2f)" % hand.x)
	model.rotation.y = 0.0
