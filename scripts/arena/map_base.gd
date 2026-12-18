class_name MapBase
extends RefCounted
## Mapa 1: BASE MILITAR. Pátio de 56 x 56 m cercado por muro, com hangares, alojamento,
## torre de holofote, caça e caminhões. Os infectados entram pelas brechas do muro.
##
## Modelos: biblioteca "base" (assets/models/base/base_militar.glb) e os props antigos
## de assets/models/arena. Tamanhos de cada peça em metros (escala 1) estão no comentário
## de cada linha, para ajudar a escolher a escala.

const INFO := {
	"id": "base",
	"nome": "BASE MILITAR",
	"curto": "BASE",
	"linha": "PÁTIO CERCADO · HANGARES · HOLOFOTES",
}

## Chão: asfalto rachado com manchas de mato (shader de ArenaGround).
const CHAO := "asfalto"
const VEGETACAO := true
## Onde o soldado começa a partida (o pátio em volta precisa ficar livre).
const NASCIMENTO := Vector3(0, 0, 0)

## Brechas no muro por onde a horda entra.
## "lado": norte (z-), sul (z+), leste (x+), oeste (x-). "onde": posição ao longo do muro.
const BRECHAS: Array[Dictionary] = [
	{"lado": "norte", "onde": -9.0, "largura": 5.0},
	{"lado": "norte", "onde": 7.0, "largura": 4.5},
	{"lado": "sul", "onde": -14.0, "largura": 4.5},
	{"lado": "sul", "onde": 8.0, "largura": 5.0},
	{"lado": "oeste", "onde": 3.0, "largura": 5.0},
	{"lado": "leste", "onde": -4.0, "largura": 4.5},
]

## Luzes alaranjadas no alto do pátio (os pontos no chão; a altura fica em ArenaLighting).
const LUZES: Array[Vector3] = [
	Vector3(-13, 0, -12), Vector3(13, 0, -12), Vector3(-13, 0, 13), Vector3(13, 0, 13),
	Vector3(0, 0, 0), Vector3(0, 0, -20), Vector3(0, 0, 20), Vector3(-24, 0, 0), Vector3(24, 0, 0),
]

## Postes na linha do muro, braço para dentro.
const POSTES: Array[Dictionary] = [
	{"modelo": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(-20, 0, -28.4), "rot_y": 0, "inclina": 0, "pisca": true},
	{"modelo": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(22, 0, -28.4), "rot_y": 0, "inclina": 5, "pisca": false},
	{"modelo": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(-22, 0, 28.4), "rot_y": 180, "inclina": 0, "pisca": false},
	{"modelo": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(20, 0, 28.4), "rot_y": 180, "inclina": -4, "pisca": false},
	{"modelo": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(28.4, 0, 12), "rot_y": -90, "inclina": 0, "pisca": false},
	{"modelo": "res://assets/models/arena/StreetLights.gltf", "pos": Vector3(-28.4, 0, -12), "rot_y": 90, "inclina": 6, "pisca": false},
]

