extends CanvasLayer
## Oyun içi market: seviye kilidi ve alım sınırı olan ürünler. Bütün Godot oyunlarında aynı dosya; ürünler, para,
## seviye puanı ve renkler oyundan gelir. Gerçek para yoktur. Kurallar ekran açılmadan da çalışır (testler böyle kullanır).
##
## ürün: {id, ad, acik, fiyat, sev, sinir, [ozel], [tek], [grup], [kd], [kosul]}
##   fiyat, sev: sayı ya da kademe başına dizi. sinir: kademe sayısı; "tek" üründe elde en çok kaç tane durabileceği.
##   tek: oyunda harcanır (kullan). grup: takılır, aynı gruptan bir tanesi seçili olur (secili). ozel: ikinci sekme.
##   kd: "n" nadir, "a" altın, "e" efsane; yoksa standart. Efsane parayla alınmaz: basari(id) doğruysa parasız açılır,
##   kosul oyuncuya gösterilen başarının adıdır (fiyat 0, sev 1, sinir 1 yazılır).

const KD := {"": "Standart", "n": "Nadir", "a": "Altın", "e": "Efsane"}
const KD_RENK := {"": Color("#8d99a6"), "n": Color("#5b9bf5"), "a": Color("#ffc83a"), "e": Color("#cf7dff")}
const KD_KALIN := {"": 2, "n": 2, "a": 3, "e": 3}
const KD_NOT := {"": "erken açılır", "n": "seviye atladıkça açılır", "a": "en gösterişlileri", "e": "parayla alınmaz, başarıyla açılır"}

var urunler: Array = []
var depo := {}                   # oyunun kaydındaki sözlük: para, al {id: adet}, sec {grup: id}, gor (son bakılan seviye)
var para_anahtar := "para"
var para_adi := "parça"
var esikler: Array = []          # 2. seviyeden başlayarak gereken puan
var puan := Callable()           # () -> int: oyuncunun toplam puanı
var puan_yolu := ""              # seviye nasıl artar
var para_yolu := ""              # para nereden gelir
var basari := Callable()         # (id) -> bool: efsane ürünün koşulu tamam mı
var kaydet := Callable()
var kapaninca := Callable()
var ses := Callable()            # (ad: String): "al", "olmaz", "tus"
var simge := Callable()          # (c: Control, id: String, r: Rect2): ürünün resmi
var yazi: Font
var acik := false
var renk := {"zemin": Color("#10151c"), "kart": Color("#1a222c"), "kenar": Color("#3a4a5b"), "yazi": Color("#f1e8d4"),
	"soluk": Color("#a9b7bd"), "vurgu": Color("#ffd89a"), "uyari": Color("#ff8a80")}

var _kok: Control
var _sekme := 0
var _kartlar: Array = []
var _para_y: Label
var _sev_y: Label
var _cubuk: ProgressBar
var _haber: Label
var _haber_t := 0.0
var _sekme_d: Array = []
var _bakilan := 0                # açılıştaki "son bakılan seviye": yeni açılan ürünler işaretlensin


# ------------------------------------------------------------------ kurallar

func _bol(ad: String) -> Dictionary:
	if typeof(depo.get(ad)) != TYPE_DICTIONARY:
		depo[ad] = {}
	return depo[ad]


func para() -> int:
	return maxi(0, int(depo.get(para_anahtar, 0)))


func para_ekle(n: int) -> void:
	depo[para_anahtar] = para() + n


func urun(id: String) -> Dictionary:
	for u: Dictionary in urunler:
		if u["id"] == id:
			return u
	return {}


## Alınan kademe ya da eldeki adet; kayıt elle bozulmuşsa bile sınırı aşmaz.
func adet(id: String) -> int:
	var u := urun(id)
	return clampi(int(_bol("al").get(id, 0)), 0, u["sinir"]) if not u.is_empty() else 0


func _kademe(v: Variant, i: int) -> int:
	return int(v[mini(i, v.size() - 1)]) if v is Array else int(v)


func fiyat(u: Dictionary) -> int:
	return _kademe(u["fiyat"], adet(u["id"]))


