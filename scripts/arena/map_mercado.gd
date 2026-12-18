class_name MapMercado
extends RefCounted
## Mapa 2: ESTACIONAMENTO DO MERCADO, à noite. O pátio de 56 x 56 m fica no meio do
## estacionamento de um shopping: fachada e lojas ao norte, ilhas com árvores, barracas
## no meio e as vagas em volta. Os infectados entram pelas brechas do muro.
##
## O cenário é um modelo só (assets/models/mercado/estacionamento.glb). A colisão dele não
## vem do modelo: é a tabela COLISAO abaixo, gerada por tools/mapa_colisao.gd a partir da
## própria geometria (tudo que tem altura entre 0,40 m e 6 m vira caixa).

const INFO := {
	"id": "mercado",
	"nome": "ESTACIONAMENTO DO MERCADO",
	"curto": "MERCADO",
	"linha": "SHOPPING FECHADO · VAGAS VAZIAS",
}

const CHAO := "asfalto_liso"
const VEGETACAO := false
## O soldado começa num corredor livre entre as ilhas de vagas, não no meio do estacionamento.
const NASCIMENTO := Vector3(-6.0, 0, -8.0)

## O modelo do cenário (sem colisão). O deslocamento em Z encosta a fachada no muro norte.
const CENARIO: Array[Dictionary] = [
	{"modelo": "res://assets/models/mercado/estacionamento.glb", "pos": Vector3(0, 0, -3.0), "rot_y": 0, "escala": 1.0},
]

## Brechas no muro: ficam nos corredores livres entre as ilhas de vagas.
const BRECHAS: Array[Dictionary] = [
	{"lado": "norte", "onde": 20.0, "largura": 5.0},
	{"lado": "sul", "onde": -14.5, "largura": 4.5},
	{"lado": "sul", "onde": 6.0, "largura": 4.5},
	{"lado": "oeste", "onde": -21.5, "largura": 4.0},
	{"lado": "oeste", "onde": -5.5, "largura": 5.0},
	{"lado": "oeste", "onde": 11.0, "largura": 4.5},
	{"lado": "leste", "onde": -21.5, "largura": 4.0},
	{"lado": "leste", "onde": 13.5, "largura": 5.0},
]

## Luzes altas do estacionamento (os pontos no chão). São muitas: o modelo do shopping é escuro
## e o pátio inteiro precisa ficar legível de cima.
const LUZES: Array[Vector3] = [
	Vector3(-19, 0, -18), Vector3(0, 0, -20), Vector3(19, 0, -18),
	Vector3(-20, 0, -6), Vector3(-6, 0, -8), Vector3(8, 0, -6), Vector3(20, 0, -6),
	Vector3(-19, 0, 6), Vector3(0, 0, 4), Vector3(19, 0, 7),
	Vector3(-14, 0, 18), Vector3(2, 0, 20), Vector3(18, 0, 18),
]

## Sem postes próprios: os postes já estão no modelo do estacionamento.
const POSTES: Array[Dictionary] = []

## Umas poucas peças soltas no asfalto (o cenário já traz carros, ilhas e barracas).
const PECAS: Array[Dictionary] = [
	{"id": "barreira_a", "modelo": "res://assets/models/arena/PlasticBarrier.gltf", "pos": Vector3(-12.0, 0, -20.0), "rot_y": 90, "escala": 1.0, "colisao": ""},
	{"id": "barreira_b", "modelo": "res://assets/models/arena/PlasticBarrier.gltf", "pos": Vector3(11.0, 0, -20.0), "rot_y": 90, "escala": 1.0, "colisao": ""},
	{"id": "barreira_c", "modelo": "res://assets/models/arena/TrafficBarrier_2.gltf", "pos": Vector3(-2.0, 0, 13.0), "rot_y": 0, "escala": 1.0, "colisao": ""},
	{"id": "lixo_a", "modelo": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(-16.0, 0, -4.0), "rot_y": 40, "escala": 0.5, "colisao": ""},
	{"id": "lixo_b", "modelo": "res://assets/models/arena/TrashBag_2.gltf", "pos": Vector3(18.0, 0, -6.0), "rot_y": 200, "escala": 0.5, "colisao": ""},
	{"id": "pallet_a", "modelo": "res://assets/models/arena/Pallet_Broken.gltf", "pos": Vector3(9.0, 0, 16.0), "rot_y": 120, "escala": 1.0, "colisao": ""},
	{"id": "caixote_a", "modelo": "base:caixote", "pos": Vector3(-23.0, 0, -2.0), "rot_y": 25, "escala": 2.2, "colisao": ""},
	{"id": "caixote_b", "modelo": "base:caixote", "pos": Vector3(23.5, 0, 9.0), "rot_y": 190, "escala": 2.2, "colisao": ""},
	{"id": "barris", "modelo": "base:barris_mil", "pos": Vector3(-24.0, 0, 18.0), "rot_y": 60, "escala": 1.7,
		"colisao": "baixa", "forma": "cilindro", "tamanho": Vector3(1.4, 0, 0)},
]