## Tudo que fica no pátio. "colisao": "alta" segura o tiro em pé, "baixa" deixa passar por cima, "" = só enfeite.
## "forma"/"tamanho": pegada no chão da colisão (x e z; para cilindro, tamanho.x é o diâmetro).
const PECAS: Array[Dictionary] = [
	# --- prédios (3,74 x 1,50 x 2,26 m na escala 1) ---
	{"id": "hangar_oeste", "modelo": "base:hangar_grande", "pos": Vector3(-17.5, 0, -17.5), "rot_y": 0, "escala": 3.2,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(11.9, 0, 7.2)},
	# 2,24 x 1,30 x 2,24
	{"id": "hangar_leste", "modelo": "base:hangar_pequeno", "pos": Vector3(16.5, 0, -18.5), "rot_y": 0, "escala": 3.2,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(7.1, 0, 7.1)},
	# 3,75 x 2,77 x 2,03
	{"id": "alojamento", "modelo": "base:alojamento", "pos": Vector3(19.0, 0, 15.0), "rot_y": 90, "escala": 2.1,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(4.3, 0, 7.9)},
	# 1,87 x 1,55 x 3,26
	{"id": "galpao", "modelo": "base:galpao", "pos": Vector3(-19.0, 0, 14.0), "rot_y": 0, "escala": 2.1,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(3.9, 0, 6.8)},
	# --- torres (0,44 x 1,89 x 0,64 / 1,67 x 1,72 x 0,39) ---
	{"id": "holofote", "modelo": "base:torre_holofote", "pos": Vector3(0, 0, -23.5), "rot_y": 180, "escala": 4.2,
		"colisao": "baixa", "forma": "cilindro", "tamanho": Vector3(2.0, 0, 0)},
	{"id": "guarita_oeste", "modelo": "base:guarita", "pos": Vector3(-24.0, 0, -4.0), "rot_y": 90, "escala": 2.9,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(1.4, 0, 4.4)},
	{"id": "guarita_leste", "modelo": "base:guarita2", "pos": Vector3(24.0, 0, 5.0), "rot_y": -90, "escala": 2.9,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(1.4, 0, 4.4)},
	# --- caça parado no pátio oeste (1,11 x 0,43 x 1,64; as asas ficam altas, a pegada é só a fuselagem) ---
	{"id": "caca", "modelo": "base:jato", "pos": Vector3(-12.0, 0, 5.0), "rot_y": 290, "escala": 4.6,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(2.0, 0, 7.4)},
	# --- caminhões (0,50 x 0,61 x 1,39) ---
	{"id": "caminhao_a", "modelo": "base:caminhao", "pos": Vector3(9.5, 0, -6.5), "rot_y": 108, "escala": 4.3,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(2.2, 0, 6.0)},
	{"id": "caminhao_b", "modelo": "base:caminhao", "pos": Vector3(-11.0, 0, -8.0), "rot_y": 255, "escala": 4.3,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(2.2, 0, 6.0)},
	# --- muros anti-explosão: cobertura no meio do pátio (0,22 x 1,09 x 2,21) ---
	{"id": "muro_a", "modelo": "base:muro_blindado", "pos": Vector3(6.5, 0, 12.0), "rot_y": 0, "escala": 2.7,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(0.7, 0, 6.0)},
	{"id": "muro_b", "modelo": "base:muro_blindado", "pos": Vector3(-7.0, 0, 16.5), "rot_y": 90, "escala": 2.7,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(6.0, 0, 0.7)},
	{"id": "muro_c", "modelo": "base:muro_blindado", "pos": Vector3(13.5, 0, -1.0), "rot_y": 90, "escala": 2.7,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(6.0, 0, 0.7)},
	{"id": "muro_d", "modelo": "base:muro_blindado", "pos": Vector3(-17.0, 0, 0.5), "rot_y": 0, "escala": 2.7,
		"colisao": "alta", "forma": "box", "tamanho": Vector3(0.7, 0, 6.0)},
	# --- carga baixa: dá pra atirar por cima (1,75 x 0,59 x 2,24 / 1,02 x 0,70 x 2,10) ---
	{"id": "misseis", "modelo": "base:misseis", "pos": Vector3(21.0, 0, -8.5), "rot_y": 0, "escala": 2.4,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(4.2, 0, 5.4)},
	{"id": "plataforma", "modelo": "base:plataforma", "pos": Vector3(-21.0, 0, -9.5), "rot_y": 0, "escala": 2.4,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(2.4, 0, 5.0)},
	{"id": "tenda", "modelo": "base:tenda", "pos": Vector3(3.0, 0, 20.5), "rot_y": 18, "escala": 3.6,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(4.4, 0, 5.1)},
	# --- barris e engradados: baixos, só enfeite perto das coisas ---
	{"id": "barris_a", "modelo": "base:barris_mil", "pos": Vector3(12.0, 0, 6.5), "rot_y": 20, "escala": 1.7,
		"colisao": "baixa", "forma": "cilindro", "tamanho": Vector3(1.4, 0, 0)},
	{"id": "barris_b", "modelo": "base:barris_mil", "pos": Vector3(-12.5, 0, 21.0), "rot_y": 140, "escala": 1.7,
		"colisao": "baixa", "forma": "cilindro", "tamanho": Vector3(1.4, 0, 0)},
	{"id": "caixas_a", "modelo": "base:caixas_mil", "pos": Vector3(-5.5, 0, -14.5), "rot_y": 10, "escala": 1.6,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(1.6, 0, 1.2)},
	{"id": "caixas_b", "modelo": "base:caixas_mil", "pos": Vector3(18.5, 0, 22.0), "rot_y": 70, "escala": 1.6,
		"colisao": "baixa", "forma": "box", "tamanho": Vector3(1.6, 0, 1.2)},
	# --- enfeite solto, sem colisão ---
	{"id": "caixote_a", "modelo": "base:caixote", "pos": Vector3(-9.0, 0, -19.0), "rot_y": 32, "escala": 2.2, "colisao": ""},
	{"id": "caixote_b", "modelo": "base:caixote", "pos": Vector3(22.0, 0, 2.0), "rot_y": 200, "escala": 2.2, "colisao": ""},
	{"id": "caixote_c", "modelo": "base:caixote", "pos": Vector3(0.5, 0, 24.0), "rot_y": 95, "escala": 2.2, "colisao": ""},
	{"id": "pneus", "modelo": "res://assets/models/arena/Wheels_Stack.gltf", "pos": Vector3(-20.5, 0, 6.5), "rot_y": 0, "escala": 1.0, "colisao": ""},
	{"id": "pallet_a", "modelo": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(5.0, 0, -11.0), "rot_y": 237, "escala": 1.0, "colisao": ""},
	{"id": "pallet_b", "modelo": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(-21.5, 0, 20.0), "rot_y": 120, "escala": 1.0, "colisao": ""},
	{"id": "lixo_a", "modelo": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(16.0, 0, 9.5), "rot_y": 310, "escala": 0.5, "colisao": ""},
	{"id": "lixo_b", "modelo": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(-3.0, 0, -22.0), "rot_y": 112, "escala": 0.5, "colisao": ""},
	{"id": "bloco_a", "modelo": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(8.0, 0, 17.5), "rot_y": 169, "escala": 1.0, "colisao": ""},
	{"id": "bloco_b", "modelo": "res://assets/models/arena/CinderBlock.gltf", "pos": Vector3(-16.0, 0, -2.0), "rot_y": 30, "escala": 1.0, "colisao": ""},
]

