extends Control
## Oyun içi gösterge: can, dayanıklılık, silah ve mermi, envanter, hedef ve yön oku, sürü uyarısı,
## etkileşim ipucu, kısa bildirimler, hasar kenarlığı. Tümü _draw ile, tek yazı tipi.

const S = preload("res://scripts/sim/sabit.gd")
const Kayit = preload("res://scripts/oyun/kayit.gd")
const P = preload("res://scripts/oyun/palet.gd")

var dunya
var sahne
var yazi: Font
var kisi := 1
var _bildirim: Array = []        # {m, t, renk}
var _suru_t := 0.0
var _suru_yon := Vector2.RIGHT
var _hasar := [0.0, 0.0]
var _vuruslar: Array = []         # son vuruşların yeri: {o, k, t}
var _zaman := 0.0
var dokunmatik := false           # ekran tuşları açık
var nisangah := Vector2(-1, -1)
var yalniz_hava := false          # ara sahne: gösterge gizli, kar yağar
var _kar: ArrayMesh               # kar tanesi döşemesi: bir kez kurulur, kaydırılarak çizilir
var _kar_yer := Vector2.ZERO
var _hava: Control                # kar, tipi perdesi, kenar karartısı: göstergenin altında, her karede
var _nisan: Control               # nişangâh: her karede
var _sayac := 0
var _kutu: StyleBoxFlat
var _tipi_g := 0.0               # tipi yoğunluğu (yumuşak geçiş)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hava = _kat(_hava_ciz)
	_hava.show_behind_parent = true
	_nisan = _kat(_nisan_ciz)
	_kutu = StyleBoxFlat.new()
	_kutu.bg_color = P.PANEL
	_kutu.border_color = Color(P.PANEL_KENAR, 0.75)
	_kutu.set_border_width_all(1)
	_kutu.set_corner_radius_all(7)
	_kutu.shadow_color = Color(0, 0, 0, 0.35)
	_kutu.shadow_size = 5
	_kutu.shadow_offset = Vector2(0, 2)

