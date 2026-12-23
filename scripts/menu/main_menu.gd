class_name MainMenu
extends Control
## Menu do começo (JOGAR e VÍDEO), no estilo do HUD, por cima da arena parada. Desenhado por código.
## O main.gd decide quando ele aparece e o que fica parado atrás.

signal play_pressed

## Fica verdadeiro no JOGAR; sobrevive ao reload_current_scene (a morte não volta ao menu, a vitória volta).
static var done := false

const X := 130.0 # margem da esquerda (medidas para 1600x900)
const DARK_W := 0.62 # parte da tela que escurece, da esquerda
const HINT := "MOUSE OU SETAS  ·  ENTER ESCOLHE"
const PAGE_LOCK := 0.5 # s sem cliques depois de trocar de tela: o tempo do clique duplo no Windows

## altura = parte da altura da tela
const PAGES := {
	"principal": [
		{"id": "jogar", "text": "JOGAR", "y": 0.52, "size": 50.0},
		{"id": "video", "text": "VÍDEO", "y": 0.62, "size": 50.0},
	],
	"video": [
		{"id": "alta", "text": "ALTA", "y": 0.51, "size": 44.0, "desc": "O VISUAL COMPLETO DO JOGO"},
		{"id": "desempenho", "text": "DESEMPENHO", "y": 0.63, "size": 44.0, "desc": "MAIS LEVE. USE SE TRAVAR OU SE A IMAGEM FALHAR"},
		{"id": "voltar", "text": "VOLTAR", "y": 0.8, "size": 30.0},
	],
}

## O escuro da esquerda, com um ruído leve para não aparecerem degraus no céu.
const DARK_SHADER := """shader_type canvas_item;
void fragment() {
	float k = clamp(1.0 - UV.x, 0.0, 1.0);
	float noise = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	COLOR = vec4(0.02, 0.03, 0.02, clamp(0.86 * pow(k, 1.25) + noise * step(0.001, k) * 3.0 / 255.0, 0.0, 1.0));
}"""

var main: Node
var page := "principal"
var hot := 0 # item com a setinha

var _dark: ColorRect
var _click_lock := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = DARK_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_dark = ColorRect.new()
	_dark.material = mat
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.show_behind_parent = true
	_dark.anchor_right = DARK_W
	_dark.anchor_bottom = 1.0
	add_child(_dark)

func _process(delta: float) -> void:
	_click_lock = maxf(0.0, _click_lock - delta)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over := _item_at(make_input_local(event).position)
		if over >= 0:
			_select(over)
	elif event is InputEventMouseButton:
		var over := _item_at(make_input_local(event).position)
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and over >= 0 and _click_lock <= 0.0:
			_select(over)
			_choose()
	elif event.is_action_pressed("move_up"): # is_action_pressed não conta a repetição da tecla segurada
		_select(posmod(hot - 1, PAGES[page].size()))
	elif event.is_action_pressed("move_down"):
		_select(posmod(hot + 1, PAGES[page].size()))
	elif event.is_action_pressed("restart"):
		_choose()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if page == "video":
			_back()

func _select(i: int) -> void:
	hot = i
	queue_redraw()

func _open_page(p: String, i: int) -> void:
	page = p
	_click_lock = PAGE_LOCK
	_select(i)

func _back() -> void:
	_open_page("principal", 1)

func _choose() -> void:
	match PAGES[page][hot]["id"]:
		"jogar":
			play_pressed.emit()
		"video": # começa na qualidade em uso
			_open_page("video", 1 if active_id() == "desempenho" else 0)
		"alta":
			main.choose_quality(GraphicsSettings.Quality.ALTA)
			queue_redraw() # o EM USO muda na hora
		"desempenho":
			main.choose_quality(GraphicsSettings.Quality.BAIXA)
			queue_redraw()
		"voltar":
			_back()

## A qualidade ligada ("alta" ou "desempenho"); a MÉDIA não aparece no menu e conta como ALTA.
func active_id() -> String:
	return "desempenho" if GraphicsSettings.current == GraphicsSettings.Quality.BAIXA else "alta"

# ---------------- lugar de cada item ----------------

