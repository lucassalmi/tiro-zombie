class_name ArenaProps
extends RefCounted
## Carrega os modelos dos mapas.
##
## Uma referência de modelo é:
##   "res://..."           -> uma cena/modelo inteiro
##   "<biblioteca>:<peça>" -> uma peça solta de um arquivo com várias (ex.: "base:hangar_grande")
##
## As bibliotecas são arquivos .glb com um nó raiz por peça, gerados a partir dos pacotes
## originais (ver assets/CREDITS.txt). Cada peça é empacotada uma vez e reaproveitada:
## as malhas e os materiais são compartilhados por todas as cópias.

## "escala" deixa a peça em metros de verdade (o pacote original da base vem em centímetros).
const LIBRARIES := {
	"base": {"arquivo": "res://assets/models/base/base_militar.glb", "escala": 0.01},
}

static var _packed: Dictionary[String, PackedScene] = {}
static var _loaded: Dictionary[String, bool] = {}

## Instancia um modelo a partir da referência. Devolve null se a referência não existir.
static func make(ref: String) -> Node3D:
	if ref.begins_with("res://"):
		var scene := load(ref) as PackedScene
		return scene.instantiate() as Node3D if scene != null else null
	var parts := ref.split(":", true, 1)
	if parts.size() != 2:
		push_warning("Referência de modelo inválida: " + ref)
		return null
	_load_library(parts[0])
	if not _packed.has(ref):
		push_warning("Peça não encontrada na biblioteca: " + ref)
		return null
	return _packed[ref].instantiate() as Node3D

## Verdadeiro se a referência aponta para um modelo que existe (usado pelos testes).
static func exists(ref: String) -> bool:
	if ref.begins_with("res://"):
		return ResourceLoader.exists(ref)
	var parts := ref.split(":", true, 1)
	if parts.size() != 2 or not LIBRARIES.has(parts[0]):
		return false
	# a biblioteca é aberta logo abaixo
	_load_library(parts[0])
	return _packed.has(ref)

## Nomes das peças de uma biblioteca (usado pelos testes e por ferramentas).
static func pieces(library: String) -> Array[String]:
	_load_library(library)
	var out: Array[String] = []
	var prefix := library + ":"
	for k in _packed:
		if k.begins_with(prefix):
			out.append(k.substr(prefix.length()))
	out.sort()
	return out

## Abre a biblioteca uma única vez e empacota cada peça como uma cena reaproveitável.
static func _load_library(library: String) -> void:
	if _loaded.has(library):
		return
	if not LIBRARIES.has(library):
		_loaded[library] = true # não existe mesmo: não adianta tentar de novo
		push_warning("Biblioteca de modelos desconhecida: " + library)
		return
	var info: Dictionary = LIBRARIES[library]
	var scene := load(info["arquivo"]) as PackedScene
	if scene == null:
		# pode ser a importação ainda rodando: deixa sem marca para tentar de novo
		push_warning("Não consegui abrir a biblioteca: " + str(info["arquivo"]))
		return
	_loaded[library] = true
	var root := scene.instantiate() as Node3D
	for child in root.get_children():
		var piece := child as Node3D
		if piece == null:
			continue
		var piece_name := String(piece.name)
		root.remove_child(piece)
		_disown(piece)
		piece.name = "modelo"
		# embrulho com a escala da biblioteca: assim o mapa pode usar a própria escala no embrulho
		var holder := Node3D.new()
		holder.name = piece_name
		holder.add_child(piece)
		piece.transform = Transform3D.IDENTITY
		piece.scale = Vector3.ONE * float(info["escala"])
		_own(holder, holder)
		var ps := PackedScene.new()
		if ps.pack(holder) == OK:
			_packed[library + ":" + piece_name] = ps
		holder.free()
	root.free()

## Tira o dono antigo (a cena da biblioteca) antes de mudar a peça de pai.
static func _disown(node: Node) -> void:
	node.owner = null
	for c in node.get_children():
		_disown(c)

## PackedScene.pack() só guarda os filhos que têm dono.
static func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own(c, owner_node)
