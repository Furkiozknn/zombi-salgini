extends CanvasLayer
## Kısa ara sahneler: oyunun kendi çizimi üstünde sinema bantları ve alt yazı. Dokunuş, tuş, fare ya da oyun kolu düğmesi sahneyi hemen geçer.
## oyna([{"sure", "yazi", "gir": Callable(), "kare": Callable(k, t, dt)}], bitti): k karenin 0..1 ilerleyişi. Sahne açıkken oyun ilerletilmez.
## ilk("giris"): bu cihazda ilk kez mi? (sorunca görüldü sayılır; user://sahne.cfg)

const DOSYA := "user://sahne.cfg"

var acik := false
var _l: Array = []
var _i := 0
var _t := 0.0
var _top := 0.0
var _sure := 3.0
var _koru := 0.35                # ilk saniyelerde geçilmez: oyun tuşuna basan sahneyi görmeden kapatmasın
var _bitti := Callable()
var _sus := 0                    # kapatan dokunuşun fare kopyası alttaki menüye geçmesin
var _bant := 0.0
var _oran := Window.CONTENT_SCALE_ASPECT_EXPAND      # oyunun kendi ekran oranı; sahne dik ekranı da doldurur
var _pano: Control
var _yazi: Label
var _gec: Label


func _init() -> void:
	layer = 85                   # dil/ses köşesinin üstünde, "telefonu çevir" uyarısının altında


func _ready() -> void:
	_pano = Control.new()
	_pano.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pano.draw.connect(_ciz)
	add_child(_pano)
	_yazi = _etiket(36)
	_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_gec = _etiket(22)
	_gec.text = "Geç"
	visible = false


func _etiket(boy: int) -> Label:
	var e := Label.new()
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = 0.7
	e.add_theme_font_override("font", f)
	e.add_theme_font_size_override("font_size", boy)
	e.add_theme_color_override("font_color", Color.WHITE)
	e.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	e.add_theme_constant_override("outline_size", 10)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pano.add_child(e)
	return e


func ilk(ad: String) -> bool:
	var c := ConfigFile.new()
	c.load(DOSYA)
	if c.get_value("goruldu", ad, false):
		return false
	c.set_value("goruldu", ad, true)
	c.save(DOSYA)
	return true


func oyna(kareler: Array, bitti: Callable, koru := 0.35) -> void:
	_l = kareler
	_bitti = bitti
	_koru = koru
	_top = 0.0
	_bant = 0.0
	if not acik:
		_oran = get_window().content_scale_aspect
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	acik = true
	visible = true
	_pano.modulate.a = 1.0
	_gir(0)


func gec() -> void:
	if acik and _top >= _koru:
		_kapat()


func _gir(i: int) -> void:
	_i = i
	_t = 0.0
	var m: String = _l[i].get("yazi", "")
	_yazi.text = m
	_sure = maxf(_l[i].get("sure", 3.0), 1.2 + tr(m).length() * 0.055 if m != "" else 0.0)   # yazı okunacak kadar kalır
	if _l[i].has("gir"):
		_l[i]["gir"].call()


func _kapat() -> void:
	acik = false
	get_window().content_scale_aspect = _oran
	_sus = Time.get_ticks_msec() + 260
	var f := _bitti
	_bitti = Callable()
	if f.is_valid():
		f.call()


func _process(dt: float) -> void:
	if not visible:
		return
	if not acik:                 # yumuşak kapanış
		_pano.modulate.a = move_toward(_pano.modulate.a, 0.0, dt * 5.0)
		visible = _pano.modulate.a > 0.0
		return
	dt = minf(dt, 0.1)
	_t += dt
	_top += dt
	_bant = move_toward(_bant, 1.0, dt * 2.4)
	if _t >= _sure:
		if _i + 1 >= _l.size():
			_kapat()
			return
		_gir(_i + 1)
	_l[_i]["kare"].call(clampf(_t / _sure, 0.0, 1.0), _t, dt)
	var b := _boy()
	var h := _bant_boy(b)
	var buyut := clampf(sqrt(b.y / 720.0), 1.0, 2.0)      # dik telefonda tasarım birimi küçülür, yazı büyür
	_yazi.add_theme_font_size_override("font_size", int(36.0 * buyut))
	_gec.add_theme_font_size_override("font_size", int(22.0 * buyut))
	_yazi.size = Vector2(minf(1080.0, b.x - 60.0), 0.0)
	_yazi.size.y = 160.0 * buyut
	_gec.reset_size()
	_yazi.position = Vector2((b.x - _yazi.size.x) * 0.5, b.y - h - 24.0 - _yazi.size.y + 12.0 * (1.0 - smoothstep(0.15, 0.7, _t)))
	_yazi.modulate.a = smoothstep(0.15, 0.7, _t)
	_gec.position = Vector2(b.x - _gec.size.x - 48.0, h * 0.5 - _gec.size.y * 0.5)
	_gec.modulate.a = 0.85
	_pano.queue_redraw()


func _boy() -> Vector2:
	return get_viewport().get_visible_rect().size


func _bant_boy(b: Vector2) -> float:
	return maxf(44.0, b.y * 0.09) * ease(_bant, 0.4)


func _ciz() -> void:
	if not acik:
		return
	var b := _boy()
	var h := _bant_boy(b)
	var g := b.y * 0.42
	_pano.draw_polygon(PackedVector2Array([Vector2(0, b.y - g), Vector2(b.x, b.y - g), b, Vector2(0, b.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.72)]))
	var kara := 1.0 - _t / 0.3 if _t < 0.3 else (1.0 - (_sure - _t) / 0.22 if _sure - _t < 0.22 else 0.0)   # kareler arası kısa kararma
	if kara > 0.0:
		_pano.draw_rect(Rect2(Vector2.ZERO, b), Color(0, 0, 0, clampf(kara, 0.0, 1.0)))
	_pano.draw_rect(Rect2(0, 0, b.x, h), Color.BLACK)
	_pano.draw_rect(Rect2(0, b.y - h, b.x, h), Color.BLACK)
	if _l.size() > 1:
		for k in _l.size():
			_pano.draw_circle(Vector2(30.0 + k * 20.0, h * 0.5), 5.0, Color(1, 1, 1, 0.95 if k <= _i else 0.28))
	var o := Vector2(b.x - 32.0, h * 0.5)
	_pano.draw_colored_polygon(PackedVector2Array([o + Vector2(-5, -7), o + Vector2(7, 0), o + Vector2(-5, 7)]), Color(1, 1, 1, 0.85))


func _input(e: InputEvent) -> void:
	var tus := e is InputEventKey
	var bas: bool = e.is_pressed() and not e.is_echo() and (tus or e is InputEventScreenTouch or e is InputEventJoypadButton
		or (e is InputEventMouseButton and (e as InputEventMouseButton).button_index <= MOUSE_BUTTON_MIDDLE))
	if not acik:
		if bas and not tus and Time.get_ticks_msec() < _sus:
			get_viewport().set_input_as_handled()
		return
	if bas or (tus and e.is_pressed()):      # bırakışlar oyuna geçer, tuş takılı kalmaz
		get_viewport().set_input_as_handled()
	if bas:
		gec()
