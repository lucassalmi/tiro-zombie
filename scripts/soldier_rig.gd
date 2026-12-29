class_name SoldierRig
extends Node3D
## Visual do soldado: modelo + animações + arma na mão (IK nos dois braços).
## Frente do rig = -Z. Estados: "aim" (mirando), "sprint" (arma no peito),
## "slide" (deslizando), "reload", "throw", "place" (deixando a mina) e "dead".

## Um pé acabou de tocar o chão, andando, correndo ou ao parar ("Left" ou "Right").
signal footstep(foot: String)

## Animação -> segundo em que o pé esquerdo e o direito tocam o chão. Serve para a troca de direção continuar
## a passada; o som não sai daqui, sai do pé que se vê (_process).
const FOOTSTEPS := {"Run": [0.183, 0.588], "Run_Back": [0.142, 0.404], "Run_Left": [0.188, 0.650], "Run_Right": [0.458, 0.975]}
const STRIDE_KEEP := 0.25 # s parado em que a passada ainda continua de onde estava (meia-volta)
const FOOT_UP := 0.015 # a sola tem de subir isto (m) para o próximo contato valer (o pé que menos sobe: 1,9 cm)
const FOOT_TOUCH := 0.0072 # contato: a sola a menos disto do chão
const FOOT_GAP := 0.12 # s entre dois contatos do mesmo pé (o mínimo do plano; o pé tremendo no chão não repete)
# Quando a sola sobe pouco (o pé direito andando para a esquerda arrasta a ponta enquanto o calcanhar sobe),
# encostar não basta: o tornozelo não pode estar subindo e a planta do pé tem de ter descido.
const FOOT_CLEAR := 0.022 # sola que subiu isto deu uma passada clara: encostou, pisou
const FOOT_RISING := 0.1 # m/s de tornozelo subindo: o pé está saindo do chão
const FOOT_BALL := 0.03 # altura do osso dos dedos com a planta no chão
const FOOT_LAND := 0.35 # s depois de parar em que o pé que ainda estava no ar pousa fazendo som