func gereken_sev(u: Dictionary) -> int:
	return _kademe(u["sev"], adet(u["id"]))


func _puan() -> int:
	return int(puan.call()) if puan.is_valid() else 0


func sev_hesapla(p: int) -> int:
	var s := 1
	for e: int in esikler:
		if p >= e:
			s += 1
	return s


func sev() -> int:
	return sev_hesapla(_puan())


## Alımı durduran neden: "" yok, "sinir", "kosul", "sev" ya da "para".
func engel(u: Dictionary) -> String:
	if adet(u["id"]) >= int(u["sinir"]):
		return "sinir"
	if u.get("kd", "") == "e" and not (basari.is_valid() and basari.call(u["id"])):
		return "kosul"
	if sev() < gereken_sev(u):
		return "sev"
	return "para" if para() < fiyat(u) else ""


func al(id: String) -> bool:
	var u := urun(id)
	if u.is_empty() or engel(u) != "":
		return false
	para_ekle(-fiyat(u))
	_bol("al")[id] = adet(id) + 1
	if u.has("grup"):
		_bol("sec")[u["grup"]] = id
	if kaydet.is_valid():
		kaydet.call()
	return true


## Oyunda harcanan ürünü çantadan çıkarır (en çok "en" tane); kaç tane çıktığını döndürür.
func kullan(id: String, en := 99) -> int:
	var n := mini(adet(id), en)
	_bol("al")[id] = adet(id) - n
	return n


## Takılı ürün ("" ise hiçbiri).
func secili(grup: String) -> String:
	var id := str(_bol("sec").get(grup, ""))
	return id if adet(id) > 0 else ""


func tak(id: String) -> void:
	var u := urun(id)
	if u.has("grup") and adet(id) > 0:
		_bol("sec")[u["grup"]] = "" if secili(u["grup"]) == id else id
		if kaydet.is_valid():
			kaydet.call()


## İki puan arasında kilidi açılan ürünlerin adları (oyun sonu ekranı için).
func acilanlar(eski: int, yeni: int) -> Array:
	var a := []
	for u: Dictionary in urunler:
		var s := _kademe(u["sev"], 0)
		if s > sev_hesapla(eski) and s <= sev_hesapla(yeni):
			a.append(u["ad"])
	return a


func _kademeli() -> bool:
	return urunler.any(func(u: Dictionary) -> bool: return u.has("kd"))


## Alınabilecek bir ürün var mı (menü düğmesindeki işaret için).
func alinir_var() -> bool:
	return urunler.any(func(u: Dictionary) -> bool: return engel(u) == "")


# ------------------------------------------------------------------ ekran

func _init() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS


func ac(sekme := 0) -> void:
	if acik:
		return
	acik = true
	_sekme = sekme
	_bakilan = int(depo.get("gor", 0))
	depo["gor"] = sev()
	_kur()


func kapat() -> void:
	if not acik:
		return
	acik = false
	if _kok != null:
		_kok.queue_free()
		_kok = null
	_kartlar.clear()
	if kaydet.is_valid():
		kaydet.call()
	if kapaninca.is_valid():
		kapaninca.call()