## Sem mato: é asfalto de estacionamento.
const MATO: Array[Vector3] = []

## Noite fechada, com um tom mais frio e azulado que a base militar.
const AMBIENTE := {
	"ceu": Color(0.012, 0.014, 0.022),
	"ambiente_cor": Color(0.30, 0.36, 0.54),
	"ambiente_energia": 0.95,
	"nevoa_cor": Color(0.030, 0.038, 0.058),
	"nevoa_densidade": 0.011,
	"lua_energia": 0.70,
	"lampada_cor": Color(0.85, 0.92, 1.0),
	"lampada_energia": 4.0,
	"lampada_alcance": 16.0,
}

## Caixas de colisão do cenário (geradas por tools/mapa_colisao.gd; "alta" segura o tiro).
const COLISAO: Array[Dictionary] = [
	{"id": "c000", "pos": Vector2(-22.5, -28.0), "tamanho": Vector2(13.0, 2.0), "alta": true},
	{"id": "c001", "pos": Vector2(-14.5, -26.5), "tamanho": Vector2(1.0, 5.0), "alta": true},
	{"id": "c002", "pos": Vector2(-8.5, -28.5), "tamanho": Vector2(11.0, 1.0), "alta": false},
	{"id": "c003", "pos": Vector2(6.0, -28.5), "tamanho": Vector2(18.0, 1.0), "alta": true},
	{"id": "c004", "pos": Vector2(-15.5, -26.0), "tamanho": Vector2(1.0, 4.0), "alta": true},
	{"id": "c005", "pos": Vector2(-13.5, -26.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c006", "pos": Vector2(4.5, -27.5), "tamanho": Vector2(19.0, 1.0), "alta": true},
	{"id": "c007", "pos": Vector2(-27.5, -26.5), "tamanho": Vector2(3.0, 1.0), "alta": false},
	{"id": "c008", "pos": Vector2(-23.0, -26.5), "tamanho": Vector2(4.0, 1.0), "alta": false},
	{"id": "c009", "pos": Vector2(-19.0, -26.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c010", "pos": Vector2(-16.5, -25.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c011", "pos": Vector2(-1.5, -26.5), "tamanho": Vector2(7.0, 1.0), "alta": true},
	{"id": "c012", "pos": Vector2(4.0, -26.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c013", "pos": Vector2(8.5, -26.5), "tamanho": Vector2(3.0, 1.0), "alta": false},
	{"id": "c014", "pos": Vector2(12.5, -26.0), "tamanho": Vector2(5.0, 2.0), "alta": true},
	{"id": "c015", "pos": Vector2(-3.0, -25.5), "tamanho": Vector2(4.0, 1.0), "alta": true},
	{"id": "c016", "pos": Vector2(-3.5, -24.5), "tamanho": Vector2(3.0, 1.0), "alta": true},
	{"id": "c017", "pos": Vector2(12.0, -24.5), "tamanho": Vector2(4.0, 1.0), "alta": true},
	{"id": "c018", "pos": Vector2(0.0, -17.0), "tamanho": Vector2(2.0, 4.0), "alta": true},
	{"id": "c019", "pos": Vector2(-23.5, -16.5), "tamanho": Vector2(3.0, 3.0), "alta": true},
	{"id": "c020", "pos": Vector2(-19.5, -16.0), "tamanho": Vector2(3.0, 4.0), "alta": true},
	{"id": "c021", "pos": Vector2(-15.0, -16.5), "tamanho": Vector2(4.0, 3.0), "alta": true},
	{"id": "c022", "pos": Vector2(-3.5, -16.5), "tamanho": Vector2(3.0, 3.0), "alta": true},
	{"id": "c023", "pos": Vector2(1.5, -16.0), "tamanho": Vector2(1.0, 4.0), "alta": true},
	{"id": "c024", "pos": Vector2(6.5, -15.5), "tamanho": Vector2(3.0, 5.0), "alta": true},
	{"id": "c025", "pos": Vector2(17.5, -17.0), "tamanho": Vector2(5.0, 2.0), "alta": true},
	{"id": "c026", "pos": Vector2(24.5, -16.0), "tamanho": Vector2(1.0, 4.0), "alta": true},
	{"id": "c027", "pos": Vector2(-25.5, -15.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c028", "pos": Vector2(-21.5, -16.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c029", "pos": Vector2(-12.5, -15.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c030", "pos": Vector2(3.5, -11.0), "tamanho": Vector2(3.0, 12.0), "alta": true},
	{"id": "c031", "pos": Vector2(20.5, -16.0), "tamanho": Vector2(1.0, 2.0), "alta": false},
	{"id": "c032", "pos": Vector2(22.5, -16.0), "tamanho": Vector2(3.0, 2.0), "alta": true},
	{"id": "c033", "pos": Vector2(25.5, -15.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c034", "pos": Vector2(26.5, -16.0), "tamanho": Vector2(1.0, 2.0), "alta": false},
	{"id": "c035", "pos": Vector2(18.0, -15.5), "tamanho": Vector2(4.0, 1.0), "alta": true},
	{"id": "c036", "pos": Vector2(-24.0, -14.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c037", "pos": Vector2(-14.5, -14.5), "tamanho": Vector2(3.0, 1.0), "alta": true},
	{"id": "c038", "pos": Vector2(18.5, -14.5), "tamanho": Vector2(3.0, 1.0), "alta": true},
	{"id": "c039", "pos": Vector2(-19.0, -13.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c040", "pos": Vector2(1.0, -13.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c041", "pos": Vector2(-19.0, -12.0), "tamanho": Vector2(2.0, 2.0), "alta": true},
	{"id": "c042", "pos": Vector2(1.0, -12.0), "tamanho": Vector2(2.0, 2.0), "alta": true},
	{"id": "c043", "pos": Vector2(-19.0, -10.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c044", "pos": Vector2(1.0, -10.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c045", "pos": Vector2(-19.0, -8.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c046", "pos": Vector2(1.0, -8.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c047", "pos": Vector2(21.0, -8.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c048", "pos": Vector2(-19.0, -5.5), "tamanho": Vector2(2.0, 3.0), "alta": true},
	{"id": "c049", "pos": Vector2(1.5, -5.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c050", "pos": Vector2(7.0, -6.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c051", "pos": Vector2(21.0, -6.0), "tamanho": Vector2(2.0, 2.0), "alta": true},
	{"id": "c052", "pos": Vector2(0.5, -5.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c053", "pos": Vector2(6.5, -4.0), "tamanho": Vector2(3.0, 4.0), "alta": true},
	{"id": "c054", "pos": Vector2(4.0, -4.0), "tamanho": Vector2(2.0, 2.0), "alta": false},
	{"id": "c055", "pos": Vector2(-19.0, -3.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c056", "pos": Vector2(-19.0, -2.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c057", "pos": Vector2(21.0, -2.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c058", "pos": Vector2(-4.5, 3.5), "tamanho": Vector2(1.0, 11.0), "alta": true},
	{"id": "c059", "pos": Vector2(-1.5, 2.0), "tamanho": Vector2(1.0, 8.0), "alta": true},
	{"id": "c060", "pos": Vector2(3.5, 2.0), "tamanho": Vector2(1.0, 8.0), "alta": true},
	{"id": "c061", "pos": Vector2(6.5, 3.5), "tamanho": Vector2(1.0, 11.0), "alta": true},
	{"id": "c062", "pos": Vector2(-19.0, -0.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c063", "pos": Vector2(-3.0, 3.5), "tamanho": Vector2(2.0, 9.0), "alta": true},
	{"id": "c064", "pos": Vector2(1.0, 3.5), "tamanho": Vector2(4.0, 9.0), "alta": true},
	{"id": "c065", "pos": Vector2(5.0, 3.5), "tamanho": Vector2(2.0, 9.0), "alta": true},
	{"id": "c066", "pos": Vector2(21.0, -0.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c067", "pos": Vector2(-18.5, 1.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c068", "pos": Vector2(21.0, 3.5), "tamanho": Vector2(2.0, 7.0), "alta": true},
	{"id": "c069", "pos": Vector2(-19.0, 2.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c070", "pos": Vector2(-22.0, 5.0), "tamanho": Vector2(2.0, 4.0), "alta": true},
	{"id": "c071", "pos": Vector2(-15.0, 5.0), "tamanho": Vector2(2.0, 4.0), "alta": true},
	{"id": "c072", "pos": Vector2(16.0, 4.5), "tamanho": Vector2(4.0, 3.0), "alta": true},
	{"id": "c073", "pos": Vector2(22.5, 5.0), "tamanho": Vector2(1.0, 4.0), "alta": true},
	{"id": "c074", "pos": Vector2(26.5, 5.0), "tamanho": Vector2(3.0, 4.0), "alta": true},
	{"id": "c075", "pos": Vector2(-24.5, 5.0), "tamanho": Vector2(1.0, 2.0), "alta": false},
	{"id": "c076", "pos": Vector2(-23.5, 5.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c077", "pos": Vector2(-19.5, 5.0), "tamanho": Vector2(3.0, 2.0), "alta": true},
	{"id": "c078", "pos": Vector2(-17.5, 5.0), "tamanho": Vector2(1.0, 2.0), "alta": false},
	{"id": "c079", "pos": Vector2(-16.5, 5.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c080", "pos": Vector2(-13.5, 5.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c081", "pos": Vector2(18.5, 5.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c082", "pos": Vector2(19.5, 5.5), "tamanho": Vector2(1.0, 3.0), "alta": false},
	{"id": "c083", "pos": Vector2(23.5, 5.0), "tamanho": Vector2(1.0, 2.0), "alta": false},
	{"id": "c084", "pos": Vector2(24.5, 5.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c085", "pos": Vector2(-5.5, 6.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c086", "pos": Vector2(-1.5, 7.0), "tamanho": Vector2(1.0, 2.0), "alta": false},
	{"id": "c087", "pos": Vector2(3.5, 7.0), "tamanho": Vector2(1.0, 2.0), "alta": false},
	{"id": "c088", "pos": Vector2(16.5, 6.5), "tamanho": Vector2(3.0, 1.0), "alta": true},
	{"id": "c089", "pos": Vector2(1.5, 8.5), "tamanho": Vector2(3.0, 1.0), "alta": true},
	{"id": "c090", "pos": Vector2(0.0, 14.0), "tamanho": Vector2(2.0, 2.0), "alta": false},
	{"id": "c091", "pos": Vector2(-8.5, 15.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c092", "pos": Vector2(-28.5, 16.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c093", "pos": Vector2(15.0, 16.5), "tamanho": Vector2(2.0, 3.0), "alta": true},
	{"id": "c094", "pos": Vector2(-8.5, 16.5), "tamanho": Vector2(3.0, 1.0), "alta": false},
	{"id": "c095", "pos": Vector2(-0.5, 17.5), "tamanho": Vector2(3.0, 3.0), "alta": true},
	{"id": "c096", "pos": Vector2(12.0, 16.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c097", "pos": Vector2(13.5, 17.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c098", "pos": Vector2(16.5, 17.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c099", "pos": Vector2(-8.5, 18.5), "tamanho": Vector2(3.0, 3.0), "alta": true},
	{"id": "c100", "pos": Vector2(1.5, 18.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c101", "pos": Vector2(2.5, 19.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c102", "pos": Vector2(14.5, 18.5), "tamanho": Vector2(3.0, 1.0), "alta": false},
	{"id": "c103", "pos": Vector2(29.5, 19.0), "tamanho": Vector2(1.0, 2.0), "alta": true},
	{"id": "c104", "pos": Vector2(0.0, 19.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c105", "pos": Vector2(-19.0, 20.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c106", "pos": Vector2(-8.5, 20.5), "tamanho": Vector2(3.0, 1.0), "alta": false},
	{"id": "c107", "pos": Vector2(0.0, 20.5), "tamanho": Vector2(2.0, 1.0), "alta": false},
	{"id": "c108", "pos": Vector2(11.0, 20.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c109", "pos": Vector2(21.0, 20.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
	{"id": "c110", "pos": Vector2(-8.5, 23.5), "tamanho": Vector2(3.0, 5.0), "alta": true},
	{"id": "c111", "pos": Vector2(0.5, 23.5), "tamanho": Vector2(1.0, 5.0), "alta": true},
	{"id": "c112", "pos": Vector2(-10.5, 23.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c113", "pos": Vector2(-6.5, 23.5), "tamanho": Vector2(1.0, 3.0), "alta": true},
	{"id": "c114", "pos": Vector2(-1.0, 23.5), "tamanho": Vector2(2.0, 3.0), "alta": true},
	{"id": "c115", "pos": Vector2(1.5, 24.0), "tamanho": Vector2(1.0, 4.0), "alta": true},
	{"id": "c116", "pos": Vector2(-9.0, 26.5), "tamanho": Vector2(2.0, 1.0), "alta": true},
]

static func data() -> Dictionary:
	return {
		"info": INFO, "chao": CHAO, "vegetacao": VEGETACAO, "brechas": BRECHAS,
		"luzes": LUZES, "postes": POSTES, "pecas": PECAS, "mato": MATO,
		"ambiente": AMBIENTE, "cenario": CENARIO, "colisao_cenario": COLISAO, "nascimento": NASCIMENTO,
	}
