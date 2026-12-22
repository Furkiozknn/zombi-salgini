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
var _zaman := 0.0
var dokunmatik := false           # ekran tuşları açık
var nisangah := Vector2(-1, -1)
var _kar: Array = []             # ekran uzayında kar taneleri [konum, hız, boy]
var _tipi_g := 0.0               # tipi yoğunluğu (yumuşak geçiş)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func bildir(m: String, renk := P.KUM) -> void:
	_bildirim.append({"m": m, "t": 0.0, "renk": renk})
	if _bildirim.size() > 4:
		_bildirim.remove_at(0)

func olay(e: Dictionary) -> void:
	match e["t"]:
		"suru_uyari":
			_suru_t = S.SURU_UYARI + 2.0
			_suru_yon = e["yon"]
		"hasar":
			_hasar[e["o"] - 1] = 1.0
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
	var i2 := 0
	while i2 < _bildirim.size():
		_bildirim[i2]["t"] += delta
		if _bildirim[i2]["t"] > 3.2:
			_bildirim.remove_at(i2)
		else:
			i2 += 1
	queue_redraw()

func _kar_adim(delta: float) -> void:
	if _kar.is_empty():
		for i in 260:
			_kar.append([Vector2(randf() * 1920.0, randf() * 1080.0), randf_range(0.6, 1.4), randf_range(1.0, 2.6)])
	var hedef := 0.0
	if dunya != null:
		hedef = 1.0 if dunya.tipi > 0.0 else 0.0
	_tipi_g = move_toward(_tipi_g, hedef, delta * 0.4)
	var ruzgar := Vector2(-40.0 - 520.0 * _tipi_g, 55.0 + 140.0 * _tipi_g)
	var ek := size
	for k in _kar:
		k[0] += ruzgar * k[1] * delta
		if k[0].y > ek.y + 4.0:
			k[0] = Vector2(randf() * (ek.x + 400.0), -4.0)
		if k[0].x < -4.0:
			k[0] = Vector2(ek.x + randf() * 40.0, randf() * ek.y)

func _ekran(p: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * p

func _yaz(m: String, p: Vector2, boy: int, renk: Color, hiza := HORIZONTAL_ALIGNMENT_LEFT, gen := -1.0) -> void:
	m = tr(m)
	draw_string_outline(yazi, p, m, hiza, gen, boy, 4, Color(0, 0, 0, 0.6))
	draw_string(yazi, p, m, hiza, gen, boy, renk)

func _panel(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.3))
	draw_rect(r, P.PANEL)
	draw_rect(r, Color(P.PANEL_KENAR, 0.6), false, 1.0)

func _draw() -> void:
	if dunya == null:
		return
	var ek := size
	# kar: hafif sürekli, tipide yoğun ve beyaz perde
	if _tipi_g > 0.01:
		draw_rect(Rect2(Vector2.ZERO, ek), Color(P.AYAZ, 0.18 * _tipi_g))
	var gorunen := int(70 + 190 * _tipi_g)
	var kar := Kayit.new()              # taneler tek çizimde
	for i in mini(gorunen, _kar.size()):
		var k: Array = _kar[i]
		kar.draw_circle(k[0], k[2] * (1.0 + _tipi_g * 0.5), Color(1, 1, 1, 0.35 + 0.35 * _tipi_g))
	kar.bas(self)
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
		if dokunmatik:              # ekran tuşlarının arasında, okunacak boyda
			draw_set_transform(Vector2(ek.x * 0.5 - 430.0, ek.y - 172.0), 0.0, Vector2(1.7, 1.7))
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
	_kenar_oku(_ekran(hedef), P.FENER if dunya.faz != "yol" else P.KUM, 14.0)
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
		var w := yazi.get_string_size(tr(t2), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0
		_panel(Rect2(sp.x - w * 0.5, sp.y - 20, w, 28))
		_yaz(t2, Vector2(sp.x - w * 0.5, sp.y), 16, P.KUM, HORIZONTAL_ALIGNMENT_CENTER, w)
	# nişangâh
	if nisangah.x >= 0.0 and dunya.oyuncular[0].ayakta():
		var o0 = dunya.oyuncular[0]
		var acik: float = 8.0 + (S.SILAHLAR[o0.silah]["dagilim"] + o0.bloom) * 60.0
		for k in 4:
			var y := Vector2.from_angle(k * PI * 0.5 + PI * 0.25)
			draw_line(nisangah + y * acik, nisangah + y * (acik + 7.0), Color(0, 0, 0, 0.6), 4.0)
			draw_line(nisangah + y * acik, nisangah + y * (acik + 7.0), P.KUM, 2.0)
		draw_circle(nisangah, 1.6, P.KUM)
	# bildirimler
	for i in _bildirim.size():
		var b2: Dictionary = _bildirim[i]
		var a2: float = clampf((3.2 - b2["t"]) / 0.5, 0.0, 1.0)
		_yaz(b2["m"], Vector2(0, ek.y - (195 if dokunmatik else 150) - (_bildirim.size() - 1 - i) * 26), 18, Color(b2["renk"], a2), HORIZONTAL_ALIGNMENT_CENTER, ek.x)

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
	var esya := "Sargı %d  ·  Tahta %d  ·  Parça %d" % [o.sargi_n, o.tahta, o.parca]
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
		t = minf(t, absf((ic.size.y * 0.5) / d.y))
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