## Qual soldado o jogo usa. Para ter outro soldado: acrescentar um perfil em PROFILES e em SLIDE_POSES e trocar esta constante.
const SOLDIER_PROFILE := "mixamo"
## Pegadas, no espaço do gun_pivot: para onde vão os dedos, para onde olha a palma, quanto cada dedo dobra,
## center (ponto da mão, em Y=dedos e Z=palma, que vai no ponto da arma) e twist (torção normal do punho).
## O ponto de cada arma está em Weapons.TABLE "hands" (right e left); no gatilho os dedos descem "grip_tilt" graus.
const GRIPS := {
	"trigger": {"fingers": Vector3(-0.15, 0.0, -1.0), "palm": Vector3(-1.0, 0.0, 0.15), "center": Vector3(0.0, 0.09, 0.045), "twist": 0.0,
		"curls": {"Index": [30, 60, 45], "Middle": [65, 80, 55], "Ring": [70, 80, 55], "Pinky": [75, 80, 55]},
		"thumb": [Vector3(-0.8, 0.25, -0.55), Vector3(-0.55, 0.0, -0.8), Vector3(-0.2, -0.1, -1.0)]},
	"support": {"fingers": Vector3(0.9, 0.25, -0.35), "palm": Vector3(-0.3, 1.0, 0.0), "center": Vector3(0.0, 0.075, 0.025), "twist": -150.0,
		"curls": {"Index": [35, 55, 35], "Middle": [40, 60, 40], "Ring": [45, 60, 40], "Pinky": [50, 60, 40]},
		"thumb": [Vector3(-0.25, 0.6, -0.75), Vector3(0.25, 0.2, -0.95), Vector3(0.25, 0.0, -1.0)]},
	# punho vertical na frente: como a mão do gatilho, espelhada
	"foregrip": {"fingers": Vector3(0.15, 0.0, -1.0), "palm": Vector3(1.0, 0.0, 0.15), "center": Vector3(0.0, 0.09, 0.045), "twist": -60.0,
		"curls": {"Index": [35, 55, 35], "Middle": [45, 65, 40], "Ring": [50, 65, 40], "Pinky": [55, 65, 40]},
		"thumb": [Vector3(0.15, 0.6, -0.8), Vector3(-0.25, 0.2, -0.95), Vector3(-0.25, 0.0, -1.0)]},
	"grenade": {"thumb": [], # só fecha os dedos: o punho fica como o braço deixa
		"curls": {"Index": [35, 50, 35], "Middle": [40, 55, 35], "Ring": [45, 55, 35], "Pinky": [45, 55, 35]}},
	# a garrafa do molotov: a mão abraça o corpo dela, com o polegar por baixo, do outro lado dos dedos
	"bottle": {"twist": -90.0, "thumb_local": true,
		"curls": {"Index": [40, 52, 35], "Middle": [45, 58, 40], "Ring": [48, 58, 40], "Pinky": [52, 58, 40]},
		"thumb": [Vector3(-0.5, 0.45, 0.74), Vector3(-0.15, 0.6, 0.79), Vector3(0.15, 0.85, 0.5)]},
	# a mina: a mão por cima do disco, os dedos dobrando na borda de lá e o polegar na borda de dentro
	"disc": {"twist": -90.0, "thumb_local": true,
		"curls": {"Index": [18, 32, 35], "Middle": [20, 34, 36], "Ring": [22, 36, 36], "Pinky": [28, 40, 38]},
		"thumb": [Vector3(-0.8, 0.4, 0.45), Vector3(-0.55, 0.62, 0.56), Vector3(-0.2, 0.7, 0.68)]},
	"cup": {"fingers": Vector3(0.66, 0.15, -0.74), "palm": Vector3(1.0, 0.2, 0.3), "center": Vector3(0.0, 0.075, 0.025), "twist": 0.0,
		"curls": {"Index": [50, 65, 40], "Middle": [55, 70, 45], "Ring": [60, 70, 45], "Pinky": [65, 70, 45]},
		"thumb": [Vector3(-0.35, 0.3, -0.9), Vector3(-0.1, 0.1, -1.0), Vector3(0.0, 0.0, -1.0)]},
	# --- recarga ---
	"mag": {"fingers": Vector3(0.243, 0.3, -0.923), "palm": Vector3(0.97, -0.075, 0.231), "center": Vector3(0.0, 0.085, 0.035), "twist": -60.0,
		"curls": {"Index": [35, 45, 30], "Middle": [40, 55, 35], "Ring": [45, 55, 35], "Pinky": [50, 55, 35]},
		"thumb": [Vector3(0.0, 0.882, -0.449), Vector3(0.0, 0.706, -0.717), Vector3(0.0, 0.594, -0.858)]},
	# bullpup: o pente fica atrás do cabo
	"mag_rear": {"fingers": Vector3(0.692, 0.034, -0.722), "palm": Vector3(0.721, 0.019, 0.692), "center": Vector3(0.0, 0.085, 0.035), "twist": -42.9,
		"curls": {"Index": [35, 45, 30], "Middle": [40, 55, 35], "Ring": [45, 55, 35], "Pinky": [50, 55, 35]},
		"thumb": [Vector3(0.321, 0.719, -0.599), Vector3(0.43, 0.475, -0.776), Vector3(0.485, 0.327, -0.864)]},
	"mag_rear_big": {"fingers": Vector3(0.854, 0.224, 0.472), "palm": Vector3(-0.385, -0.34, 0.858), "center": Vector3(0.0, 0.085, 0.035), "twist": -53.0,
		"curls": {"Index": [35, 45, 30], "Middle": [40, 55, 35], "Ring": [45, 55, 35], "Pinky": [50, 55, 35]},
		"thumb": [Vector3(0.398, 0.849, 0.317), Vector3(0.671, 0.68, 0.316), Vector3(0.815, 0.573, 0.31)]},
	"mag_pistol": {"fingers": Vector3(0.8, 0.0, -0.6), "palm": Vector3(0.0, 1.0, 0.0), "center": Vector3(0.0, 0.07, 0.03), "twist": -150.0,
		"curls": {"Index": [30, 45, 30], "Middle": [35, 50, 30], "Ring": [40, 50, 30], "Pinky": [40, 50, 30]},
		"thumb": [Vector3(-0.3, 0.6, -0.75), Vector3(0.0, 0.3, -1.0), Vector3(0.0, 0.2, -1.0)]},
	"bolt": {"fingers": Vector3(0.905, 0.303, 0.298), "palm": Vector3(0.284, -0.953, 0.107), "center": Vector3(0.0, 0.085, 0.03), "twist": 30.0,
		"curls": {"Index": [45, 70, 45], "Middle": [55, 75, 50], "Ring": [60, 75, 50], "Pinky": [60, 75, 50]},
		"thumb": [Vector3(-0.025, -0.414, 0.917), Vector3(0.143, -0.446, 0.891), Vector3(0.143, -0.446, 0.891)]},
	"port": {"fingers": Vector3(0.732, 0.452, -0.509), "palm": Vector3(-0.253, 0.875, 0.413), "center": Vector3(0.0, 0.08, 0.03), "twist": -140.0,
		"curls": {"Index": [40, 55, 35], "Middle": [55, 70, 45], "Ring": [60, 70, 45], "Pinky": [60, 70, 45]},
		"thumb": [Vector3(0.255, 0.827, -0.514), Vector3(0.278, 0.668, -0.67), Vector3(0.29, 0.589, -0.748)]},
	# no corpo: a pegada é no espaço do soldado, não no da arma
	"pouch": {"fingers": Vector3(0.75, -0.55, -0.35), "palm": Vector3(0.2, 0.0, 1.0), "center": Vector3(0.0, 0.08, 0.03), "twist": -60.0,
		"curls": {"Index": [40, 55, 40], "Middle": [50, 65, 45], "Ring": [55, 65, 45], "Pinky": [55, 65, 45]}, "thumb": []},
	"belt": {"fingers": Vector3(0.1, -1.0, -0.3), "palm": Vector3(1.0, 0.0, 0.0), "center": Vector3(0.0, 0.08, 0.03), "twist": -60.0,
		"curls": {"Index": [40, 60, 40], "Middle": [50, 65, 45], "Ring": [55, 65, 45], "Pinky": [55, 65, 45]}, "thumb": []},
}
## Recarga: por onde a mão esquerda passa em cada passo do Reloader: [ponto, pegada, fração do passo].
## "support" é a pegada de apoio da própria arma.
const RELOAD_PATHS := {
	"mag_out": [["mag", "mag", 0.4], ["mag_down", "mag", 1.0]],
	"pouch": [["vest", "pouch", 0.5], ["mag_down", "mag", 1.0]],
	"mag_in": [["mag", "mag", 0.85], ["mag", "mag", 1.0]],
	"bolt": [["bolt", "bolt", 0.4], ["bolt_back", "bolt", 0.7], ["bolt", "bolt", 1.0]],
	"shell": [["belt", "belt", 0.35], ["port", "port", 0.8], ["port", "port", 1.0]],
	"pump": [["left", "support", PUMP_GRAB], ["left_back", "support", 0.65], ["left", "support", 1.0]],
	"back": [["left", "support", 1.0]],
}
## Pontos da recarga a partir dos da arma (espaço da arma) e do corpo (a partir do peito).
const MAG_DOWN := Vector3(0, -0.12, 0)
const BOLT_BACK := Vector3(0, 0, 0.07)
const PUMP_TRAVEL := 0.09
const PUMP_GRAB := 0.3 # na recarga, a fração do passo em que a mão chega na bomba
const VEST := Vector3(-0.06, -0.2, -0.2)
const BELT := Vector3(-0.24, -0.42, -0.22)
## recarregando, para onde o cotovelo de apoio aponta (x e z no espaço do soldado; y a partir do peito)
const RELOAD_POLE := Vector3(-0.65, -0.6, -0.35)
const RELOAD_FOLLOW := 40.0 # quão rápido a mão alcança o caminho (sem pulo na troca de passo)
const FOLLOW_OUT := 12.0 # recarga cortada: a mão volta para a arma aos poucos
const FOLLOW_RAMP := 200.0 # quão depressa passa de um para o outro
const POLE_FOLLOW := 14.0 # o cotovelo muda de lado aos poucos
const PUMP_CLOSE := 0.6 # m/s: sem a mão, a bomba só fecha
const WALK_CLEAR := Vector3(0.03, 0.0, -0.05) # recarga fora do ombro, andando: o tronco se inclina, a arma afasta
## Postura de tiro: o tronco gira (ombro da mão de apoio à frente) e a cabeça continua olhando para o alvo.
const BLADE_DEG := 38.0
const REACH_DEG := 30.0 # o ombro da mão de apoio vai mais à frente
## Coronha no ombro: o encaixe, a partir da junta do ombro direito (espaço do soldado).
const SHOULDER_POCKET := Vector3(-0.05, 0.04, -0.07)
## Onde fica a arma sem coronha nas poses de ombro (a partir do peito).
const SHOULDERLESS := Vector3(0.09, -0.06, -0.3)
## Granada: o tamanho dela e onde fica na mão esquerda (Y = dedos, Z = palma).
const THROW_BLEND := 8.0 # a mão leva ~0,11 s da arma até a granada (e de volta)
const THROW_SIDE := Vector3(-0.45, -0.10, -0.20) # por onde a mão contorna o ombro (a partir da junta)
const THROW_REACH := 0.47 # o braço tem 0,50 m: esticado até o fim, o cotovelo estala
const GRENADE_SIZE := 0.11
const GRENADE_IN_PALM := Vector3(0.0, 0.075, 0.045)
const BOTTLE_IN_PALM := Vector3(0.0, 0.08, 0.055) # o raio dela por fora da palma
const MINE_IN_PALM := Vector3(0.0, 0.11, 0.075) # a base dela, com a placa encostada na palma
## Deixando a mina: ajoelha no joelho direito e desce a mão esquerda até o chão, à frente.
const PLACE_SPEED := 6.5 # o corpo desce e sobe em ~0,15 s
const PLACE_UP := 0.7 # a partir deste ponto ele levanta
const PLACE_DROPPED := 0.64 # a mina saiu da mão
const PLACE_DEPTH := 0.5 # o quanto o quadril desce
const PLACE_CHEST_OFFSET := Vector3(0, -0.62, -0.18) # o peito desce e vai à frente: a arma vai com ele
const PLACE_HAND := Vector3(-0.10, 0.14, -0.58) # o punho, no espaço do soldado
const PLACE_POSES := {
	"mixamo": [
		["spine0", Vector3(-28, 0, 0)],
		["spine1", Vector3(-22, 0, 0)],
		["chest", Vector3(-16, 0, 0)],
		["head", Vector3(46, 0, 0)],
		["upper_leg_l", Vector3(86, 0, 0)],
		["lower_leg_l", Vector3(-96, 0, 0)],
		["foot_l", Vector3(10, 0, 0)],
		["upper_leg_r", Vector3(-8, 0, 0)],
		["lower_leg_r", Vector3(-96, 0, 0)],
		["foot_r", Vector3(40, 0, 0)],
	],
}
## Correndo com Shift a arma vem para o peito: `_carry` vai de 0 (fora) a 1 (no peito), por um caminho só, na
## ida e na volta. A volta é por tempo marcado (Weapons.TABLE "sprint_out", s): a boca chega na mira quando se espera.
const CARRY_IN := 14.0
const CARRY_OUT_TIME := 0.1
## Shift cortado: para recarregar e deslizar a arma sai do peito mais devagar, e a granada pede o braço livre logo.
const CARRY_CUT := {"slide": 0.2, "reload": 0.2, "throw": 0.05, "place": 0.05}
## No corte o tronco ainda está virado da corrida: até ele desvirar (s) a arma passa um pouco mais à frente.
const CUT_TURN_TIME := 0.35
const CUT_CLEAR := Vector3(0, 0, -0.04)
## O cotovelo direito (x e z no espaço do soldado, y a partir do peito); no Shift cada arma pode ter o seu.
const RIGHT_POLE := Vector3(0.7, -0.5, 0.25)
## Coice: metros que a arma recua por unidade de `recoil` (no ombro ele absorve quase tudo).
const KICK_SHOULDERED := 0.06
const KICK_FREE := 0.12
## Nomes de osso e de animação de cada soldado. O resto do código só usa as chaves (hips, chest, upper_arm_r...).
const PROFILES := {
	"mixamo": {
		"model": "res://assets/models/soldier2/soldado.glb", "anim_prefix": "m/", "library": true,
		"drop_bone": "mixamorig_Hips",
		"bones": {"hips": "mixamorig_Hips", "spine0": "mixamorig_Spine", "spine1": "mixamorig_Spine1", "chest": "mixamorig_Spine2", "head": "mixamorig_Head",
			"shoulder_l": "mixamorig_LeftShoulder", "upper_arm_r": "mixamorig_RightArm", "lower_arm_r": "mixamorig_RightForeArm", "hand_r": "mixamorig_RightHand",
			"upper_arm_l": "mixamorig_LeftArm", "lower_arm_l": "mixamorig_LeftForeArm", "hand_l": "mixamorig_LeftHand",
			"upper_leg_r": "mixamorig_RightUpLeg", "lower_leg_r": "mixamorig_RightLeg", "foot_r": "mixamorig_RightFoot",
			"upper_leg_l": "mixamorig_LeftUpLeg", "lower_leg_l": "mixamorig_LeftLeg", "foot_l": "mixamorig_LeftFoot",
			"toe_r": "mixamorig_RightToeBase", "toe_l": "mixamorig_LeftToeBase"},
		"feet": [], # no esqueleto do Mixamo o pé já é filho da perna: gira junto
		# pontos da sola da bota, no espaço de cada osso (ajustados aos vértices: erro médio de 0,5 mm)
		"sole": {
			"Left": [["mixamorig_LeftFoot", Vector3(-0.0149, 0.1561, -0.0431)], ["mixamorig_LeftFoot", Vector3(-0.0093, 0.019, -0.1303)],
				["mixamorig_LeftToeBase", Vector3(-0.0545, 0.0557, -0.009)], ["mixamorig_LeftToeBase", Vector3(0.0195, 0.0864, 0.0077)],
				["mixamorig_LeftToe_End", Vector3(-0.0698, -0.0733, -0.018)], ["mixamorig_LeftToe_End", Vector3(0.033, -0.0591, -0.0152)]],
			"Right": [["mixamorig_RightFoot", Vector3(0.0192, 0.1539, -0.0444)], ["mixamorig_RightFoot", Vector3(0.0138, 0.0184, -0.1302)],
				["mixamorig_RightToeBase", Vector3(-0.0178, 0.0033, -0.0166)], ["mixamorig_RightToeBase", Vector3(-0.0037, 0.0926, 0.0274)],
				["mixamorig_RightToe_End", Vector3(-0.0217, 0.0015, -0.0003)], ["mixamorig_RightToe_End", Vector3(0.0666, -0.0583, -0.0163)]],
		},
	},
}
## Animações do Mixamo (arquivo em ANIM_DIR) com o nome que o jogo usa.
const MIXAMO_ANIMS := {"Idle_Gun": "idle", "Run": "run", "Run_Back": "run_back", "Run_Left": "run_left", "Run_Right": "run_right", "Death": "death"}
const MIXAMO_ANIM_DIR := "res://assets/models/soldier2/anims/"
const MIXAMO_LIB := "m"
const MIXAMO_CLIP := "mixamo_com" # nome que o Mixamo dá à animação dentro de cada arquivo
const LOOPED_ANIMS := ["Idle", "Idle_Gun", "Idle_Gun_Pointing", "Run", "Run_Back", "Run_Left", "Run_Right", "Run_Shoot", "Walk", "Roll"]
static var _mixamo_library: AnimationLibrary
## Poses da arma relativas ao peito (pos em metros, rot em graus: x=pitch(+ cano pra cima), y=yaw(+ esquerda), z=roll).
## A chave é o "hold" da arma em Weapons.TABLE; cada arma soma o seu "offset".
const POSES := {
	"rifle": {
		"aim": {"shoulder": true, "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.02, -0.15, -0.36), "rot": Vector3(20, 20, -15)},
		"slide": {"shoulder": true, "pocket": Vector3(0.0, 0.03, -0.05), "rot": Vector3(18, 6, -10)},
		"reload": {"shoulder": true, "rot": Vector3(10, 7, -23)},
		"throw": {"pos": Vector3(0.2, -0.16, -0.28), "rot": Vector3(-42, 5, -12)},
		"place": {"pos": Vector3(0.22, -0.12, -0.22), "rot": Vector3(-20, 25, -15)},
	},
	"pistol": {
		"aim": {"pos": Vector3(-0.05, 0.16, -0.52), "rot": Vector3(0, 0, 0)},
		"sprint": {"pos": Vector3(0.10, -0.14, -0.36), "rot": Vector3(35, 10, -10)},
		"slide": {"pos": Vector3(0.06, 0.12, -0.42), "rot": Vector3(18, 0, 0)},
		"reload": {"pos": Vector3(0.06, -0.01, -0.33), "rot": Vector3(5, 18, -30)},
		"throw": {"pos": Vector3(0.10, -0.10, -0.22), "rot": Vector3(-45, 20, -10)},
		"place": {"pos": Vector3(0.20, -0.14, -0.22), "rot": Vector3(-25, 20, -10)},
	},
}

## Pose de deslizar (graus em eixos do personagem). X positivo = gira pra trás (cabeça pra trás / perna pra frente usa negativo).
## Chaves de osso do perfil (ver PROFILES). Cada soldado pode ter a sua lista (os ângulos dependem do corpo).
const SLIDE_POSES := {
	"mixamo": [
		["hips", Vector3(14, 0, 0)],
		["spine0", Vector3(10, 0, 0)],
		["spine1", Vector3(8, 0, 0)],
		["chest", Vector3(4, 0, 0)],
		["head", Vector3(-24, 0, 0)],
		["upper_leg_r", Vector3(76, 0, 0)],
		["lower_leg_r", Vector3(-6, 0, 0)],
		["upper_leg_l", Vector3(38, 0, -18)],
		["lower_leg_l", Vector3(-118, 0, 0)],
	],
}
## Deslocamento do peito na pose de deslizar (o corpo desce e inclina pra trás)
const SLIDE_CHEST_OFFSET := Vector3(0, -0.72, 0.28)

## Só para testes de ferramenta: se definido antes de entrar na árvore, é usado no lugar do soldado padrão.
var model_override: Node3D = null
## Perfil do soldado (osso/animação). Normalmente SOLDIER_PROFILE; os testes podem trocar antes de entrar na árvore.
var profile := SOLDIER_PROFILE
var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var overlay: PoseOverlay
var ik: TwoBoneIK3D
var gun_pivot: Node3D
var gun_models := {}
var muzzle: Node3D
var r_target: Node3D
var l_target: Node3D
var hand_grip: HandGrip
var _shoulder := Vector3.ZERO ## junta do ombro direito (espaço do soldado), depois das poses do último quadro
var _placed := false
var _on_shoulder := false # a coronha está no ombro nesta pose
var _stance: PoseOverlay
var _stance_w := 1.0
var _layers_tween: Tween
var r_pole: Node3D
var l_pole: Node3D
var grenade_hand: Node3D ## alvo do punho esquerdo no arremesso
var grenade: Node3D ## o modelo, preso na palma esquerda
var _left_grip := "support"
var reload_hand: Node3D ## por onde o punho esquerdo anda (filho da arma): na arma ou nos passos da recarga
var _left_rest := Vector3.ZERO # o l_target sem a bomba puxada
var _left_curls := {} # dobra atual dos dedos da esquerda
var _step_seen := "" # passo da recarga em andamento e de onde a mão saiu nele
var _step_from := Transform3D.IDENTITY
var _step_t := 0.0
var _reload_grip := "support"

var weapon := "rifle"
var state := "aim"
var move_local := Vector2.ZERO  ## direção de movimento no espaço do rig (x=direita, y=frente)
var move_speed := 0.0
var recoil := 0.0
var pump := 0.0 # bombeada depois do tiro, de 0 a 1 (quem preenche é o Player)
var _follow := FOLLOW_OUT
var _pulled := 0.0 # quanto a peça da bomba está puxada
var reload_step := "" # passo da recarga (veja Reloader) e quanto dele já passou
var reload_t := 0.0
var throw_progress := 0.0
var thrown := "grenade" ## o que a esquerda arremessa: "grenade" ou "molotov"
var bottle: Node3D ## a garrafa, presa na palma esquerda
var _hand_turn: Node3D # o giro do punho com a garrafa ou a mina (mistura o da arma com o delas)
var place_progress := 0.0
var mine: Node3D ## a mina, presa na palma esquerda enquanto é deixada
var _place_w := 0.0 # 0 = em pé, 1 = ajoelhado com a mão no chão
var _crouch: PoseOverlay
var _throw_w := 0.0 # 0 = mão esquerda na arma, 1 = na granada (passa de uma à outra sem saltar)
var _left_reach: Node3D # alvo do punho esquerdo: na arma, na granada ou no caminho

var _cur_anim := ""
var _kept_stride := -1.0 # onde a passada parou ao sair de uma animação de andar, e há quanto tempo
var _kept_for := INF
var _sole_points := {} # pé -> [[osso, ponto]]
var _foot_up := {"Left": false, "Right": false}
var _foot_peak := {"Left": 0.0, "Right": 0.0} # o mais alto que a sola foi nesta passada
var _ankle := {"Left": 0.0, "Right": 0.0} # altura do tornozelo no quadro anterior
var _foot_quiet := {"Left": 0.0, "Right": 0.0} # s que faltam para o pé poder soar de novo
var _since_walk := INF
var _pose_pos := Vector3.ZERO
var _pose_rot := Vector3.ZERO
var _slide_w := 0.0
var _carry := 0.0
var _cut_w := 0.0
var _carry_out := CARRY_OUT_TIME
var _sprint_pole := RIGHT_POLE
var _via := {} # por onde a arma passa no meio da troca (Weapons.TABLE "sprint_via")
var _ik_w := 1.0
var _chest := -1

## Roda entre o deslizar e o IK dos braços.
class ShoulderFollow extends SkeletonModifier3D:
	var follow: Callable
	func _process_modification_with_delta(_delta: float) -> void:
		follow.call()

func _ready() -> void:
	var prof: Dictionary = PROFILES[profile]
	model = model_override if model_override != null else (load(prof["model"]) as PackedScene).instantiate()
	add_child(model)
	model.rotation_degrees.y = 180.0 # o modelo olha para +Z; o rig olha para -Z
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	if prof["library"]:
		if anim.has_animation_library(MIXAMO_LIB):
			anim.remove_animation_library(MIXAMO_LIB)
		anim.add_animation_library(MIXAMO_LIB, _get_mixamo_library())
	for n in LOOPED_ANIMS:
		if anim.has_animation(_an(n)):
			anim.get_animation(_an(n)).loop_mode = Animation.LOOP_LINEAR
	_chest = skel.find_bone(_bone("chest"))
	var sole: Dictionary = prof.get("sole", {})
	for f: String in sole:
		_sole_points[f] = sole[f].map(func(e: Array) -> Array: return [skel.find_bone(e[0]), e[1]])
	process_priority = 10 # depois do AnimationPlayer: lê a pose deste quadro

	# Arma (pivot = ponto da empunhadura, -Z = cano)
	gun_pivot = Node3D.new()
	gun_pivot.name = "GunPivot"
	add_child(gun_pivot)
	for k in Weapons.TABLE:
		var w: Dictionary = Weapons.TABLE[k]
		var g: Node3D = load(w["model"]).instantiate()
		Weapons.darken(g)
		var fix := Transform3D(Basis.from_euler(w["fix_rot"] * (PI / 180.0)), w["fix_pos"])
		g.transform = fix
		var box := fix * local_aabb(g)
		var s: float = w["length"] / box.size.x
		var holder := Node3D.new()
		holder.name = k
		holder.rotation_degrees.y = 90.0 # +X do modelo vira -Z
		holder.scale = Vector3.ONE * s
		holder.add_child(g)
		gun_pivot.add_child(holder)
		gun_models[k] = {"node": holder, "front": box.end.x * s, "back": -box.position.x * s, "top": box.end.y * s, "muzzle_y": w["muzzle_y"] * s, "butt": _butt_of(holder), "pump": null}
		if w["kind"] == "shotgun":
			var pump_part := PumpPart.split(gun_pivot, holder, w["hands"]["left"])
			if pump_part != null:
				gun_models[k]["pump"] = pump_part
				gun_models[k]["pump_rest"] = pump_part.position
	muzzle = Node3D.new()
	muzzle.name = "Muzzle"
	gun_pivot.add_child(muzzle)
	r_target = Node3D.new()
	r_target.name = "RHand"
	gun_pivot.add_child(r_target)
	l_target = Node3D.new()
	l_target.name = "LHand"
	gun_pivot.add_child(l_target)
	reload_hand = Node3D.new()
	reload_hand.name = "ReloadHand"
	gun_pivot.add_child(reload_hand)
	r_pole = Node3D.new()
	r_pole.name = "RPole"
	add_child(r_pole)
	l_pole = Node3D.new()
	l_pole.name = "LPole"
	add_child(l_pole)

	# Granada na mão esquerda (mostrada só ao arremessar)
	grenade_hand = Node3D.new()
	add_child(grenade_hand)
	_left_reach = Node3D.new()
	add_child(_left_reach)
	var palm := BoneAttachment3D.new()
	skel.add_child(palm)
	palm.bone_name = _bone("hand_l")
	grenade = load("res://assets/models/grenade.glb").instantiate()
	var gb := local_aabb(grenade)
	var unit: float = 1.0 / skel.global_transform.basis.get_scale().x # o esqueleto tem escala própria
	grenade.scale *= GRENADE_SIZE / (maxf(gb.size.x, maxf(gb.size.y, gb.size.z)) * grenade.scale.x) * unit
	grenade.position = GRENADE_IN_PALM * unit - grenade.basis * gb.get_center()
	grenade.visible = false
	palm.add_child(grenade)
	bottle = MolotovModel.build()
	# o gargalo sai do lado do polegar
	var thumb := signf(skel.get_bone_rest(skel.find_bone(_bone("hand_l") + "Thumb1")).origin.x)
	bottle.basis = Basis(Vector3.BACK, -thumb * PI / 2.0).scaled(Vector3.ONE * unit)
	bottle.position = BOTTLE_IN_PALM * unit
	bottle.visible = false
	palm.add_child(bottle)
	_hand_turn = Node3D.new()
	add_child(_hand_turn)
	mine = MineModel.build()
	mine.basis = Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * unit) # a placa virada para a palma
	mine.position = MINE_IN_PALM * unit
	mine.visible = false
	palm.add_child(mine)

	# Modificadores, nesta ordem: postura de tiro, deslizar, arma no ombro, IK dos braços e as mãos.
	_stance = PoseOverlay.new()
	_stance.rig = self
	_stance.entries = [[_bone("spine1"), Vector3(0, -BLADE_DEG, 0)], [_bone("head"), Vector3(0, BLADE_DEG, 0)],
		[_bone("shoulder_l"), Vector3(0, -REACH_DEG, 0)]]
	_stance.feet = []
	skel.add_child(_stance)
	overlay = PoseOverlay.new()
	overlay.rig = self
	overlay.entries = _pose_entries(SLIDE_POSES)
	overlay.drop = 0.62
	overlay.drop_bone = prof["drop_bone"]
	overlay.feet = []
	for f in prof["feet"]:
		overlay.feet.append([_bone(f[0]), _bone(f[1])])
	skel.add_child(overlay)
	_crouch = PoseOverlay.new()
	_crouch.rig = self
	_crouch.entries = _pose_entries(PLACE_POSES)
	_crouch.drop = PLACE_DEPTH
	_crouch.drop_bone = prof["drop_bone"]
	_crouch.feet = []
	skel.add_child(_crouch)
	var follow := ShoulderFollow.new()
	follow.follow = _follow_shoulder.bind(skel.find_bone(_bone("upper_arm_r")))
	skel.add_child(follow)
	ik = TwoBoneIK3D.new()
	skel.add_child(ik)
	ik.setting_count = 2
	ik.set_root_bone_name(0, _bone("upper_arm_r"))
	ik.set_middle_bone_name(0, _bone("lower_arm_r"))
	ik.set_end_bone_name(0, _bone("hand_r"))
	ik.set_target_node(0, ik.get_path_to(r_target))
	ik.set_pole_node(0, ik.get_path_to(r_pole))
	ik.set_root_bone_name(1, _bone("upper_arm_l"))
	ik.set_middle_bone_name(1, _bone("lower_arm_l"))
	ik.set_end_bone_name(1, _bone("hand_l"))
	ik.set_target_node(1, ik.get_path_to(_left_reach))
	ik.set_pole_node(1, ik.get_path_to(l_pole))

	hand_grip = HandGrip.new()
	skel.add_child(hand_grip)
	hand_grip.targets = [r_target, reload_hand]
	hand_grip.gun = gun_pivot
	hand_grip.prefix = _bone("hand_r").trim_suffix("RightHand")

	var arm := skel.find_bone(_bone("upper_arm_r"))
	_read_shoulder(arm)
	skel.skeleton_updated.connect(_read_shoulder.bind(arm))
	set_weapon(weapon)
	_pose_rot = POSES[_hold()]["aim"]["rot"]