func _kutu(zemin: Color, kenar: Color, bosluk: int, kose := 10, kalin := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = zemin
	s.border_color = kenar
	s.set_border_width_all(kalin)
	s.set_corner_radius_all(kose)
	s.set_content_margin_all(bosluk)
	return s


func _yaz(metin: String, boy: int, r: Color, ana: Node) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", r)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if yazi != null:
		l.add_theme_font_override("font", yazi)
	ana.add_child(l)
	return l


func _dugme(metin: String, boy: int, is_: Callable, ana: Node) -> Button:
	var b := Button.new()
	b.text = metin
	b.add_theme_font_size_override("font_size", boy)
	if yazi != null:
		b.add_theme_font_override("font", yazi)
	b.pressed.connect(is_)
	ana.add_child(b)
	_dugme_renk(b, renk["kart"].lightened(0.06), renk["kenar"], renk["yazi"])
	return b


func _dugme_renk(b: Button, zemin: Color, kenar: Color, y: Color) -> void:
	for d in ["normal", "hover", "pressed", "focus"]:
		var ust: bool = d != "normal"
		var s := _kutu(zemin.lightened(0.08) if ust else zemin, renk["vurgu"] if ust else kenar, 8, 8)
		s.content_margin_left = 14
		s.content_margin_right = 14
		b.add_theme_stylebox_override(d, s)
	for r in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(r, y)


func _kur() -> void:
	if _kok != null:
		_kok.queue_free()
	_kartlar.clear()
	_sekme_d.clear()
	_kok = Control.new()
	_kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_kok.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_kok)
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.62)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kok.add_child(perde)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kok.add_child(orta)
	var e := _kok.get_viewport().get_visible_rect().size
	var pano := PanelContainer.new()
	pano.custom_minimum_size = Vector2(minf(e.x - 24.0, 1320.0), minf(e.y - 16.0, 800.0))
	pano.add_theme_stylebox_override("panel", _kutu(renk["zemin"], renk["kenar"], 16, 14))
	orta.add_child(pano)
	var y := VBoxContainer.new()
	y.add_theme_constant_override("separation", 9)
	pano.add_child(y)

	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", 12)
	y.add_child(ust)
	_yaz("MARKET", 34, renk["yazi"], ust)
	_bosluk(ust)
	for i in 2:
		var s := _dugme(["Standart ürünler", "Özel ürünler"][i], 21, _sekme_sec.bind(i), ust)
		s.custom_minimum_size = Vector2(190, 52)
		_sekme_d.append(s)
	_bosluk(ust)
	_dugme("Kapat (Esc)", 21, func() -> void: _cal("tus"); kapat(), ust).custom_minimum_size = Vector2(150, 52)

	var bilgi := HBoxContainer.new()
	bilgi.add_theme_constant_override("separation", 16)
	y.add_child(bilgi)
	_para_y = _yaz("", 25, renk["vurgu"], bilgi)
	_yaz(para_yolu, 16, renk["soluk"], bilgi).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bosluk(bilgi)
	_sev_y = _yaz("", 21, renk["yazi"], bilgi)
	_sev_y.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cubuk = ProgressBar.new()
	_cubuk.show_percentage = false
	_cubuk.custom_minimum_size = Vector2(170, 16)
	_cubuk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cubuk.add_theme_stylebox_override("background", _kutu(renk["kart"], renk["kenar"], 0, 8, 1))
	_cubuk.add_theme_stylebox_override("fill", _kutu(renk["vurgu"], renk["vurgu"], 0, 8, 0))
	bilgi.add_child(_cubuk)

	if _kademeli():
		var lej := HBoxContainer.new()
		lej.add_theme_constant_override("separation", 8)
		y.add_child(lej)
		for kd: String in KD:
			_rozet(kd, lej)
			_yaz(KD_NOT[kd], 15, renk["soluk"], lej)
			_bosluk(lej)
	var kay := ScrollContainer.new()
	kay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kay.follow_focus = true
	y.add_child(kay)
	var izgara := GridContainer.new()
	izgara.columns = 2
	izgara.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izgara.add_theme_constant_override("h_separation", 12)
	izgara.add_theme_constant_override("v_separation", 10)
	kay.add_child(izgara)
	for u: Dictionary in urunler:
		if u.get("ozel", false) == (_sekme == 1):
			_kart_kur(u, izgara)
	if _kartlar.size() <= 6:              # üç sıra alanı doldurur; fazlası kaydırılır, dördüncü sıranın ucu görünür
		for k: Dictionary in _kartlar:
			k["pano"].custom_minimum_size.y = 160

	_haber = _yaz(puan_yolu, 17, renk["soluk"], y)
	_haber.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_haber.custom_minimum_size.y = 24
	_yenile()
	if not _kartlar.is_empty():
		_kartlar[0]["dugme"].grab_focus()


func _bosluk(ana: Node) -> void:
	var b := Control.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ana.add_child(b)


func _sekme_sec(i: int) -> void:
	if i != _sekme:
		_cal("tus")
		_sekme = i
		_kur()


