class_name RagdollToss
extends RefCounted
## A bomba arremessa o infectado: o corpo vira boneco de pano (ossos com física) e voa.
## Só alguns são arremessados (quem escolhe é quem chama); os outros morrem como sempre.
##
## Juntas: dobradiça no cotovelo e no joelho (dobram só para o lado certo) e pino no resto.
## Com a física padrão do Godot, as juntas de cone (com limite) explodiam o corpo no ar
## (7 de 10 em teste, 17/12); dobradiça + pino não explodiu nenhuma vez em 40.
## Cada osso do esqueleto aponta o +Y para o filho e dobra o joelho/cotovelo girando no próprio +X.

const LAYER := 1 << 5 # camada só dos ossos arremessados: batem no chão e no muro, não entre si
const MASK := 1 # chão, muros e obstáculos estão todos na camada 1 (a 2 é a do soldado)
const LINEAR_DAMP := 0.05
const ANGULAR_DAMP := 1.6 # segura o giro dos braços (sem isso eles rodam como hélice)
const ROOT := "Hips" # o único osso sem junta: é a raiz do boneco

## Osso -> [osso onde o pedaço termina, raio da cápsula (m), massa (kg), dobra máxima (graus; 0 = pino)]
## A dobra máxima conta a partir da perna/braço esticado (o descanso do esqueleto), não da pose da explosão:
## um joelho que já estava dobrado correndo não passa do limite.
const BONES := {
	"Hips": ["Spine", 0.13, 12.0, 0.0],
	"Spine": ["UpperChest", 0.12, 10.0, 0.0],
	"UpperChest": ["Neck", 0.14, 12.0, 0.0],
	"Head": ["mixamorig_HeadTop_End", 0.11, 5.0, 0.0],
	"LeftUpperArm": ["LeftLowerArm", 0.06, 2.5, 0.0],
	"LeftLowerArm": ["LeftHand", 0.05, 2.0, 145.0],
	"RightUpperArm": ["RightLowerArm", 0.06, 2.5, 0.0],
	"RightLowerArm": ["RightHand", 0.05, 2.0, 145.0],
	"LeftUpperLeg": ["LeftLowerLeg", 0.08, 9.0, 0.0],
	"LeftLowerLeg": ["LeftFoot", 0.06, 5.0, 140.0],
	"RightUpperLeg": ["RightLowerLeg", 0.08, 9.0, 0.0],
	"RightLowerLeg": ["RightFoot", 0.06, 5.0, 140.0],
}

## Monta os ossos com física no esqueleto do modelo, pega a pose de agora e joga o corpo.
## launch: velocidade inicial (m/s) do corpo; spin: giro (rad/s) do corpo inteiro.
static func toss(model: Node3D, anim: AnimationPlayer, launch: Vector3, spin: Vector3) -> PhysicalBoneSimulator3D:
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var scale := skel.global_transform.basis.get_scale().x # o modelo de cada infectado tem um tamanho um pouco diferente
	var sim := PhysicalBoneSimulator3D.new()
	sim.name = "Arremesso"
	skel.add_child(sim) # por último: roda depois do que levanta a cabeça
	var bodies: Array[PhysicalBone3D] = []
	for bone_name: String in BONES:
		var b := _make_bone(skel, scale, bone_name, BONES[bone_name])
		if b != null:
			sim.add_child(b)
			bodies.append(b)
	if anim != null:
		anim.pause() # a animação para de escrever a pose; a física continua dela
	sim.physical_bones_start_simulation()
	# o corpo sai inteiro, girando como uma peça só (cada osso com a velocidade do seu ponto do corpo):
	# se cada osso saísse com uma velocidade diferente, as juntas dariam um tranco no primeiro quadro
	var center := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(ROOT)).origin
	for b in bodies:
		b.linear_velocity = launch + spin.cross(b.global_position - center)
		b.angular_velocity = spin
	return sim

static func _make_bone(skel: Skeleton3D, scale: float, bone_name: String, spec: Array) -> PhysicalBone3D:
	var id := skel.find_bone(bone_name)
	var end_id := skel.find_bone(spec[0])
	if id < 0 or end_id < 0:
		return null
	var length := (skel.get_bone_global_rest(end_id).origin - skel.get_bone_global_rest(id).origin).length()
	var length_m := length * scale

	var b := PhysicalBone3D.new()
	b.name = "Fisico_" + bone_name
	b.bone_name = bone_name
	b.mass = spec[2]
	b.friction = 0.8
	b.bounce = 0.05
	b.linear_damp = LINEAR_DAMP
	b.angular_damp = ANGULAR_DAMP
	b.collision_layer = LAYER
	b.collision_mask = MASK
	# o corpo fica no meio do osso; a escala desfaz o tamanho do modelo (sem isso a malha encolhe)
	b.body_offset = Transform3D(Basis.from_scale(Vector3.ONE / scale), Vector3(0, length * 0.5, 0))

	var cap := CapsuleShape3D.new()
	cap.radius = spec[1]
	var cs := CollisionShape3D.new()
	if bone_name == ROOT: # o quadril é largo, não comprido
		cap.height = 0.36
		cs.rotation = Vector3(0, 0, PI / 2.0)
	else:
		cap.height = maxf(length_m + cap.radius, cap.radius * 2.0 + 0.01)
	cs.shape = cap
	b.add_child(cs)

	var joint_at := Vector3(0, -length_m * 0.5, 0) # a junta fica no começo do osso
	var bend: float = spec[3]
	if bone_name == ROOT:
		b.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
	elif bend > 0.0:
		b.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
		b.joint_offset = Transform3D(Basis(Vector3.UP, PI / 2.0), joint_at) # eixo da dobradiça = +X do osso
		# quanto o osso já está dobrado agora (giro em +X desde o descanso); a junta conta a partir daqui:
		# pode dobrar o que falta até o máximo e esticar de volta até reto, nunca para trás
		var q := skel.get_bone_rest(id).basis.get_rotation_quaternion().inverse() * skel.get_bone_pose_rotation(id)
		if q.w < 0.0:
			q = -q
		var flex := clampf(rad_to_deg(2.0 * atan2(q.x, q.w)), 0.0, bend)
		b.set("joint_constraints/angular_limit_enabled", true)
		b.set("joint_constraints/angular_limit_lower", -(bend - flex))
		b.set("joint_constraints/angular_limit_upper", flex)
	else:
		b.joint_type = PhysicalBone3D.JOINT_TYPE_PIN
		b.joint_offset = Transform3D(Basis.IDENTITY, joint_at)
	return b