## O ombro já com a postura de tiro e o deslizar (só dá para ler depois dos modificadores).
func _read_shoulder(arm: int) -> void:
	if not is_inside_tree(): # o boneco já saiu da cena (o esqueleto ainda avisa uma última vez)
		return
	_shoulder = global_transform.affine_inverse() * (skel.global_transform * skel.get_bone_global_pose(arm).origin)

## Ponta de trás da arma (espaço do gun_pivot): o meio dos vértices mais para trás.
static func _butt_of(holder: Node3D) -> Vector3:
	var points := PackedVector3Array()
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = (mi as Node3D).transform
		var n: Node = mi.get_parent()
		while n != holder:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		for v in (mi as MeshInstance3D).mesh.get_faces():
			points.append(holder.transform * (t * v))
	var end := -INF
	for v in points:
		end = maxf(end, v.z)
	var sum := Vector3.ZERO
	var count := 0
	for v in points:
		if v.z >= end - 0.02:
			sum += v
			count += 1
	return sum / count

func _an(n: String) -> String:
	return PROFILES[profile]["anim_prefix"] + n

## Nome do osso (do perfil) para uma chave como "chest" ou "hand_r".
func _bone(key: String) -> String:
	return PROFILES[profile]["bones"][key]

## Lista de pose (deslizar ou deixar a mina) com os nomes de osso do perfil.
func _pose_entries(poses: Dictionary) -> Array:
	var out: Array = []
	for e in poses[profile]:
		out.append([_bone(e[0]), e[1]])
	return out

