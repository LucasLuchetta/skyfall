class_name UiStyle
extends RefCounted
## Estilo da interface: painéis de nogueira escura com fio de latão, gerados por tools/hud_limpo.py (assets/ui/h_*.png).

const BORDER := Color(0.78, 0.58, 0.29)
const GOLD := Color(1.0, 0.83, 0.42)
const TEXT := Color(0.96, 0.95, 0.9)
const DIM := Color(0.66, 0.71, 0.82)
const HULL := Color(0.36, 0.8, 0.46)
const SAIL := Color(0.93, 0.86, 0.7)
const ENERGY := Color(0.33, 0.7, 1.0)
const TEAM := [Color(0.2, 0.78, 0.86), Color(0.96, 0.33, 0.27), Color(1.0, 0.74, 0.34)]

static var _title: Font
static var _bold: Font
static var _boxes: Dictionary = {}
static var _tex: Dictionary = {}

static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/LilitaOne-Regular.ttf")
	return _title

static func bold() -> Font:
	if _bold == null:
		_bold = _lining("res://assets/fonts/AlegreyaSans-Bold.ttf")
	return _bold

## Algarismos alinhados e de mesma largura: números de vida e tempo não "dançam".
static func _lining(path: String) -> Font:
	var v := FontVariation.new()
	v.base_font = load(path)
	var ts := TextServerManager.get_primary_interface()
	v.opentype_features = {ts.name_to_tag("lnum"): 1, ts.name_to_tag("tnum"): 1}
	return v

const CREAM := Color(1.0, 0.94, 0.8)

## Encolhe o painel de comando a partir do meio da borda de baixo.
## Texto de jogo: fonte gorda com contorno escuro, centrado em 'at'.
static func big(ci: CanvasItem, at: Vector2, s: String, px: int, col: Color = CREAM, outline: int = -1, align: int = 0) -> void:
	s = SfTexto.t(s)
	var f := title_font()
	var wd := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at + Vector2(-wd / 2.0 if align == 0 else (0.0 if align < 0 else -wd), px * 0.36)
	var o := outline if outline >= 0 else maxi(4, px / 4)
	if o > 0:
		ci.draw_string_outline(f, p + Vector2(0, px * 0.05), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, o, Color(0.1, 0.05, 0.03, col.a))
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

# ---------------- HUD (tools/hud_limpo.py): nogueira, fio de latão ----------------
const PALE := Color(0.94, 0.9, 0.8)
static var _tag: Font
static var _slice: Dictionary = {}

static func tag_font() -> Font:
	if _tag == null:
		_tag = _lining("res://assets/fonts/AlegreyaSans-Bold.ttf")
	return _tag

## Ponto do painel central, em px a partir do canto de cima à esquerda dele (620 x 134, encostado embaixo).
static func hud(ci: CanvasItem, x: float, y: float) -> Vector2:
	var vs := ci.get_viewport_rect().size
	return Vector2(roundf(vs.x / 2.0) - 310.0 + x, vs.y - 134.0 + y)

static func piece(ci: CanvasItem, id: String, at: Vector2, s: float = 1.0, tint: Color = Color.WHITE) -> void:
	var t := icon("h_" + id)
	if t:
		var sz := t.get_size() * 0.5 * s
		ci.draw_texture_rect(t, Rect2(at - sz / 2.0, sz), false, tint)

static func tag(ci: CanvasItem, at: Vector2, s: String, px: int, col: Color = PALE, outline: int = 5, align: int = 0) -> void:
	var f := tag_font()
	var wd := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := (at + Vector2(-wd / 2.0 if align == 0 else (0.0 if align < 0 else -wd), px * 0.32)).round()
	if outline > 0:
		ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0.07, 0.03, 0.015, 0.92 * col.a))
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

static func key_tag(ci: CanvasItem, at: Vector2, s: String, on: bool = true, k: float = 1.0) -> void:
	piece(ci, "tecla", at, k, Color.WHITE if on else Color(0.6, 0.62, 0.68))
	tag(ci, at, s, int(15 * k), PALE if on else Color(0.7, 0.58, 0.44), 0)

