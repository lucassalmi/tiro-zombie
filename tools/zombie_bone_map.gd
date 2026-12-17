extends SceneTree
## Grava o mapa de ossos que encaixa as animações do Mixamo nos zumbis (perfil humanoide do Godot).
## Uso: godot --headless --path . -s res://tools/zombie_bone_map.gd -- [prefixo] [saida.tres]

const PREFIX := "mixamorig_"
const OUTPUT := "res://assets/models/zombies/mixamo_bone_map.tres"
## Osso do perfil -> osso do Mixamo (sem o prefixo). Cada linha "Left" vale também para "Right".
## Root, olhos e queixo ficam sem osso: o esqueleto de 65 ossos do Mixamo não tem.
const PROFILE_TO_MIXAMO := {
	"Hips": "Hips", "Spine": "Spine", "Chest": "Spine1", "UpperChest": "Spine2", "Neck": "Neck", "Head": "Head",
	"LeftShoulder": "LeftShoulder", "LeftUpperArm": "LeftArm", "LeftLowerArm": "LeftForeArm", "LeftHand": "LeftHand",
	"LeftThumbMetacarpal": "LeftHandThumb1", "LeftThumbProximal": "LeftHandThumb2", "LeftThumbDistal": "LeftHandThumb3",
	"LeftIndexProximal": "LeftHandIndex1", "LeftIndexIntermediate": "LeftHandIndex2", "LeftIndexDistal": "LeftHandIndex3",
	"LeftMiddleProximal": "LeftHandMiddle1", "LeftMiddleIntermediate": "LeftHandMiddle2", "LeftMiddleDistal": "LeftHandMiddle3",
	"LeftRingProximal": "LeftHandRing1", "LeftRingIntermediate": "LeftHandRing2", "LeftRingDistal": "LeftHandRing3",
	"LeftLittleProximal": "LeftHandPinky1", "LeftLittleIntermediate": "LeftHandPinky2", "LeftLittleDistal": "LeftHandPinky3",
	"LeftUpperLeg": "LeftUpLeg", "LeftLowerLeg": "LeftLeg", "LeftFoot": "LeftFoot", "LeftToes": "LeftToeBase",
}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix: String = args[0] if args.size() > 0 else PREFIX
	var output: String = args[1] if args.size() > 1 else OUTPUT
	var map := BoneMap.new()
	map.profile = SkeletonProfileHumanoid.new()
	for profile_bone: String in PROFILE_TO_MIXAMO:
		var mixamo: String = PROFILE_TO_MIXAMO[profile_bone]
		map.set_skeleton_bone_name(profile_bone, prefix + mixamo)
		if profile_bone.begins_with("Left"):
			map.set_skeleton_bone_name(profile_bone.replace("Left", "Right"), prefix + mixamo.replace("Left", "Right"))
	var error := ResourceSaver.save(map, output)
	print("mapa de ossos -> %s (erro %d)" % [output, error])
	quit(error)