## Biblioteca de animações do soldado do Mixamo: carregada uma vez e compartilhada.
static func _get_mixamo_library() -> AnimationLibrary:
	if _mixamo_library != null:
		return _mixamo_library
	_mixamo_library = AnimationLibrary.new()
	for game_name in MIXAMO_ANIMS:
		var sc := (load(MIXAMO_ANIM_DIR + MIXAMO_ANIMS[game_name] + ".fbx") as PackedScene).instantiate()
		var src := sc.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var a := src.get_animation(MIXAMO_CLIP).duplicate() as Animation
		sc.free()
		_mixamo_library.add_animation(game_name, a)
	return _mixamo_library

## O passo sai do pé que se vê (a pose já misturada), não de um segundo da animação: assim o som acompanha
## toque curto, troca de direção e meia-volta. Roda depois do AnimationPlayer (process_priority em _ready).
func _process(delta: float) -> void:
	for f in _foot_quiet:
		_foot_quiet[f] -= delta
	if footstep.get_connections().is_empty() or _sole_points.is_empty():
		return
	var clip := anim.current_animation.trim_prefix(PROFILES[profile]["anim_prefix"])
	_since_walk = 0.0 if FOOTSTEPS.has(clip) else _since_walk + delta
	# parado, o pé ainda pousa; deslizando, morto ou subindo no helicóptero, não há passo
	var on_foot := state != "slide" and state != "dead" and (_since_walk == 0.0 or (clip == "Idle_Gun" and _since_walk <= FOOT_LAND))
	for f: String in _foot_up:
		var ankle := _bone_height(_sole_points[f][0][0]) # o primeiro ponto da sola é do pé (tornozelo)
		var rising: bool = ankle - _ankle[f] > FOOT_RISING * delta
		_ankle[f] = ankle
		if not on_foot:
			_foot_up[f] = false
			_foot_peak[f] = 0.0
			continue
		var height := sole_height(f)
		_foot_peak[f] = maxf(_foot_peak[f], height)
		var landed: bool = _foot_peak[f] > FOOT_CLEAR or (not rising and _bone_height(_sole_points[f][2][0]) < FOOT_BALL)
		if height > FOOT_UP:
			_foot_up[f] = true
		elif height < FOOT_TOUCH and _foot_up[f] and landed:
			_foot_up[f] = false
			_foot_peak[f] = height
			if _foot_quiet[f] <= 0.0:
				_foot_quiet[f] = FOOT_GAP
				footstep.emit(f)