## Aviso curto numa placa que abre conforme o texto.
static func notice(ci: CanvasItem, at: Vector2, s: String, col: Color = PALE, alpha: float = 1.0) -> void:
	s = SfTexto.t(s)
	var w := tag_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 56.0
	var sb := nine("aviso", 26, 10)
	sb.modulate_color = Color(1, 1, 1, alpha)
	ci.draw_style_box(sb, Rect2(at - Vector2(w / 2.0, 17), Vector2(w, 34)))
	tag(ci, at, s, 18, Color(col, alpha), 0)

## Peça esticável: cantos fixos, meio livre. A textura é reduzida para 1 px por px de tela.
static func nine(id: String, corner: int, margin: int) -> StyleBoxTexture:
	if not _slice.has(id):
		var img := icon("h_" + id).get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		var sb := StyleBoxTexture.new()
		sb.texture = ImageTexture.create_from_image(img)
		sb.texture_margin_left = corner
		sb.texture_margin_right = corner
		sb.texture_margin_top = mini(corner, img.get_height() / 2 - 1)
		sb.texture_margin_bottom = mini(corner, img.get_height() / 2 - 1)
		sb.set_expand_margin_all(margin)
		if id == "ficha":      # miolo de tábuas: repete em vez de esticar
			sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
			sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		_slice[id] = sb
	return _slice[id]

## Painel grande de tela cheia (loja, ajuda, fim de partida).
static func board(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_style_box(nine("ficha", 28, 10), r)

## Quadro de ícone de lado k; 'rim' tinge o fio.
static func slot(ci: CanvasItem, id: String, at: Vector2, k: float, rim: Color = Color.WHITE, tint: Color = Color.WHITE) -> void:
	piece(ci, "item" if id != "" else "vazio", at, k / 42.0)
	if id != "":
		image(ci, id, Rect2(at - Vector2(k, k) * 0.49, Vector2(k, k) * 0.98), tint)
	piece(ci, "aro_item", at, k / 42.0, rim)

## Líquido dentro do tubo de vidro: menisco claro, brilho no alto e marcas a cada 'step'.
static func liquid(ci: CanvasItem, r: Rect2, frac: float, ghost: float, col: Color, steps: int = 0) -> void:
	frac = clampf(frac, 0.0, 1.0)
	if ghost > frac:
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x * minf(ghost, 1.0), r.size.y)), Color(1.0, 0.93, 0.8))
	var wd := r.size.x * frac
	if wd > 0.5:
		ci.draw_rect(Rect2(r.position, Vector2(wd, r.size.y)), col.darkened(0.3))
		ci.draw_rect(Rect2(r.position, Vector2(wd, r.size.y * 0.62)), col)
		ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.12), Vector2(wd, r.size.y * 0.2)), Color(1, 1, 1, 0.32))
		ci.draw_rect(Rect2(r.position + Vector2(wd - 2.0, 0), Vector2(2.0, r.size.y)), col.lightened(0.6))
	for k in range(1, steps):
		var x := r.position.x + r.size.x * k / steps
		ci.draw_rect(Rect2(x - 0.75, r.position.y, 1.5, r.size.y * (1.0 if k % 5 == 0 else 0.45)), Color(0.05, 0.03, 0.03, 0.65))

static func icon(id: String) -> Texture2D:
	if not _tex.has(id):
		var p := "res://assets/ui/%s.png" % id
		_tex[id] = load(p) if ResourceLoader.exists(p) else null
	return _tex[id]

static func box(bg: Color, border: Color, radius: int = 10, width: int = 2, margin: int = 0, shadow: int = 0) -> StyleBoxFlat:
	var key := [bg, border, radius, width, margin, shadow]
	if _boxes.has(key):
		return _boxes[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	if shadow > 0:
		sb.shadow_color = Color(0.0, 0.02, 0.06, 0.4)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 2)
	if _boxes.size() > 400:      # cores animadas criam chaves novas
		_boxes.clear()
	_boxes[key] = sb
	return sb