## A área do item (nome e descrição), para o mouse.
func item_rect(i: int) -> Rect2:
	var vs := get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var it: Dictionary = PAGES[page][i]
	var size := roundi(it["size"] * s)
	var w := _w(HudStyle.stencil(), it["text"], size)
	var bottom := size * 0.2
	if it.has("desc"):
		w = maxf(w, _w(HudStyle.label(), it["desc"], roundi(14.0 * s)))
		bottom = 36.0 * s
	var at := Vector2(X * s, vs.y * it["y"])
	return Rect2(at.x - 40.0 * s, at.y - size * 0.95, w + 50.0 * s, size * 0.95 + bottom)

func _item_at(pos: Vector2) -> int:
	for i in PAGES[page].size():
		if item_rect(i).has_point(pos):
			return i
	return -1

# ---------------- desenho ----------------

static func _w(font: Font, t: String, size: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func _draw() -> void:
	var vs := get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var lb := HudStyle.label()
	var x := X * s
	var dim := Color(HudStyle.CREAM, 0.7)
	var main_page := page == "principal"
	_draw_tape(Vector2(x - 30.0 * s, vs.y * 0.2), "TIRO ZOMBIE" if main_page else "VÍDEO", roundi((74.0 if main_page else 54.0) * s), s)
	if not main_page:
		HudStyle.text(self, lb, Vector2(x, vs.y * 0.42), "QUALIDADE", roundi(18.0 * s), dim)
	for i in PAGES[page].size():
		var it: Dictionary = PAGES[page][i]
		var at := Vector2(x, vs.y * it["y"])
		var size := roundi(it["size"] * s)
		var on: bool = i == hot
		if on: # a setinha
			draw_colored_polygon(PackedVector2Array([at + Vector2(-34.0 * s, -size * 0.68), at + Vector2(-14.0 * s, -size * 0.36), at + Vector2(-34.0 * s, -size * 0.04)]), HudStyle.YELLOW)
		HudStyle.text(self, HudStyle.stencil(), at, it["text"], size, HudStyle.YELLOW if on else HudStyle.CREAM)
		if it.has("desc"):
			HudStyle.text(self, lb, at + Vector2(0, 28.0 * s), it["desc"], roundi(14.0 * s), dim)
		if it["id"] == active_id():
			var after := at + Vector2(_w(HudStyle.stencil(), it["text"], size) + 16.0 * s, 0)
			HudStyle.text(self, lb, after, "EM USO", roundi(14.0 * s), HudStyle.YELLOW)
	HudStyle.text(self, lb, Vector2(x, vs.y * 0.93), HINT if main_page else HINT + "  ·  ESC VOLTA", roundi(13.0 * s), Color(HudStyle.CREAM, 0.5))

## A fita amarela torta e rasgada do título (a mesma do topo do HUD, maior). `at` é o canto de cima à esquerda.
func _draw_tape(at: Vector2, t: String, size: int, s: float) -> void:
	var st := HudStyle.stencil()
	var half := Vector2(_w(st, t, size) + 90.0 * s, size * 1.55) * 0.5
	draw_set_transform(at + half, deg_to_rad(HudTape.TILT_DEG), Vector2.ONE)
	var teeth := HudTape.TEETH
	var d := 6.0 * s
	var pts := PackedVector2Array()
	for i in range(teeth + 1): # ponta direita, de cima para baixo: dentes de serra
		pts.append(Vector2(half.x + (d if i % 2 == 1 else -d), -half.y + half.y * 2.0 * i / teeth))
	for i in range(teeth, -1, -1): # ponta esquerda, de baixo para cima
		pts.append(Vector2(-half.x + (-d if i % 2 == 1 else d), -half.y + half.y * 2.0 * i / teeth))
	draw_colored_polygon(pts, HudStyle.YELLOW)
	for yy in [-half.y + 8.0 * s, half.y - 8.0 * s]:
		var x := -half.x + 18.0 * s
		while x + 14.0 * s < half.x - 18.0 * s:
			draw_line(Vector2(x, yy), Vector2(x + 14.0 * s, yy), HudStyle.INK, 3.0 * s)
			x += 25.0 * s
	draw_string(st, Vector2(-_w(st, t, size) * 0.5, size * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, HudStyle.INK)
	draw_set_transform(Vector2.ZERO)