## Altura do ponto mais baixo da sola do pé, a partir do chão do soldado.
func sole_height(foot: String) -> float:
	var low := INF
	var to_world := skel.global_transform
	for point in _sole_points[foot]:
		low = minf(low, (to_world * (skel.get_bone_global_pose(point[0]) * (point[1] as Vector3))).y)
	return low - global_position.y

func _bone_height(bone: int) -> float:
	return (skel.global_transform * skel.get_bone_global_pose(bone).origin).y - global_position.y

## Onde está a ponta do pé (no mundo), para saber em que piso ele pisou.
func foot_position(foot: String) -> Vector3:
	var bone := skel.find_bone(_bone("toe_l" if foot == "Left" else "toe_r"))
	return skel.global_transform * skel.get_bone_global_pose(bone).origin

func set_weapon(w: String) -> void:
	weapon = w
	_sprint_pole = Weapons.TABLE[w].get("sprint_pole", RIGHT_POLE)
	_via = Weapons.TABLE[w].get("sprint_via", {})
	_carry_out = Weapons.TABLE[w].get("sprint_out", CARRY_OUT_TIME)
	for k in gun_models:
		gun_models[k]["node"].visible = (k == w)
	var info: Dictionary = gun_models[w]
	muzzle.position = Vector3(0, info["muzzle_y"], -info["front"])
	var hands: Dictionary = Weapons.TABLE[w]["hands"]
	var support: String = "cup" if _hold() == "pistol" else Weapons.TABLE[w].get("support_grip", "support")
	_place_hand(0, r_target, "trigger", hands["right"], Weapons.TABLE[w]["grip_tilt"])
	_place_hand(1, l_target, support, hands["left"], 0.0)
	_left_grip = support
	_left_rest = l_target.position
	_left_curls = GRIPS[support]["curls"]
	reload_hand.transform = l_target.transform
	_step_seen = ""
	hand_grip.trigger = hands["trigger"]