## Manchas de mato nas rachaduras do asfalto: (x, z, raio). Base abandonada, não mato alto:
## poucas manchas e pequenas, para o pátio continuar com cara de concreto.
const MATO: Array[Vector3] = [
	Vector3(7.5, -16.0, 2.2), Vector3(-22.0, 8.0, 2.6), Vector3(-15.0, -22.0, 2.4),
	Vector3(20.0, 18.0, 2.2), Vector3(-25.0, -16.0, 2.0), Vector3(10.0, 24.0, 2.4),
	Vector3(25.0, -20.0, 2.2), Vector3(-2.0, -26.0, 2.0), Vector3(-24.0, 25.0, 2.4),
	Vector3(24.0, 10.0, 1.8), Vector3(-9.0, 9.0, 1.8), Vector3(16.0, -4.0, 1.8),
]

## Luz do céu e névoa deste mapa (o lado de fora é escuro nos dois mapas).
const AMBIENTE := {
	"ceu": Color(0.015, 0.018, 0.026),
	"ambiente_cor": Color(0.34, 0.40, 0.54),
	"ambiente_energia": 0.50,
	"nevoa_cor": Color(0.038, 0.048, 0.068),
	"nevoa_densidade": 0.010,
	"lua_energia": 0.50,
	"lampada_cor": Color(1.0, 0.62, 0.3),
}

static func data() -> Dictionary:
	return {
		"info": INFO, "chao": CHAO, "vegetacao": VEGETACAO, "brechas": BRECHAS,
		"luzes": LUZES, "postes": POSTES, "pecas": PECAS, "mato": MATO,
		"ambiente": AMBIENTE, "cenario": [], "nascimento": NASCIMENTO,
	}
