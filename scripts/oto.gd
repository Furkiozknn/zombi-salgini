extends Node
## Otomatik tur: menü ve oyun içinden ekran görüntüleri, kare ölçümü. Bot gerçek oyun akışını sürer.
## godot --path . -- --oto=ekran [--tohum=N]

const Bot = preload("res://scripts/bot.gd")
const S = preload("res://scripts/sim/sabit.gd")

var ana
var botlar: Array = []
var _kareler := PackedFloat32Array()

func kare(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func goruntu(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://araclar/ekran"))
	img.save_png(ProjectSettings.globalize_path("res://araclar/ekran/%s.png" % ad))
	print("OTO: goruntu ", ad, " ", img.get_size())

func _ready() -> void:
	_calis.call_deferred()

func _process(delta: float) -> void:
	if ana.durum == "oyun" and botlar.size() > 0:
		var ks := []
		for b in botlar:
			ks.append(b.komut(ana.dunya, 1.0 / 60.0))
		ana.bot_komutlari = ks
		_kareler.append(delta)

func _calis() -> void:
	match ana.oto_mod:
		"ekran":
			await _ekran()
		"boyut":
			await _boyut()
		"yayin":
			await _yayin()
		"market":
			await _market()
		"vitrin":
			await _vitrin()
	get_tree().quit()

## Market ekranı: kayda yazmadan, örnek para ve puanla.
func _market() -> void:
	ana.market.depo = {"para": 21, "gor": 2, "al": {"sargi": 2, "kemer": 1, "mont_kor": 1}, "sec": {"mont": "mont_kor"}}
	ana.market.puan = func() -> int: return 176
	ana.kayit["kurtulus"] = 1
	ana.kayit["oldurme"] = 96
	ana.market.kaydet = Callable()
	ana._menu()
	await kare(30)
	await goruntu("market_menu_" + ana.etiket)
	ana._market_ac()
	await kare(20)
	await goruntu("market_1_" + ana.etiket)
	ana.market._sekme_sec(1)
	ana.market._bas("siren")
	await kare(20)
	await goruntu("market_2_" + ana.etiket)
	ana.market._bas("mont_pilot")
	ana.market.depo["al"]["fener_kutup"] = 1
	ana.market.tak("fener_kutup")
	await kare(20)
	await goruntu("market_3_" + ana.etiket)
	ana.market.kapat()
	await kare(10)
	ana.basla(1)
	await kare(60)
	await goruntu("market_mont_" + ana.etiket)
	ana.dunya.oyuncular[0].oldurme = 70
	ana.dunya.oyuncular[0].parca = 7
	ana.dunya.sonuc = "oldu"
	ana.market.puan = func() -> int: return ana.kayit["oldurme"] + 60
	ana.kayit["oldurme"] = 0
	ana.kayit["kurtulus"] = 0
	ana._sonuc()
	await kare(20)
	await goruntu("market_sonuc_" + ana.etiket)

func _ekran() -> void:
	await kare(40)
	await goruntu("01_menu")
	ana.basla(1)
	botlar = [Bot.new(1, ana.dunya.tohum)]
	await kare(90)
	await goruntu("02_baslangic")
	# bir süre oyna: ilk çatışma ve arama
	var t0 := Time.get_ticks_msec()
	var cekildi := {}
	while Time.get_ticks_msec() - t0 < 70000 and ana.durum == "oyun":
		await kare(1)
		var d = ana.dunya
		var o = d.oyuncular[0]
		if not cekildi.has("catisma") and d.olaylar.size() >= 0:
			for z in d.zombiler:
				if z.durum == 2 and z.p.distance_to(o.p) < 260.0 and o.ates > 2:
					await goruntu("03_catisma")
					cekildi["catisma"] = true
					break
		if not cekildi.has("bina") and d.harita.t(int(o.p.x / 32), int(o.p.y / 32)) == 2:
			await kare(20)
			await goruntu("04_bina_ici")
			cekildi["bina"] = true
		if cekildi.size() >= 2 and Time.get_ticks_msec() - t0 > 30000:
			break
	var ort := 0.0
	var en := 0.0
	for k in _kareler:
		ort += k
		en = maxf(en, k)
	ort /= maxf(_kareler.size(), 1)
	var s := _kareler.duplicate()
	s.sort()
	var p95: float = s[int(s.size() * 0.95)] if s.size() > 0 else 0.0
	print("OTO: kare %d, ort %.1f ms (%.0f FPS), %%95 %.1f ms, en kotu %.1f ms, bellek %d MB, zombi %d, oldurme %d" % [_kareler.size(), ort * 1000.0, 1.0 / maxf(ort, 0.0001), p95 * 1000.0, en * 1000.0, int(OS.get_static_memory_usage() / 1048576), ana.dunya.zombiler.size(), ana.dunya.oyuncular[0].oldurme])
	# kış: tipi sırasında yanan bir ateşin başı, sonra yağmacı
	var dd = ana.dunya
	var oo = dd.oyuncular[0]
	oo.can = oo.can_max
	var ai := 0
	for i in dd.atesler.size():
		if dd.atesler[i]["tur"] == "varil" and (dd.atesler[i]["p"] as Vector2).distance_to(oo.p) < (dd.atesler[ai]["p"] as Vector2).distance_to(oo.p):
			ai = i
	dd.atesler[ai]["kalan"] = 60.0
	oo.p = dd._coz(dd.atesler[ai]["p"] + Vector2(0, 40), S.OYUNCU_R)
	oo.isi = 22.0
	dd.tipi_sayac = 0.05
	await kare(150)
	await goruntu("07_tipi_ates")
	var yg = dd.yagmaci()
	if yg != null:
		dd.tipi = 0.0
		oo.p = dd._coz(yg.p + Vector2(-150, 0), S.OYUNCU_R)
		await kare(25)
		await goruntu("08_yagmaci")
	# duraklatma ve sonuç
	ana._duraklat()
	await kare(10)
	await goruntu("05_duraklat")
	ana._devam()
	ana.dunya.oyuncular[0].olu = true
	ana.dunya.faz = "bitti"
	ana.dunya.sonuc = "oldu"
	await kare(130)
	await goruntu("06_sonuc")

func _boyut() -> void:
	ana.basla(2)
	botlar = [Bot.new(1, 1), Bot.new(2, 2)]
	await kare(240)
	get_window().size = Vector2i(960, 540)
	await kare(30)
	await goruntu("07_iki_kisi_960")
	get_window().size = Vector2i(1280, 720)
	await kare(20)
	await goruntu("08_iki_kisi")

func _kaydet_yayin(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://yayin-gorsel/%s.png" % ad))
	print("OTO: yayin ", ad, " ", img.get_size())

func _baslik(boy: int, alt: bool) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var perde := ColorRect.new()
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	perde.color = Color(0, 0, 0, 0.28)
	c.add_child(perde)
	var l := Label.new()
	l.text = "ZOMBİ SALGINI"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ana.kalin)
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", Color("#ebdfc4"))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 14)
	c.add_child(l)
	if alt:
		var a := Label.new()
		a.text = "Kış gecesi şehirde kaç, ısın, tahliye pistine ulaş · 1-2 kişi aynı ekran"
		a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		a.offset_top = boy * 1.95
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		a.add_theme_font_override("font", ana.yazi)
		a.add_theme_font_size_override("font_size", int(boy * 0.3))
		a.add_theme_color_override("font_color", Color("#a9d3e6"))
		a.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		a.add_theme_constant_override("outline_size", 8)
		c.add_child(a)
	var cizgi := ColorRect.new()
	cizgi.color = Color("#e5484d")
	cizgi.anchor_left = 0.5
	cizgi.anchor_right = 0.5
	cizgi.anchor_top = 0.5
	cizgi.anchor_bottom = 0.5
	cizgi.offset_left = -boy * 2.2
	cizgi.offset_right = boy * 2.2
	cizgi.offset_top = boy * 0.62
	cizgi.offset_bottom = boy * 0.62 + maxf(boy * 0.07, 3.0)
	c.add_child(cizgi)
	ana._katman.add_child(c)
	return c

func _yayin() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://yayin-gorsel"))
	var w := get_window()
	# 1: başlangıç
	ana.basla(1)
	botlar = [Bot.new(1, ana.dunya.tohum)]
	await kare(240)
	await _kaydet_yayin("ekran-1")
	# 2: çatışma (bir süre oyna)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await kare(1)
		var o = ana.dunya.oyuncular[0]
		var yakin := 0
		for z in ana.dunya.zombiler:
			if z.durum == 2 and z.p.distance_to(o.p) < 300.0:
				yakin += 1
		if yakin >= 3 and o.ates > 4 and ana.arayuz._bildirim.size() == 0:
			break
	await _kaydet_yayin("ekran-2")
	# 3: sürü uyarısı
	ana.dunya.suru_sayac = 6.5
	ana.dunya.suru_uyari_verildi = false
	await kare(70)
	await _kaydet_yayin("ekran-3")
	# afiş ve kapak: oyun görüntüsü üstüne başlık
	ana.arayuz.visible = false
	w.size = Vector2i(1280, 640)
	await kare(20)
	var b := _baslik(124, true)
	await kare(3)
	await _kaydet_yayin("afis")
	b.queue_free()
	w.size = Vector2i(630, 500)
	await kare(20)
	b = _baslik(128, false)
	await kare(3)
	await _kaydet_yayin("kapak")
	b.queue_free()
	w.size = Vector2i(1280, 720)
	ana.arayuz.visible = true
	# 4: iki kişi final
	ana.basla(2)
	botlar = [Bot.new(1, 3), Bot.new(2, 4)]
	var d = ana.dunya
	for o in d.oyuncular:
		o.p = d.harita.telsiz + Vector2(-60 + o.no * 40, 60)
		o.silahlar[2] = true
		o.sarjor[2] = 6
		o.yedek["fisek"] = 12
	await kare(30)
	d.faz = "final"
	d.final_sure = S.FINAL_SURE
	d._final_dalga = 3.0
	d._gurultu(d.harita.telsiz, 1400.0)
	d._olay({"t": "final", "p": d.harita.telsiz})
	await kare(420)
	await _kaydet_yayin("ekran-4")
	# ikon
	ana.arayuz.visible = false
	w.size = Vector2i(512, 512)
	await kare(10)
	var ik := Ikon.new()
	ik.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ana._katman.add_child(ik)
	await kare(3)
	await _kaydet_yayin("ikon")

class Ikon extends Control:
	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color("#0e141b"))
		var m := s * 0.5
		# fener konisi
		var o := m + Vector2(-s.x * 0.28, s.y * 0.3)
		var z := m + Vector2(s.x * 0.1, -s.y * 0.12)
		var yon := (z - o).normalized()
		var koni := PackedVector2Array([o])
		var renkler := PackedColorArray([Color(1.0, 0.85, 0.6, 0.7)])
		for i in 21:
			var a := yon.angle() - 0.36 + 0.72 * i / 20.0
			koni.append(o + Vector2.from_angle(a) * s.x * 1.1)
			renkler.append(Color(1.0, 0.85, 0.6, 0.0))
		draw_polygon(koni, renkler)
		# zombi silueti: koyu gövde, uzanan kollar, soluk kafa
		var r := s.x * 0.2
		var kol := -yon
		draw_line(z + kol.orthogonal() * r * 0.7, z + kol.orthogonal() * r * 0.5 + kol * r * 1.5, Color("#090b0d"), r * 0.42)
		draw_line(z - kol.orthogonal() * r * 0.7, z - kol.orthogonal() * r * 0.5 + kol * r * 1.5, Color("#090b0d"), r * 0.42)
		draw_circle(z, r, Color("#090b0d"))
		draw_circle(z + kol * r * 0.2, r * 0.5, Color("#56604f"))
		draw_circle(z + kol * r * 0.4 + kol.orthogonal() * r * 0.18, r * 0.08, Color("#e5484d"))
		draw_circle(z + kol * r * 0.4 - kol.orthogonal() * r * 0.18, r * 0.08, Color("#e5484d"))
		# oyuncu
		draw_circle(o + Vector2(3, 6), s.x * 0.085, Color(0, 0, 0, 0.5))
		draw_circle(o, s.x * 0.08, Color("#ebdfc4"))
		draw_circle(o - yon * s.x * 0.01, s.x * 0.045, Color("#2a2621"))
		draw_rect(Rect2(Vector2(0, s.y - s.y * 0.05), Vector2(s.x, s.y * 0.05)), Color("#e5484d"))

## Aynı tohumla aynı yerler: görsel değişiklikleri önce/sonra karşılaştırmak için. Dosyalar --etiket ile ayrılır.
func _vitrin() -> void:
	ana.tohum = 77
	await kare(30)
	await goruntu(ana.etiket + "_0menu")
	ana.basla(1)
	ana.arayuz._bildirim.clear()
	var d = ana.dunya
	var o = d.oyuncular[0]
	seed(5)
	var bos := func(p: Vector2) -> Vector2: return d._coz(p, 14.0)
	var kur := func(p: Vector2, yon: Vector2) -> void:
		o.p = bos.call(p)
		o.yon = yon.normalized()
		ana.sahne.kamera.position = o.p
		ana.sahne.kamera.reset_smoothing()
		o.can = o.can_max
		o.isi = 90.0
		d.suru_sayac = 99.0
		ana.bot_komutlari = [_dur(o.yon)]
	# sokak lambası altında çatışma, her tür zombi
	var lp: Vector2 = d.harita.lambalar[3]
	kur.call(lp + Vector2(-60, 40), Vector2(1, 0.15))
	for i in 7:
		var zp: Vector2 = o.p + Vector2(130 + 42 * i, -80 + 47 * (i % 4))
		var z = d._zombi_ekle(bos.call(zp), i % 6, 2)
		z.can = 50.0
	d._zombi_ekle(bos.call(o.p + Vector2(-90, 60)), 0, 2)
	await kare(40)
	ana.sahne.olay({"t": "zombi_oldu", "p": o.p + Vector2(90, 60), "tur": 0, "yon": Vector2.RIGHT, "id": 3})
	ana.sahne.olay({"t": "zombi_oldu", "p": o.p + Vector2(150, 90), "tur": 1, "yon": Vector2.RIGHT, "id": 4})
	await kare(8)
	d._ates(o)
	await kare(2)
	await goruntu(ana.etiket + "_1catisma")
	d.zombiler.clear()
	# bina içi
	var b: Rect2i = d.harita.binalar[4]["r"]
	kur.call(d.harita.merkez(b.get_center()), Vector2(-1, 0.4))
	await kare(40)
	await goruntu(ana.etiket + "_2bina")
	# yanan varil başı, park
	d.atesler[0]["kalan"] = 60.0
	kur.call(d.atesler[0]["p"] + Vector2(0, 46), Vector2(0.6, -1))
	d._zombi_ekle(bos.call(o.p + Vector2(-120, -40)), 5, 0)
	await kare(60)
	await goruntu(ana.etiket + "_3ates")
	d.zombiler.clear()
	kur.call(d.harita.tahliye + Vector2(-120, 60), Vector2(1, -0.4))
	await kare(40)
	await goruntu(ana.etiket + "_4pist")
	d.tipi_sayac = 0.05
	await kare(150)
	await goruntu(ana.etiket + "_5tipi")

func _dur(yon: Vector2):
	var k = preload("res://scripts/sim/komut.gd").new()
	k.nisan = yon
	return k