## Põe o alvo do punho e o giro da mão para o ponto "center" da pegada cair no ponto `at` da arma.
func _place_hand(i: int, target: Node3D, grip: String, at: Vector3, tilt: float) -> void:
	var g: Dictionary = GRIPS[grip]
	var turn := _grip_basis(g, tilt)
	target.transform = Transform3D(turn, at - turn * (g["center"] as Vector3))
	hand_grip.curls[i] = g["curls"]
	hand_grip.thumbs[i] = g["thumb"]
	hand_grip.twist_centers[i] = deg_to_rad(g["twist"])

## Giro da mão numa pegada (Y = dedos, Z = palma).
static func _grip_basis(g: Dictionary, tilt: float) -> Basis:
	var z: Vector3 = (g["palm"] as Vector3).normalized()
	var y: Vector3 = (g["fingers"] as Vector3).rotated(Vector3.RIGHT, -deg_to_rad(tilt))
	y = (y - z * y.dot(z)).normalized()
	return Basis(y.cross(z), y, z)

## Jeito de segurar da arma atual ("rifle" ou "pistol").
func _hold() -> String:
	return Weapons.TABLE[weapon]["hold"]

## Ponto da mão (Weapons.TABLE "hands") no espaço do soldado, na pose deste quadro.
func hand_point(point: String) -> Vector3:
	return gun_pivot.transform * (Weapons.TABLE[weapon]["hands"][point] as Vector3)

func play(n: String, blend := 0.15, speed := 1.0) -> void:
	var full := _an(n)
	if _cur_anim != full:
		var stride := _stride()
		if stride >= 0.0: # guarda a passada: meia-volta passa um instante parada
			_kept_stride = stride
			_kept_for = 0.0
		elif _kept_for < STRIDE_KEEP:
			stride = _kept_stride
		anim.play(full, blend)
		_cur_anim = full
		if stride >= 0.0 and FOOTSTEPS.has(n):
			anim.seek(_stride_time(n, stride), true) # já aplicado: a mistura começa do ponto certo
	anim.speed_scale = speed

## Onde o soldado está na passada da animação de andar que toca: 0 = pé esquerdo no chão, 0,5 = direito.
## -1 se não está andando. Trocar de direção continua a passada daqui: recomeçar do zero engolia o passo.
func _stride() -> float:
	for n: String in FOOTSTEPS:
		if _an(n) != _cur_anim or anim.current_animation != _cur_anim:
			continue
		var marks: Array = FOOTSTEPS[n]
		var length := anim.get_animation(_cur_anim).length
		var since := fposmod(anim.current_animation_position - marks[0], length)
		var half := fposmod(marks[1] - marks[0], length) # do esquerdo ao direito
		return 0.5 * since / half if since < half else 0.5 + 0.5 * (since - half) / (length - half)
	return -1.0

## O segundo da animação `n` que corresponde a esse ponto da passada.
func _stride_time(n: String, stride: float) -> float:
	var marks: Array = FOOTSTEPS[n]
	var length := anim.get_animation(_an(n)).length
	var half := fposmod(marks[1] - marks[0], length)
	var since := stride * 2.0 * half if stride < 0.5 else half + (stride - 0.5) * 2.0 * (length - half)
	return fposmod(marks[0] + since, length)

func play_once(n: String, blend := 0.1) -> void:
	var full := _an(n)
	anim.play(full, blend)
	_cur_anim = full

func get_muzzle_transform() -> Transform3D:
	return muzzle.global_transform

func chest_local() -> Vector3:
	if _chest < 0:
		return Vector3(0, 1.25, 0)
	var g: Vector3 = skel.global_transform * skel.get_bone_global_pose(_chest).origin
	# ajoelhando, a leitura ainda é a do corpo em pé (os ajustes da pose vêm depois)
	return global_transform.affine_inverse() * g + PLACE_CHEST_OFFSET * smoothstep(0.0, 1.0, _place_w)

func update_rig(delta: float) -> void:
	_kept_for += delta
	# --- animação base (pernas) ---
	match state:
		"dead":
			pass
		"slide":
			play("Idle_Gun", 0.12, 1.0)
		"sprint":
			play("Run", 0.15, clamp(move_speed / 6.5, 0.6, 1.6))
		_:
			if move_speed < 0.4:
				play("Idle_Gun", 0.2, 1.0)
			else:
				var sp: float = clamp(move_speed / 5.0, 0.5, 1.5)
				var d := move_local
				if abs(d.y) >= abs(d.x):
					play("Run" if d.y > 0 else "Run_Back", 0.18, sp)
				else:
					play("Run_Right" if d.x > 0 else "Run_Left", 0.18, sp)

	# --- deslizar (peso da pose) ---
	var sw := 1.0 if state == "slide" else 0.0
	_slide_w = move_toward(_slide_w, sw, delta * (7.0 if sw > 0.0 else 4.0))
	overlay.weight = _slide_w
	overlay.active = _slide_w > 0.001
	var kneeling := state == "place" and place_progress < PLACE_UP
	_place_w = move_toward(_place_w, 1.0 if kneeling else 0.0, delta * PLACE_SPEED)
	_crouch.weight = smoothstep(0.0, 1.0, _place_w)
	_crouch.active = _place_w > 0.001
	_square_up(delta)

	_place_gun(delta)

	# polos dos cotovelos (pra fora e pra baixo)
	var chest := chest_local()
	r_pole.position = RIGHT_POLE.lerp(_sprint_pole, _carry) + _via.get("pole", Vector3.ZERO) * _bump(_carry) + Vector3(0, chest.y, 0)
	var left := Vector3(-0.7, chest.y - 0.5, 0.25)
	if _hold() == "pistol" and state == "aim":
		r_pole.position = Vector3(0.6, chest.y - 0.6, 0.0)
		left = Vector3(-0.6, chest.y - 0.6, 0.0)
	if state == "reload": # recarregando, o cotovelo de apoio abre para baixo e para a frente, longe do peito
		left = RELOAD_POLE + Vector3(0, chest.y, 0)
	r_pole.position += SLIDE_CHEST_OFFSET * _slide_w # deslizando, os cotovelos descem com o corpo
	left += SLIDE_CHEST_OFFSET * _slide_w
	l_pole.position = left if l_pole.position == Vector3.ZERO else l_pole.position.lerp(left, 1.0 - exp(-delta * POLE_FOLLOW))

	# --- IK ---
	var want_ik := 0.0 if state == "dead" else 1.0
	_ik_w = move_toward(_ik_w, want_ik, delta * 4.0)
	ik.influence = _ik_w
	ik.active = _ik_w > 0.001
	gun_pivot.visible = state != "dead" or _ik_w > 0.5
	hand_grip.weights[0] = _ik_w
	hand_grip.weights[1] = _ik_w
	_move_left_hand(delta)

	# --- arremesso de granada: mão esquerda vai de trás da cabeça para frente ---
	var throwing := state == "throw"
	if throwing:
		var t: float = clamp((throw_progress - 0.2) / 0.25, 0.0, 1.0) # antes disso a mão está indo pegar
		var e := t * t * (3.0 - 2.0 * t)
		var back := Vector3(-0.32, chest.y + 0.38, 0.28)
		var front := Vector3(-0.12, chest.y + 0.22, -0.62)
		grenade_hand.position = back.lerp(front, e) if throw_progress < 0.45 else front.lerp(Vector3(-0.25, chest.y - 0.25, -0.2), clamp((throw_progress - 0.45) / 0.55, 0.0, 1.0))
		# a garrafa: palma virada para a cabeça, dedos de cima para a frente, gargalo para cima e para trás
		var fingers := Vector3(0.0, 0.95, -0.3).lerp(Vector3(0.0, 0.5, -0.87), e).normalized()
		grenade_hand.basis = Basis(fingers.cross(Vector3.RIGHT), fingers, Vector3.RIGHT)
	_throw_w = move_toward(_throw_w, 1.0 if throwing else 0.0, delta * THROW_BLEND)
	_aim_left_hand()
	if state == "place": # palma para baixo, dedos para a frente e um pouco para baixo
		var down := Vector3(0.0, -0.3, -0.95).normalized()
		var palm_down := Vector3(0.0, -0.95, 0.3).normalized()
		grenade_hand.basis = Basis(down.cross(palm_down), down, palm_down)
	mine.visible = state == "place" and place_progress < PLACE_DROPPED and _place_w > 0.3
	_turn_left_hand()
	var holding := throwing and throw_progress < 0.44 and _throw_w > 0.5
	grenade.visible = holding and thrown == "grenade"
	bottle.visible = holding and thrown == "molotov"