func _kart_kur(u: Dictionary, ana: Node) -> void:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.custom_minimum_size.y = 146
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	ana.add_child(pc)
	var sira := HBoxContainer.new()
	sira.add_theme_constant_override("separation", 14)
	sira.mouse_filter = Control.MOUSE_FILTER_PASS
	pc.add_child(sira)
	var resim := Control.new()
	resim.custom_minimum_size = Vector2(84, 84)
	resim.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resim.clip_contents = true
	resim.draw.connect(func() -> void:
		resim.draw_style_box(_kutu(renk["zemin"], renk["kenar"], 0, 10), Rect2(Vector2.ZERO, resim.size))
		if simge.is_valid():
			simge.call(resim, u["id"], Rect2(Vector2(8, 8), resim.size - Vector2(16, 16))))
	sira.add_child(resim)
	var orta := VBoxContainer.new()
	orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	orta.add_theme_constant_override("separation", 2)
	orta.mouse_filter = Control.MOUSE_FILTER_PASS
	sira.add_child(orta)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 10)
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orta.add_child(bas)
	_yaz(u["ad"], 23, renk["yazi"], bas)
	if _kademeli():
		_rozet(u.get("kd", ""), bas)
	var s0 := _kademe(u["sev"], 0)
	if _bakilan > 0 and s0 > _bakilan and s0 <= sev():
		_yaz("YENİ", 16, renk["vurgu"], bas).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ac_y := _yaz(u["acik"], 18, renk["soluk"], orta)
	ac_y.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ac_y.custom_minimum_size.x = 200
	var dur := _yaz("", 17, renk["soluk"], orta)
	var b := _dugme("", 20, _bas.bind(u["id"]), sira)
	b.custom_minimum_size = Vector2(158, 66)
	b.mouse_filter = Control.MOUSE_FILTER_PASS      # parmak düğmenin üstünden de kaydırabilsin
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kartlar.append({"u": u, "pano": pc, "durum": dur, "dugme": b, "resim": resim})


## Kademenin adı renkli kutuda: renk seçilemese de yazıdan anlaşılır.
func _rozet(kd: String, ana: Node) -> void:
	var k := PanelContainer.new()
	var s := _kutu(KD_RENK[kd] if kd != "" else renk["kenar"], Color(0, 0, 0, 0), 1, 5, 0)
	s.content_margin_left = 8
	s.content_margin_right = 8
	k.add_theme_stylebox_override("panel", s)
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ana.add_child(k)
	_yaz(KD[kd], 14, renk["yazi"] if kd == "" else Color("#14101c"), k)


func _bas(id: String) -> void:
	var u := urun(id)
	var en := engel(u)
	if en == "sinir" and u.has("grup"):
		tak(id)
		_cal("tus")
		_haber_ver("%s takıldı." % u["ad"] if secili(u["grup"]) == id else "%s çıkarıldı." % u["ad"], renk["vurgu"])
	elif al(id):
		_cal("al")
		_haber_ver("%s alındı." % u["ad"], renk["vurgu"])
	else:
		_cal("olmaz")
		match en:
			"sinir":
				_haber_ver("Sınıra ulaştın: elinde en çok %d tane durabilir." % u["sinir"] if u.get("tek", false) else "Bunun hepsini aldın.", renk["uyari"])
			"kosul":
				_haber_ver("Bunun için: %s" % tr(u["kosul"]), renk["uyari"])
			"sev":
				_haber_ver("Kilitli: seviye %d gerekir, sen seviye %d oldun." % [gereken_sev(u), sev()], renk["uyari"])
			"para":
				_haber_ver("%d %s eksik." % [fiyat(u) - para(), para_adi], renk["uyari"])
	_yenile()


func _haber_ver(m: String, r: Color) -> void:
	_haber.text = m
	_haber.add_theme_color_override("font_color", r)
	_haber_t = 4.0


