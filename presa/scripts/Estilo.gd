class_name Estilo
extends RefCounted
## Cores, fontes e controles compartilhados pela interface.

const OSSO := Color("e8dfc8")
const SUAVE := Color("b5ae98")
const FERRUGEM := Color("a65332")


static func caixa(cor: Color, borda: Color = Color(0, 0, 0, 0), margem: float = 16.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(1 if borda.a > 0.0 else 0)
	s.set_corner_radius_all(6)
	s.content_margin_left = margem
	s.content_margin_right = margem
	s.content_margin_top = margem * 0.65
	s.content_margin_bottom = margem * 0.65
	return s


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/DMSans-Regular.ttf")
	t.default_font_size = 26
	t.set_color("font_color", "Label", OSSO)
	t.set_stylebox("normal", "Button", caixa(Color(0.12, 0.13, 0.10, 0.94), Color("6b624b"), 18))
	t.set_stylebox("hover", "Button", caixa(Color(0.22, 0.22, 0.16, 0.97), Color("b5a77e"), 18))
	t.set_stylebox("pressed", "Button", caixa(Color("8c492d"), Color("d0a078"), 18))
	t.set_stylebox("disabled", "Button", caixa(Color(0.10, 0.11, 0.09, 0.85), Color("393a30"), 18))
	t.set_stylebox("focus", "Button", caixa(Color(0, 0, 0, 0), Color("d8c79e"), 18))
	t.set_color("font_color", "Button", OSSO)
	t.set_color("font_hover_color", "Button", Color("fff4dc"))
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("777568"))
	t.set_font_size("font_size", "Button", 25)
	t.set_stylebox("panel", "PanelContainer", caixa(Color(0.065, 0.073, 0.055, 0.92), Color(0.43, 0.40, 0.30, 0.65), 22))
	return t


static func texto(pai: Node, conteudo: String, tamanho: int = 26, cor: Color = OSSO, titulo: bool = false) -> Label:
	var l := Label.new()
	l.text = conteudo
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if titulo:
		l.add_theme_font_override("font", load("res://assets/fonts/BebasNeue-Regular.ttf"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


static func paragrafo(pai: Node, conteudo: String, tamanho: int = 27, cor: Color = OSSO) -> Label:
	var l := texto(pai, conteudo, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func botao(pai: Node, conteudo: String, acao: Callable, principal: bool = false) -> Button:
	var b := Button.new()
	b.text = conteudo
	b.custom_minimum_size.y = 76
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if principal:
		b.add_theme_stylebox_override("normal", caixa(FERRUGEM, Color("c77b50"), 18))
		b.add_theme_stylebox_override("hover", caixa(Color("ba6240"), Color("dfaa7c"), 18))
	b.pressed.connect(acao)
	pai.add_child(b)
	return b


static func raiz(pai: Node) -> Control:
	var c := Control.new()
	c.name = "Raiz"
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.theme = tema()
	pai.add_child(c)
	return c


static func barra(pai: Node, cor: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", caixa(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0))
	b.add_theme_stylebox_override("fill", caixa(cor, Color(0, 0, 0, 0), 0))
	pai.add_child(b)
	return b