## Com a granada o punho fora da arma segue o antebraço; a garrafa ele mantém em pé e a mina, deitada.
func _turn_left_hand() -> void:
	var w := maxf(_place_w, _throw_w if thrown == "molotov" else 0.0)
	if w > 0.0:
		var on_gun := reload_hand.global_basis.get_rotation_quaternion()
		var held := grenade_hand.global_basis.get_rotation_quaternion()
		_hand_turn.global_basis = Basis(on_gun.slerp(held, smoothstep(0.0, 1.0, w)))
		hand_grip.targets[1] = _hand_turn
		hand_grip.turns[1] = 1.0
	else:
		hand_grip.targets[1] = reload_hand
		hand_grip.turns[1] = 1.0 - _throw_w

## A mão esquerda na arma (com a bomba puxada, se for o caso) ou nos passos da recarga.
func _move_left_hand(delta: float) -> void:
	l_target.position = _left_rest + Vector3(0, 0, PUMP_TRAVEL * sin(PI * pump))
	var reloading := state == "reload" and reload_step != ""
	if not reloading:
		_step_seen = ""
	var goal := _reload_goal() if reloading else l_target.transform
	_follow = move_toward(_follow, RELOAD_FOLLOW, delta * FOLLOW_RAMP) if reloading else FOLLOW_OUT
	var a := 1.0 - exp(-delta * _follow)
	if reloading or reload_hand.position.distance_to(goal.origin) > 0.02:
		reload_hand.transform = reload_hand.transform.interpolate_with(goal, a)
	else:
		reload_hand.transform = goal
	var pulled := PUMP_TRAVEL * sin(PI * pump)
	if reloading and reload_step == "pump": # a peça só anda depois que a mão chega, e vai com ela
		var hand_z := minf(reload_hand.position.z, goal.origin.z) # vindo de trás, só puxa o que o passo já puxou
		pulled = clampf(hand_z - l_target.position.z, 0.0, PUMP_TRAVEL) if reload_t >= PUMP_GRAB else 0.0
	elif state == "throw" or state == "place": # a mão saiu da arma: a peça fecha, sem ir e voltar sozinha
		pulled = move_toward(_pulled, 0.0, delta * PUMP_CLOSE)
	_pull_pump(pulled)
	var grip := _left_grip
	if state == "throw": # a esquerda solta a arma para a granada
		grip = "bottle" if thrown == "molotov" else "grenade"
	elif state == "place":
		grip = "disc"
	elif reloading:
		grip = _grip_name(_reload_grip)
	var g: Dictionary = GRIPS[grip]
	_left_curls = _blend_curls(_left_curls, g["curls"], a)
	hand_grip.curls[1] = _left_curls
	hand_grip.thumbs[1] = g["thumb"]
	hand_grip.thumb_in_hand[1] = g.get("thumb_local", false)
	if g.has("twist"): # suave: um salto aqui torce o antebraço de um quadro para o outro
		hand_grip.twist_centers[1] = lerpf(hand_grip.twist_centers[1], deg_to_rad(g["twist"]), a)

## Puxa a peça da bomba do modelo `back` metros para trás (no espaço da arma).
func _pull_pump(back: float) -> void:
	_pulled = back
	var part: MeshInstance3D = gun_models[weapon]["pump"]
	if part == null:
		return
	var parent := part.get_parent() as Node3D
	var to_parent: Basis = parent.global_transform.basis.inverse() * gun_pivot.global_transform.basis
	part.position = (gun_models[weapon]["pump_rest"] as Vector3) + to_parent * Vector3(0, 0, back)

## Onde o punho está no passo atual da recarga: cada trecho vai de um ponto ao seguinte.
func _reload_goal() -> Transform3D:
	if reload_step != _step_seen or reload_t < _step_t: # cartuchos seguidos repetem o nome do passo
		_step_seen = reload_step
		_step_from = reload_hand.transform
	_step_t = reload_t
	var from := _step_from
	var start := 0.0
	for p in RELOAD_PATHS[reload_step]:
		var to := _reload_pose(p[0], p[1])
		var end: float = p[2]
		_reload_grip = p[1]
		if reload_t <= end:
			return from.interpolate_with(to, smoothstep(start, end, reload_t))
		from = to
		start = end
	return from

## Punho (espaço da arma) para a palma, na pegada `grip`, cair no ponto.
func _reload_pose(point: String, grip: String) -> Transform3D:
	var g: Dictionary = GRIPS[_grip_name(grip)]
	var hands: Dictionary = Weapons.TABLE[weapon]["hands"]
	var turn := _grip_basis(g, 0.0)
	var at: Vector3
	match point:
		"vest", "belt":
			var chest := chest_local()
			var on_body := Vector3(0, chest.y, chest.z * 0.5) + (VEST if point == "vest" else BELT)
			at = gun_pivot.transform.affine_inverse() * on_body
			turn = gun_pivot.transform.basis.inverse() * turn
		"mag_down":
			at = (hands["mag"] as Vector3) + MAG_DOWN
		"bolt_back":
			at = (hands["bolt"] as Vector3) + BOLT_BACK
		"left_back":
			at = (hands["left"] as Vector3) + Vector3(0, 0, PUMP_TRAVEL)
		_:
			at = hands[point]
	return Transform3D(turn, at - turn * (g["center"] as Vector3))

## Nome da pegada: a de apoio é a da arma, e o pente da pistola entra por baixo do cabo.
func _grip_name(grip: String) -> String:
	if grip == "support":
		return _left_grip
	if grip == "mag": # cada jeito de arma pega o pente de um lado
		return Weapons.TABLE[weapon].get("mag_grip", "mag_pistol" if _hold() == "pistol" else "mag")
	return grip

static func _blend_curls(from: Dictionary, to: Dictionary, a: float) -> Dictionary:
	var out := {}
	for finger in to:
		var old: Array = from.get(finger, to[finger])
		var angles := []
		for j in (to[finger] as Array).size():
			angles.append(lerpf(old[j], to[finger][j], a))
		out[finger] = angles
	return out

## A mão esquerda vai para a arma, para a granada ou está no caminho. O caminho contorna o ombro por
## fora: em linha reta ela passaria dentro dele e o cotovelo viraria num estalo.
func _aim_left_hand() -> void:
	var on_gun: Vector3 = (gun_pivot.transform * reload_hand.transform).origin
	if _place_w > 0.0:
		_left_reach.position = on_gun.lerp(PLACE_HAND, smoothstep(0.0, 1.0, _place_w))
		return
	if _throw_w <= 0.0:
		_left_reach.position = on_gun
		return
	var s := smoothstep(0.0, 1.0, _throw_w)
	var shoulder := _bone_at("upper_arm_l").origin
	var side := shoulder + THROW_SIDE
	var on_path: Vector3 = on_gun.lerp(side, s).lerp(side.lerp(grenade_hand.position, s), s)
	_left_reach.position = shoulder + (on_path - shoulder).limit_length(THROW_REACH)

## O ombro deste quadro (já com a postura e o deslizar): a arma encostada nele vai junto. Sem isto
## ela fica um quadro atrás e a mão escapa enquanto o corpo desce.
func _follow_shoulder(arm: int) -> void:
	var before := _shoulder
	_read_shoulder(arm)
	if _on_shoulder:
		gun_pivot.position += (_shoulder - before) * (1.0 - _carry)
	_aim_left_hand()

## Tiro logo depois de soltar o Shift: a arma já aponta neste quadro, para o clarão e o traço saírem do cano na mira.
func snap_to_aim() -> void:
	if _carry > 0.0:
		_carry = 0.0
		_place_gun(0.0)