func _yenile() -> void:
	if _kok == null:
		return
	var s := sev()
	_para_y.text = "%d %s" % [para(), para_adi]
	if s <= esikler.size():
		var alt: int = esikler[s - 2] if s >= 2 else 0
		_sev_y.text = "Seviye %d  ·  %d / %d puan" % [s, _puan(), esikler[s - 1]]
		_cubuk.max_value = maxi(1, esikler[s - 1] - alt)
		_cubuk.value = _puan() - alt
	else:
		_sev_y.text = "Seviye %d (en yüksek)" % s
		_cubuk.max_value = 1
		_cubuk.value = 1
	for i in _sekme_d.size():
		_dugme_renk(_sekme_d[i], renk["kart"].lightened(0.14) if i == _sekme else renk["zemin"], renk["vurgu"] if i == _sekme else renk["kenar"], renk["vurgu"] if i == _sekme else renk["soluk"])
	for k: Dictionary in _kartlar:
		var u: Dictionary = k["u"]
		var en := engel(u)
		var n := adet(u["id"])
		var b: Button = k["dugme"]
		var kilitli := en in ["sev", "kosul"]
		var kd: String = u.get("kd", "")
		var cer: Color = renk["kenar"] if en != "" else Color(renk["vurgu"], 0.7)
		if kd != "":
			cer = Color(KD_RENK[kd], 0.55 if kilitli else 1.0)
		var kutu := _kutu(renk["kart"] if not kilitli else renk["kart"].darkened(0.3), cer, 12, 10, KD_KALIN[kd])
		if kd == "e":                    # efsane: altın dış halka
			kutu.shadow_color = Color(KD_RENK["a"], 0.7)
			kutu.shadow_size = 3
		k["pano"].add_theme_stylebox_override("panel", kutu)
		k["resim"].modulate = Color(1, 1, 1, 0.45 if kilitli else 1.0)
		var d := ""
		if u.get("tek", false):
			d = "Çantada %d / %d" % [n, u["sinir"]]
		elif int(u["sinir"]) > 1:
			d = "Kademe %d / %d" % [n, u["sinir"]]
		var dr: Color = renk["soluk"]
		if en == "kosul":
			d = u["kosul"]
			dr = renk["uyari"]
		elif kilitli:
			d = "Seviye %d gerekir" % gereken_sev(u) + ("  ·  " + d if n > 0 else "")
			dr = renk["uyari"]
		elif en == "para":
			d += ("  ·  " if d != "" else "") + "%d %s eksik" % [fiyat(u) - para(), para_adi]
			dr = renk["uyari"]
		k["durum"].text = d
		k["durum"].visible = d != ""
		k["durum"].add_theme_color_override("font_color", dr)
		var zemin: Color = renk["kart"].lightened(0.06)
		var kenar: Color = renk["kenar"]
		var y: Color = renk["soluk"]
		match en:
			"":
				b.text = "%d %s" % [fiyat(u), para_adi] if fiyat(u) > 0 else "Al"
				zemin = renk["vurgu"].darkened(0.62)
				kenar = renk["vurgu"]
				y = renk["vurgu"]
			"para":
				b.text = "%d %s" % [fiyat(u), para_adi]
			"sev", "kosul":
				b.text = "Kilitli"
			"sinir":
				if u.has("grup"):
					var takili: bool = secili(u["grup"]) == u["id"]
					b.text = "Takılı" if takili else "Tak"
					y = renk["vurgu"] if takili else renk["yazi"]
				else:
					b.text = "Çanta dolu" if u.get("tek", false) else "Alındı"
		_dugme_renk(b, zemin, kenar, y)


func _cal(ad: String) -> void:
	if ses.is_valid():
		ses.call(ad)


func _process(dt: float) -> void:
	if not acik or _haber_t <= 0.0:
		return
	_haber_t -= dt
	if _haber_t <= 0.0 and _haber != null:
		_haber.text = puan_yolu
		_haber.add_theme_color_override("font_color", renk["soluk"])


func _notification(ne: int) -> void:
	if ne == NOTIFICATION_TRANSLATION_CHANGED and acik:
		_yenile()


func _input(e: InputEvent) -> void:
	if not acik:
		return
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		_cal("tus")
		kapat()