func _kat(ciz: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(ciz)
	add_child(c)
	return c

func bildir(m: String, renk := P.KUM, sure := 3.2) -> void:
	_bildirim.append({"m": m, "t": 3.2 - sure, "renk": renk})
	if _bildirim.size() > 4:
		_bildirim.remove_at(0)

func olay(e: Dictionary) -> void:
	match e["t"]:
		"suru_uyari":
			_suru_t = S.SURU_UYARI + 2.0
			_suru_yon = e["yon"]
		"hasar":
			_hasar[e["o"] - 1] = 1.0
			_vuruslar.append({"o": e["o"], "k": e["k"], "t": 0.0})
			if _vuruslar.size() > 4:
				_vuruslar.remove_at(0)
		"mermi_bitti":
			bildir("Mermi bitti: levyeye geçtin. Dolaplarda mermi ara." if e["s"] == 0 else "Mermi bitti: %s elinde." % S.SILAHLAR[e["s"]]["ad"], P.ALARM)
		"aldi":
			var m := ""
			match e["tur"]:
				"tabanca": m = "+%d tabanca mermisi" % e["n"]
				"fisek": m = "+%d fişek" % e["n"]
				"tufek": m = "+%d tüfek mermisi" % e["n"]
				"ok": m = "+%d ok" % e["n"]
				"sargi": m = "+1 sargı"
				"parca": m = "+%d parça" % e["n"]
				"tahta": m = "+%d tahta" % e["n"]
				"saat": m = "+1 çalar saat (%s: at, zombiler ona gitsin)" % ("G" if e["o"] == 1 else "Home")
				"pil": m = "Telsiz pili bulundu! (%d / %d)" % [dunya.pil, S.PIL_GEREK]
				"silah": m = "%s bulundu!" % S.SILAHLAR[e["n"]]["ad"]
			bildir(("%d. oyuncu: " % e["o"] if kisi > 1 else "") + m, P.FENER if e["tur"] in ["silah", "pil"] else P.KUM)
		"arandi":
			if e["bos"]:
				bildir("Boş çıktı.", P.SOLUK)
		"barikat":
			bildir("Kapı tahtayla kapatıldı.")
		"barikat_kirildi":
			bildir("Bir barikat kırıldı!", P.ALARM)
		"final":
			bildir("Telsiz açık: helikopter yolda. Dayan!", P.FENER)
		"inis":
			bildir("Helikopter indi: piste koş!", P.FENER)
		"dustu":
			bildir("%d. oyuncu yerde! Yanına gidip E ile kaldır." % e["o"], P.ALARM)
		"kalkti":
			bildir("%d. oyuncu ayağa kalktı." % e["o"])
		"cep_soba":
			bildir("Cep soban yandı: ısındın.", P.FENER)
		"gelisti":
			bildir("Geliştirme alındı.")
		"yakti":
			bildir("Ateş yandı: yanında ısın. Ses zombileri çeker.", P.FENER)
		"sondu":
			if dunya.oyuncular.any(func(oo): return oo.ayakta() and oo.p.distance_to(e["p"]) < 300.0):
				bildir("Ateş söndü.", P.SOLUK)
		"tipi":
			bildir("Dışarıda kalan zombiler buz tutuyor: levyeyle tek vuruşta kır.", P.AYAZ)
		"buz_cozuldu":
			if dunya.oyuncular.any(func(oo): return oo.ayakta() and oo.p.distance_to(e["p"]) < 200.0):
				bildir("Bir zombinin buzu çözüldü!", P.ALARM)
		"patladi":
			if not e.has("saat"):
				bildir("Varil patladı!", P.FENER)
		"ciglik_hazir":
			bildir("Çığırtkan bağırmak üzere: hemen indir!", P.ALARM)
		"ciglik":
			bildir("Çığlık! Çevredeki zombiler koşuyor.", P.ALARM)
		"ayaz_patladi":
			if dunya.oyuncular.any(func(oo): return oo.ayakta() and oo.p.distance_to(e["p"]) < S.AYAZ_R):
				bildir("Ayaz patladı: ısın düştü. Onu uzaktan indir.", P.AYAZ)
		"son_nefes":
			bildir("Son nefes! Ayakta kaldın.", P.FENER)
		"yagma_bos":
			bildir("Dolap boş: pili biri senden önce almış! Çantalı zombiyi bul.", P.ALARM)
		"yagmaci_oldu":
			bildir("Yağmacı düştü: çantası yere saçıldı.", P.FENER)
		"bos":
			pass

func _process(delta: float) -> void:
	_zaman += delta
	_suru_t = maxf(_suru_t - delta, 0.0)
	_kar_adim(delta)
	for i in 2:
		_hasar[i] = maxf(_hasar[i] - delta * 1.8, 0.0)
	for v: Dictionary in _vuruslar:
		v["t"] += delta
	_vuruslar = _vuruslar.filter(func(v: Dictionary) -> bool: return v["t"] < 0.9)
	var i2 := 0
	while i2 < _bildirim.size() and not yalniz_hava:
		_bildirim[i2]["t"] += delta
		if _bildirim[i2]["t"] > 3.2:
			_bildirim.remove_at(i2)
		else:
			i2 += 1
	_hava.queue_redraw()
	_nisan.queue_redraw()
	_sayac += 1
	if _sayac % 3 == 0 or _hasar[0] + _hasar[1] > 0.0:      # yazılar pahalı: saniyede 20 kez yeter
		queue_redraw()

const KAR_BOY := Vector2(900.0, 720.0)

func _kar_adim(delta: float) -> void:
	if _kar == null:
		var k := Kayit.new()
		var g := RandomNumberGenerator.new()
		g.seed = 8
		for i in 34:
			var r := g.randf_range(0.9, 2.1)
			var p := Vector2(g.randf() * KAR_BOY.x, g.randf() * KAR_BOY.y)
			k.draw_circle(p, r * 1.9, Color(0.85, 0.92, 1.0, 0.16))
			k.draw_circle(p, r, Color(0.92, 0.96, 1.0, 0.55))
		_kar = k.ag()
	var hedef := 0.0
	if dunya != null:
		hedef = 1.0 if dunya.tipi > 0.0 else 0.0
	_tipi_g = move_toward(_tipi_g, hedef, delta * 0.4)
	_kar_yer += Vector2(-40.0 - 520.0 * _tipi_g, 55.0 + 140.0 * _tipi_g) * delta

## Kar üç derinlikte: yakındaki iri ve hızlı. Kamera yürüyünce taneler de geride kalır.
func _hava_ciz() -> void:
	if dunya == null:
		return
	var ek := size
	if _tipi_g > 0.01:
		_hava.draw_rect(Rect2(Vector2.ZERO, ek), Color(P.AYAZ, 0.16 * _tipi_g))
	var kam: Vector2 = sahne.kamera.get_screen_center_position() if sahne != null and sahne.kamera != null else Vector2.ZERO
	for i in 3 + int(ceil(_tipi_g * 3.0)):
		var olcek: float = [0.8, 1.15, 1.7, 0.95, 1.35, 2.0][i]
		var boy := KAR_BOY * olcek
		var o: Vector2 = (_kar_yer * [0.8, 1.1, 1.6, 1.3, 1.9, 2.4][i] - kam * [0.75, 1.0, 1.25, 0.9, 1.1, 1.3][i] + Vector2(311, 173) * i).posmodv(boy) - boy
		var a: float = [0.55, 0.8, 0.5, 1.0, 1.0, 0.8][i]
		var egim := Transform2D(0.0, Vector2(olcek * (1.0 + 0.9 * _tipi_g), olcek), 0.0, Vector2.ZERO) if _tipi_g > 0.0 else Transform2D(0.0, Vector2(olcek, olcek), 0.0, Vector2.ZERO)
		boy.x *= 1.0 + 0.9 * _tipi_g
		var y: float = o.y
		while y < ek.y:
			var x: float = o.x
			while x < ek.x:
				_hava.draw_mesh(_kar, null, Transform2D(egim.x, egim.y, Vector2(x, y)), Color(1, 1, 1, a))
				x += boy.x
			y += boy.y
	# köşelere doğru kararan kenar
	var u := PackedVector2Array()
	var r := PackedColorArray()
	var ic := Rect2(ek * 0.24, ek * 0.52)
	var kn := [Vector2.ZERO, Vector2(ek.x * 0.5, 0), Vector2(ek.x, 0), Vector2(ek.x, ek.y * 0.5), ek, Vector2(ek.x * 0.5, ek.y), Vector2(0, ek.y), Vector2(0, ek.y * 0.5)]
	var kc := [Color(0.0, 0.01, 0.03, 0.62), Color(0.0, 0.01, 0.03, 0.30)]
	for i in 8:
		var a0: Vector2 = kn[i]
		var a1: Vector2 = kn[(i + 1) % 8]
		var b0 := ek * 0.5 + (a0 - ek * 0.5) * (0.62 if i % 2 == 0 else 0.60)
		var b1 := ek * 0.5 + (a1 - ek * 0.5) * (0.60 if i % 2 == 0 else 0.62)
		var bos := Color(0.0, 0.01, 0.03, 0.0)
		u.append_array([a0, a1, b1, a0, b1, b0])
		r.append_array([kc[i % 2], kc[(i + 1) % 2], bos, kc[i % 2], bos, bos])
	RenderingServer.canvas_item_add_triangle_array(_hava.get_canvas_item(), PackedInt32Array(), u, r)

func _nisan_ciz() -> void:
	if dunya == null or nisangah.x < 0.0 or not dunya.oyuncular[0].ayakta():
		return
	var o0 = dunya.oyuncular[0]
	var acik: float = 8.0 + (S.SILAHLAR[o0.silah]["dagilim"] + o0.bloom) * 60.0
	for k in 4:
		var y := Vector2.from_angle(k * PI * 0.5 + PI * 0.25)
		_nisan.draw_line(nisangah + y * acik, nisangah + y * (acik + 7.0), Color(0, 0, 0, 0.6), 4.0)
		_nisan.draw_line(nisangah + y * acik, nisangah + y * (acik + 7.0), P.KUM, 2.0)
	_nisan.draw_circle(nisangah, 1.6, P.KUM)

func _ekran(p: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * p

func _yaz(m: String, p: Vector2, boy: int, renk: Color, hiza := HORIZONTAL_ALIGNMENT_LEFT, gen := -1.0) -> void:
	m = tr(m)
	draw_string_outline(yazi, p, m, hiza, gen, boy, 4, Color(0, 0, 0, 0.6))
	draw_string(yazi, p, m, hiza, gen, boy, renk)

func _panel(r: Rect2) -> void:
	draw_style_box(_kutu, r)

func _draw() -> void:
	if dunya == null or yalniz_hava:
		return
	var ek := size
	# hasar / düşük can kenarlığı
	for o in dunya.oyuncular:
		var dusuk: float = 1.0 - clampf(o.can / (o.can_max * 0.35), 0.0, 1.0) if o.ayakta() else 0.0
		var g: float = maxf(_hasar[o.no - 1] * 0.5, dusuk * (0.25 + 0.1 * sin(_zaman * 5.0)))
		if g > 0.01:
			for k in 6:
				var w := 10.0 + k * 10.0
				var c := Color(P.ALARM, g * (0.22 - k * 0.035))
				draw_rect(Rect2(0, 0, ek.x, w), c)
				draw_rect(Rect2(0, ek.y - w, ek.x, w), c)
				draw_rect(Rect2(0, 0, w, ek.y), c)
				draw_rect(Rect2(ek.x - w, 0, w, ek.y), c)
	# ayaz: kenarlarda buz
	var en_soguk := S.ISI_MAX
	for o in dunya.oyuncular:
		if o.ayakta():
			en_soguk = minf(en_soguk, o.isi)
	if en_soguk < S.ISI_SOGUK:
		var g2: float = 1.0 - en_soguk / S.ISI_SOGUK
		for k in 5:
			var w2 := 14.0 + k * 14.0
			var c2 := Color(P.AYAZ, g2 * (0.16 - k * 0.03))
			draw_rect(Rect2(0, 0, ek.x, w2), c2)
			draw_rect(Rect2(0, ek.y - w2, ek.x, w2), c2)
			draw_rect(Rect2(0, 0, w2, ek.y), c2)
			draw_rect(Rect2(ek.x - w2, 0, w2, ek.y), c2)
	# oyuncu panelleri
	for o in dunya.oyuncular:
		if dokunmatik and o.no == 2:      # sol üst köşe, duraklat düğmesinin solu
			var ol := minf(1.0, (ek.x * 0.3 - 62.0) / 384.0)
			draw_set_transform(Vector2(16, 14), 0.0, Vector2(ol, ol))
			_oyuncu_paneli(o, Vector2.ZERO)
			draw_set_transform(Vector2.ZERO)
		elif dokunmatik:            # çubuk ile Saat düğmesinin arasında, sığdığı kadar büyük
			var bos := ek.x - 760.0
			var ob := clampf(bos / 384.0, 1.0, 1.7)
			draw_set_transform(Vector2(270.0 + (bos - 384.0 * ob) * 0.5, ek.y - 96.0 * ob - 9.0), 0.0, Vector2(ob, ob))
			_oyuncu_paneli(o, Vector2.ZERO)
			draw_set_transform(Vector2.ZERO)
		else:
			_oyuncu_paneli(o, Vector2(20, ek.y - 112) if o.no == 1 else Vector2(ek.x - 392, ek.y - 112))
	# hedef
	var hedef: Vector2 = dunya.harita.telsiz if dunya.faz == "yol" else dunya.harita.tahliye
	var m: Vector2 = dunya.merkez()
	var metin := ""
	var pil_hedef := pil_hedefi(dunya, m)
	match dunya.faz:
		"yol":
			if pil_hedef.x >= 0.0:
				hedef = pil_hedef
				var yg = dunya.yagmaci()
				var yer := "çantalı zombiye" if yg != null and yg.p == pil_hedef else "işaretli binaya"
				metin = "Telsiz pili %d / %d  ·  %s %d m" % [dunya.pil, S.PIL_GEREK, yer, int(m.distance_to(hedef) / S.T * 2.0)]
			else:
				metin = "Pistteki telsize ulaş  ·  %d m  ·  şimdi çağırırsan %d sn dayanırsın" % [int(m.distance_to(hedef) / S.T * 2.0), int(dunya.final_tahmini())]
		"final":
			metin = "Helikopter geliyor: %d sn  ·  dayan!" % int(ceil(dunya.final_sure))
		"inis":
			metin = "Helikopter indi: hepiniz piste!"
	if dunya.faz == "yol":
		var saat_m: String = "Saat %s  ·  pilot şafakta (05:00) kalkar" % dunya.saat_metni() if dunya.zaman < S.SAFAK else "Saat %s  ·  şafak söktü, pilot hazır" % dunya.saat_metni()
		var sg := yazi.get_string_size(tr(saat_m), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_yaz(saat_m, Vector2(ek.x - 20 - sg, 30), 15, P.SOLUK)
	var gen := yazi.get_string_size(tr(metin), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
	_panel(Rect2(ek.x * 0.5 - gen * 0.5, 14, gen, 38))
	_yaz(metin, Vector2(ek.x * 0.5 - gen * 0.5, 40), 20, P.FENER if dunya.faz != "yol" else P.KUM, HORIZONTAL_ALIGNMENT_CENTER, gen)
	_kenar_oku(_ekran(hedef), P.FENER if dunya.faz != "yol" else P.KUM, 22.0 if dokunmatik else 14.0)
	# güvenli evler (yakındaysa)
	for b in dunya.harita.binalar:
		if b["guvenli"]:
			var gp: Vector2 = dunya.harita.merkez(b["r"].get_center())
			if gp.distance_to(m) < 900.0:
				_kenar_oku(_ekran(gp), P.GUVENLI_LAMBA, 9.0)
	# sürü uyarısı
	if _suru_t > 0.0:
		var a := clampf(_suru_t, 0.0, 1.0) * (0.75 + 0.25 * sin(_zaman * 10.0))
		_panel(Rect2(ek.x * 0.5 - 170, 62, 340, 40))
		_yaz("SÜRÜ YAKLAŞIYOR", Vector2(ek.x * 0.5 - 170, 90), 24, Color(P.ALARM, a), HORIZONTAL_ALIGNMENT_CENTER, 340)
		var orta := ek * 0.5
		var uc: Vector2 = orta + _suru_yon * minf(ek.x, ek.y) * 0.42
		_ok(uc, _suru_yon, Color(P.ALARM, a), 18.0)
	# tipi uyarısı / süresi
	if dunya.tipi > 0.0 or dunya.tipi_uyari_verildi:
		var tm := "TİPİ: içeriye ya da ateşin yanına sığın  ·  %d sn" % int(ceil(dunya.tipi)) if dunya.tipi > 0.0 else "Tipi geliyor: %d sn içinde sığınak bul" % int(ceil(dunya.tipi_sayac))
		var ty := 62.0 if _suru_t <= 0.0 else 108.0
		var tg := yazi.get_string_size(tr(tm), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
		_panel(Rect2(ek.x * 0.5 - tg * 0.5, ty, tg, 36))
		_yaz(tm, Vector2(ek.x * 0.5 - tg * 0.5, ty + 25), 20, P.AYAZ, HORIZONTAL_ALIGNMENT_CENTER, tg)
	# etkileşim ipuçları
	for o in dunya.oyuncular:
		if not o.ayakta():
			continue
		var h: Dictionary = dunya.etkilesim_hedefi(o)
		if h.is_empty():
			continue
		var tus := ("Kullan" if dokunmatik else "E") if o.no == 1 else "Enter"
		var ad := ""
		match h["tur"]:
			"ara": ad = "Ara (basılı tut)"
			"barikat": ad = "Kapıya barikat (tahta %d)" % o.tahta
			"kaldir": ad = "Arkadaşını kaldır (basılı tut)"
			"tezgah": ad = "Tezgâh: geliştir (parça %d)" % o.parca
			"telsiz": ad = "Telsiz: helikopter çağır (%d sn dayan)" % int(dunya.final_tahmini())
			"telsiz_eksik": ad = "Telsizin pili yok: %d / %d" % [dunya.pil, S.PIL_GEREK]
			"yak": ad = "Ateş yak (1 tahta)"
		var sp := _ekran(o.p) + Vector2(0, -48)
		var t2 := "%s  %s" % [tus, ad]
		var tb := 24 if dokunmatik else 16
		var w := yazi.get_string_size(tr(t2), HORIZONTAL_ALIGNMENT_LEFT, -1, tb).x + 20.0
		_panel(Rect2(sp.x - w * 0.5, sp.y - tb - 4, w, tb + 12))
		_yaz(t2, Vector2(sp.x - w * 0.5, sp.y), tb, P.KUM, HORIZONTAL_ALIGNMENT_CENTER, w)
	_uyari_ciz()
	# bildirimler
	var yb := 26 if dokunmatik else 18          # telefonda 18 okunmuyor; altta düğmeler var, yazı üstte durur
	for i in _bildirim.size():
		var b2: Dictionary = _bildirim[i]
		var a2: float = clampf((3.2 - b2["t"]) / 0.5, 0.0, 1.0)
		_yaz(b2["m"], Vector2(0, 178.0 + i * 34 if dokunmatik else ek.y - 150 - (_bildirim.size() - 1 - i) * 26), yb, Color(b2["renk"], a2), HORIZONTAL_ALIGNMENT_CENTER, ek.x)

## Vuruşun geldiği yön oyuncunun çevresinde bir yay; can azken eldeki sargı hatırlatılır.
func _uyari_ciz() -> void:
	for v: Dictionary in _vuruslar:
		var o = dunya.oyuncular[v["o"] - 1]
		if o.ayakta():
			var a: float = ((v["k"] as Vector2) - o.p).angle()
			draw_arc(_ekran(o.p), 58.0, a - 0.5, a + 0.5, 14, Color(P.ALARM, 0.9 - v["t"]), 7.0, true)
	for o in dunya.oyuncular:
		if not o.ayakta() or o.sargi_n <= 0 or o.sargi_sure > 0.0 or o.can > o.can_max * 0.4:
			continue
		var m := "Canın az: Q ile sargı kullan" if o.no == 1 else "Canın az: PgDn ile sargı kullan"
		var boy := 26 if dokunmatik else 18
		var g := yazi.get_string_size(tr(m), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 28.0
		var sp := _ekran(o.p) + Vector2(0, 74 + boy)
		var sag := size.x - (480.0 if dokunmatik and sp.y > size.y - 380.0 else 20.0)      # düğmelerin altına girmesin
		sp.x = clampf(sp.x, (280.0 if dokunmatik else 20.0) + g * 0.5, sag - g * 0.5)
		_panel(Rect2(sp.x - g * 0.5, sp.y - boy - 4, g, boy + 16))
		_yaz(m, Vector2(sp.x - g * 0.5, sp.y), boy, Color(P.FENER, 0.85 + 0.15 * sin(_zaman * 7.0)), HORIZONTAL_ALIGNMENT_CENTER, g)

## Pil eksikse en yakın açılmamış pil dolabı ya da yerdeki pil; yoksa (-1, -1).
static func pil_hedefi(d, m: Vector2) -> Vector2:
	var sonuc := Vector2(-1, -1)
	if d.faz != "yol" or d.pil >= S.PIL_GEREK:
		return sonuc
	var en_d := INF
	for i in d.harita.pil_kaplar:
		var kap: Dictionary = d.kaplar[i]
		if kap["acik"]:
			continue
		var kp: Vector2 = d.harita.merkez(kap["p"])
		if kp.distance_to(m) < en_d:
			en_d = kp.distance_to(m)
			sonuc = kp
	var yg = d.yagmaci() if d.yagma_acildi else null
	if yg != null and yg.p.distance_to(m) < en_d:
		en_d = yg.p.distance_to(m)
		sonuc = yg.p
	for y in d.yerler:
		if y["tur"] == "pil" and (y["p"] as Vector2).distance_to(m) < en_d:
			en_d = (y["p"] as Vector2).distance_to(m)
			sonuc = y["p"]
	return sonuc

func _oyuncu_paneli(o, p: Vector2) -> void:
	var renk: Color = P.KUM if o.no == 1 else P.BUZ
	_panel(Rect2(p, Vector2(384, 96)))
	draw_circle(p + Vector2(18, 20), 6.0, renk)
	var durum := ""
	if o.olu:
		durum = "düştü"
	elif o.dustu:
		durum = "YERDE  %d sn" % int(ceil(o.kanama))
	elif o.bindi:
		durum = "helikopterde"
	_yaz(("%d. oyuncu" % o.no) if kisi > 1 else "Sen", p + Vector2(32, 26), 16, renk)
	if durum != "":
		_yaz(durum, p + Vector2(130, 26), 16, P.ALARM if o.dustu else P.SOLUK)
	# can
	var oran: float = clampf(o.can / o.can_max, 0.0, 1.0)
	draw_rect(Rect2(p + Vector2(14, 36), Vector2(180, 10)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(p + Vector2(14, 36), Vector2(180 * oran, 10)), P.ALARM if oran < 0.3 else renk)
	_yaz("%d" % int(ceil(o.can)), p + Vector2(200, 47), 14, P.SOLUK)
	# vücut ısısı (kar tanesi + çubuk)
	var isi_oran: float = clampf(o.isi / S.ISI_MAX, 0.0, 1.0)
	var isi_renk: Color = P.ALARM if o.isi <= 0.0 else (P.AYAZ if o.isi < S.ISI_SOGUK else P.FENER.lerp(P.AYAZ, 1.0 - isi_oran))
	draw_rect(Rect2(p + Vector2(14, 56), Vector2(180, 5)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(p + Vector2(14, 56), Vector2(180 * isi_oran, 5)), isi_renk)
	if o.ayakta() and o.isi < S.ISI_SOGUK:
		_yaz("ÜŞÜYOR" if o.isi > 0.0 else "DONUYOR", p + Vector2(130, 26), 14, isi_renk)
	# dayanıklılık
	var dmax: float = dunya.dayan_max(o)
	draw_rect(Rect2(p + Vector2(14, 50), Vector2(180 * clampf(o.dayan / dmax, 0.0, 1.0), 3)), Color(P.SOLUK, 0.7))
	# silah ve mermi
	var sil: Dictionary = S.SILAHLAR[o.silah]
	_yaz(sil["ad"], p + Vector2(14, 78), 18, P.KUM)
	if o.silah > 0:
		var mm := "%d / %d" % [o.sarjor[o.silah], o.yedek[sil["mermi"]]]
		_yaz(mm, p + Vector2(120, 80), 22, P.ALARM if o.sarjor[o.silah] == 0 else P.KUM)
		if o.doldurma > 0.0:
			_yaz("dolduruluyor", p + Vector2(120, 92), 12, P.SOLUK)
	else:
		_yaz("sessiz", p + Vector2(120, 78), 14, P.SOLUK)
	# yuvalar
	for i in S.SILAHLAR.size():
		var q := p + Vector2(236 + (i % 3) * 40, 12 + (i / 3) * 22)
		var var_mi: bool = o.silahlar[i]
		draw_rect(Rect2(q, Vector2(36, 18)), Color(1, 1, 1, 0.06) if var_mi else Color(0, 0, 0, 0.3))
		if i == o.silah:
			draw_rect(Rect2(q, Vector2(36, 18)), renk, false, 1.5)
		_yaz(str(i + 1), q + Vector2(4, 14), 12, P.KUM if var_mi else Color(P.SOLUK, 0.35))
		if var_mi:
			draw_line(q + Vector2(14, 9), q + Vector2(14 + [8, 12, 16, 18, 14][i], 9), P.SOLUK, 2.0)
	_yaz("Çalar saat %d" % o.saat_n if dokunmatik else "Çalar saat %d  (%s)" % [o.saat_n, "G" if o.no == 1 else "Home"], p + Vector2(206, 67), 12, P.FENER if o.saat_n > 0 else Color(P.SOLUK, 0.5))
	var esya := "Sargı %d  ·  Tahta %d  ·  Parça %d" % [o.sargi_n, o.tahta, o.parca] if dokunmatik else "Sargı %d (%s)  ·  Tahta %d  ·  Parça %d" % [o.sargi_n, "Q" if o.no == 1 else "PgDn", o.tahta, o.parca]
	var ex := 198 if dokunmatik else 206
	var eb := 11 if dokunmatik else 12
	while eb > 9 and yazi.get_string_size(tr(esya), HORIZONTAL_ALIGNMENT_LEFT, -1, eb).x > 378 - ex:   # İngilizcesi uzun: panelden taşmasın
		eb -= 1
	_yaz(esya, p + Vector2(ex, 80), eb, P.SOLUK)

func _kenar_oku(sp: Vector2, renk: Color, boy: float) -> void:
	var ek := size
	var ic := Rect2(Vector2(40, 70), ek - Vector2(80, 200))
	if ic.has_point(sp):
		return
	var orta := ek * 0.5
	var d := sp - orta
	var t := 1e9
	if d.x != 0.0:
		t = minf(t, absf((ic.size.x * 0.5) / d.x))
	if d.y != 0.0:
		var yari := ek.y * 0.5 - 205.0 if dokunmatik and d.y > 0.0 else ic.size.y * 0.5      # telefonda durum panelinin üstünde kalsın
		t = minf(t, absf(yari / d.y))
	var uc := orta + d * t
	_ok(uc, d.normalized(), renk, boy)

func _ok(uc: Vector2, yon: Vector2, renk: Color, boy: float) -> void:
	var y := yon.orthogonal()
	var pts := PackedVector2Array([uc + yon * boy, uc - yon * boy * 0.6 + y * boy * 0.8, uc - yon * boy * 0.2, uc - yon * boy * 0.6 - y * boy * 0.8])
	draw_colored_polygon(pts, Color(0, 0, 0, 0.5) if renk.a > 0.5 else Color(0, 0, 0, 0.2))
	var pts2 := PackedVector2Array()
	for q in pts:
		pts2.append(uc + (q - uc) * 0.8)
	draw_colored_polygon(pts2, renk)
