extends RefCounted
## A tinta grossa da loja: as peças prontas (tools/build_shop_paint.py) e a letra engrossada.
## Cada imagem é carregada uma vez só.

const DIR := "res://assets/ui/paint/"
const PIECES: Array[String] = ["amarelo", "titulo", "cinza", "barra", "trilho", "vermelho", "quadro", "quadro_amarelo",
	"contorno_creme", "contorno_verde", "contorno_p_creme", "contorno_p_verde", "tela", "tela_cinza", "tela_pequena", "respingo"]
const BUTTONS := {"buy": "amarelo", "poor": "cinza", "outline": "contorno_creme", "equipped": "contorno_verde"}
const SHORT_TEXT := 7 # até aqui o botão usa o contorno estreito
const HOVER := Color(1.16, 1.16, 1.16)
const FRAME_MARGIN := 20.0 # a borda gasta dos quadros não estica
const EMBOLDEN := 0.75

static var _textures := {}
static var _bold: FontVariation

static func path(piece: String) -> String:
	return DIR + piece + ".png"

static func tex(piece: String) -> Texture2D:
	if not _textures.has(piece):
		_textures[piece] = load(path(piece))
	return _textures[piece]

## A letra comum do jogo, mais grossa.
static func bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = EMBOLDEN
	return _bold

## Uma peça esticada atrás de um controle; `grow` é quanto a tinta passa da borda dele.
static func style(piece: String, grow := 0.0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex(piece)
	box.set_expand_margin_all(grow)
	return box

## O quadro escuro de borda gasta (amarela no escolhido).
static func frame(picked: bool, grow: float, pad: float) -> StyleBoxTexture:
	var box := style("quadro_amarelo" if picked else "quadro", grow)
	box.set_texture_margin_all(FRAME_MARGIN)
	box.set_content_margin_all(pad)
	return box

static func button_piece(kind: String, text: String) -> String:
	var piece: String = BUTTONS[kind]
	if piece.begins_with("contorno") and text.length() <= SHORT_TEXT:
		piece = piece.replace("contorno_", "contorno_p_")
	return piece