# --- moldura, disco e anel como textura: StyleBoxFlat, draw_circle e polígonos criam buffers novos na placa
# a cada redesenho (o HUD inteiro chegou a custar 140 ms por quadro). Textura é gerada uma vez só.
static var _nine: Dictionary = {}
static var _round: Dictionary = {}

static func frame(ci: CanvasItem, r: Rect2, bg: Color, border: Color, radius: int = 10, width: int = 2, _margin: int = 0, shadow: int = 0) -> void:
	if r.size.x < 0.5 or r.size.y < 0.5:
		return
	var key := [bg, border, radius, width, shadow]
	var sb: StyleBoxTexture = _nine.get(key)
	if sb == null:
		if _nine.size() > 300:
			_nine.clear()
		var pad := shadow + 3
		var n := 2 * (radius + pad) + 6
		var half := n / 2.0 - pad
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var q := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0)
				var d := _sd(q, half, radius)
				var cover := clampf(0.5 - d, 0.0, 1.0)
				var c := bg if width == 0 else border.lerp(bg, clampf(0.5 - d - width, 0.0, 1.0))
				c.a *= cover
				if shadow > 0 and cover < 1.0:
					var sh := 0.4 * pow(clampf(1.0 - _sd(q - Vector2(0, 2), half, radius) / shadow, 0.0, 1.0), 1.6) * (1.0 - cover)
					var a := c.a + sh
					if a > 0.0:
						c = Color(c.r * c.a / a, c.g * c.a / a, (c.b * c.a + 0.06 * sh) / a, a)
				elif cover <= 0.0:
					c = Color(bg if width == 0 else border, 0.0)
				img.set_pixel(x, y, c)
		sb = StyleBoxTexture.new()
		sb.texture = ImageTexture.create_from_image(img)
		sb.set_texture_margin_all(radius + pad)
		sb.set_expand_margin_all(pad)
		_nine[key] = sb
	ci.draw_style_box(sb, r)

static func _sd(q: Vector2, half: float, radius: float) -> float:
	var v := q.abs() - Vector2(half - radius, half - radius)
	return v.max(Vector2.ZERO).length() + minf(maxf(v.x, v.y), 0.0) - radius

## Disco (width 0) ou anel de raio r, com borda suave.
static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color, width: float = 0.0) -> void:
	var rr := ceili(r)
	var key := [rr, width]
	if not _round.has(key):
		var n := 2 * rr + 4
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length()
				var a := clampf(rr - d + 0.5, 0.0, 1.0)
				if width > 0.0:
					a *= clampf(d - (rr - width) + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_round[key] = ImageTexture.create_from_image(img)
	var h := (rr + 2.0) * r / rr
	ci.draw_texture_rect(_round[key], Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), false, col)

static func tri(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	ci.draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), PackedVector2Array())

## Texto com contorno escuro (legível também sobre o céu claro).
static func text(ci: CanvasItem, at: Vector2, s: String, px: int, col: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font: Font = null, outline: int = 4) -> void:
	var f := font if font else bold()
	if outline > 0:
		ci.draw_string_outline(f, at, s, align, width, px, outline, Color(0.02, 0.04, 0.09, 0.85 * col.a))
	ci.draw_string(f, at, s, align, width, px, col)

static func image(ci: CanvasItem, id: String, r: Rect2, tint: Color = Color.WHITE) -> void:
	var t := icon(id)
	if t:
		ci.draw_texture_rect(t, r, false, tint)

## Tecla: plaquinha clara com a letra.
static func key(ci: CanvasItem, c: Vector2, s: String, on: bool = true, px: int = 16) -> void:
	var w := maxf(px * 1.45, bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 10.0)
	var r := Rect2(c - Vector2(w, px * 1.45) / 2.0, Vector2(w, px * 1.45))
	frame(ci, r, Color(0.95, 0.9, 0.78) if on else Color(0.45, 0.48, 0.55), Color(0.3, 0.2, 0.1), 5, 1)
	text(ci, Vector2(r.position.x, c.y + px * 0.34), s, px, Color(0.16, 0.12, 0.1), HORIZONTAL_ALIGNMENT_CENTER, w, null, 0)