## 0 nas duas pontas da troca e 1 no meio dela.
static func _bump(t: float) -> float:
	return 4.0 * t * (1.0 - t)

## Onde a arma fica neste quadro. Mirando, recarregando e deslizando a coronha vai no ombro;
## nas outras poses (e na pistola) a posição é a partir do peito. A corrida vai por cima (_carry), para a
## troca seguir sempre o mesmo caminho na frente do corpo, mesmo interrompida no meio.
func _place_gun(delta: float) -> void:
	var sprinting := state == "sprint"
	if sprinting:
		_carry = lerpf(_carry, 1.0, 1.0 - exp(-delta * CARRY_IN))
	elif state != "dead": # caindo, a arma fica onde estava até sumir
		_carry = move_toward(_carry, 0.0, delta / float(CARRY_CUT.get(state, _carry_out)))
	_cut_w = move_toward(_cut_w, 1.0 if sprinting else 0.0, delta / CUT_TURN_TIME)
	var key := "aim" if sprinting else state # correndo, a mira fica pronta por baixo
	var off_shoulder: bool = Weapons.TABLE[weapon].has("reload_pose") # a bullpup tem o pente atrás do cabo
	# no último passo da recarga ela já volta à mira, para o tiro seguinte não sair com o cano no alto
	if key == "dead" or (key == "reload" and reload_step == "back" and off_shoulder):
		key = "aim"
	var poses: Dictionary = POSES[_hold()]
	var pose: Dictionary = poses.get(key, poses["aim"])
	if key == "reload" and off_shoulder: # sai do ombro para recarregar
		pose = Weapons.TABLE[weapon]["reload_pose"]
	var turns: Dictionary = Weapons.TABLE[weapon].get("pose_rot", {}) # ajuste do giro da arma numa pose
	var tr: Vector3 = (pose["rot"] as Vector3) + (turns.get(key, Vector3.ZERO) as Vector3)
	var k: float = 1.0 - exp(-delta * 14.0)
	_pose_rot = _pose_rot.lerp(tr, k)
	recoil = move_toward(recoil, 0.0, delta * 1.2)
	recoil = lerp(recoil, 0.0, 1.0 - exp(-delta * 18.0))

	var shouldered: bool = pose.get("shoulder", false) and Weapons.TABLE[weapon]["stock"]
	_on_shoulder = shouldered
	var carry: Dictionary = poses["sprint"]
	var carry_rot: Vector3 = (carry["rot"] as Vector3) + (turns.get("sprint", Vector3.ZERO) as Vector3)
	var rot: Vector3 = _pose_rot.lerp(carry_rot, _carry) + _via.get("rot", Vector3.ZERO) * _bump(_carry) + Vector3(recoil * 40.0, 0, 0)
	var turn := Basis.from_euler(rot * (PI / 180.0), EULER_ORDER_YXZ)
	var at: Vector3
	if shouldered:
		# a coronha se mede com o giro já da pose: com o giro antigo a arma comprida atrás pularia na cara
		var seat := Basis.from_euler((tr + Vector3(recoil * 40.0, 0, 0)) * (PI / 180.0), EULER_ORDER_YXZ)
		at = _shoulder + SHOULDER_POCKET + (pose.get("pocket", Vector3.ZERO) as Vector3) - seat * (gun_models[weapon]["butt"] as Vector3)
		if key == "aim": # andando, o tronco balança: quem encostava no colete afasta um pouco
			at += (Weapons.TABLE[weapon].get("walk_offset", Vector3.ZERO) as Vector3) * clampf(move_speed / 3.6, 0.0, 1.0)
			# voltando da corrida a arma chega antes de o tronco girar de volta: até lá ela fica um pouco afastada
			if _cut_w > 0.0:
				at += (_via.get("settle", Vector3.ZERO) as Vector3) * (1.0 - _stance_w)
	else:
		var chest := chest_local()
		var follow_z := chest.z if key == "reload" and off_shoulder else chest.z * 0.5 # andando, junto do peito
		at = Vector3(0, chest.y, follow_z) + (pose.get("pos", SHOULDERLESS) as Vector3) + SLIDE_CHEST_OFFSET * _slide_w
		if key == "reload" and off_shoulder:
			at += WALK_CLEAR * clampf(move_speed / 3.6, 0.0, 1.0)
	if CARRY_CUT.has(key):
		at += CUT_CLEAR * _cut_w
	# suavizar só a distância até o ombro: a troca de pose é suave e a arma não fica para trás
	# quando o ombro anda rápido (ao deslizar)
	var extra: Dictionary = Weapons.TABLE[weapon].get("pose_offsets", {}) # ajuste da arma numa pose
	var rel: Vector3 = at + Weapons.TABLE[weapon]["offset"] + (extra.get(key, Vector3.ZERO) as Vector3) - _shoulder
	_pose_pos = rel if not _placed else _pose_pos.lerp(rel, k)
	_placed = true
	var chest_now := chest_local()
	var carry_at: Vector3 = Vector3(0, chest_now.y, chest_now.z * 0.5) + (carry["pos"] as Vector3) + SLIDE_CHEST_OFFSET * _slide_w \
		+ Weapons.TABLE[weapon]["offset"] + (extra.get("sprint", Vector3.ZERO) as Vector3)
	var held: Vector3 = _pose_pos.lerp(carry_at - _shoulder, _carry) + _via.get("pos", Vector3.ZERO) * _bump(_carry)
	var kick := recoil * (KICK_SHOULDERED if shouldered else KICK_FREE)
	gun_pivot.transform = Transform3D(turn, _shoulder + held + turn.z * kick)

## Postura de tiro: andando de lado a animação gira o tronco; aqui o tronco volta a encarar o alvo
## (de lado só o quanto a pegada pede) e a cabeça olha para a frente.
func _square_up(delta: float) -> void:
	var aiming := state == "aim" or state == "reload"
	_stance_w = move_toward(_stance_w, 1.0 if aiming else 0.0, delta * 6.0)
	_stance.weight = _stance_w
	_stance.active = _stance_w > 0.001
	var rifle := _hold() == "rifle"
	var blade := BLADE_DEG if rifle else 0.0
	var line := _bone_at("upper_arm_r").origin - _bone_at("upper_arm_l").origin
	var turn := -blade - rad_to_deg(atan2(-line.z, line.x))
	var look := _bone_at("head").basis.z
	_stance.entries[0][1] = Vector3(0, turn, 0)
	_stance.entries[1][1] = Vector3(0, -rad_to_deg(atan2(-look.x, -look.z)) - turn, 0)
	_stance.entries[2][1] = Vector3(0, -REACH_DEG if rifle else 0.0, 0)

## Liga ou desliga as camadas que o jogo põe por cima da animação (mira, postura, deslizar e mãos na arma).
## O resgate e a cena final desligam: quem manda é a animação. Com `fade` > 0 a força desce até 0 nesse tempo e só então
## cada camada desliga. Ligar volta tudo com força 1.
func set_game_layers(on: bool, fade := 0.0) -> void:
	var layers: Array[SkeletonModifier3D] = [ik, _stance, overlay, _crouch, hand_grip]
	if _layers_tween != null:
		_layers_tween.kill()
		_layers_tween = null
	if on:
		for m in layers:
			m.active = true
			m.influence = 1.0
		_cur_anim = "" # o próximo update_rig volta a tocar a animação do jogo, mesmo que a de antes fosse a mesma
		return
	_on_shoulder = false
	if fade <= 0.0:
		for m in layers:
			m.active = false
		return
	_layers_tween = create_tween()
	_layers_tween.set_parallel(true)
	for m in layers:
		_layers_tween.tween_property(m, "influence", 0.0, fade)
	_layers_tween.chain().tween_callback(func() -> void:
		for m in layers:
			m.active = false)

## Osso na pose só da animação (antes dos ajustes), no espaço do soldado.
func _bone_at(key: String) -> Transform3D:
	var bone := skel.find_bone(_bone(key))
	return global_transform.affine_inverse() * skel.global_transform * skel.get_bone_global_pose(bone)

static func local_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	return box
