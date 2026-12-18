extends SceneTree
## Çalıştırma: godot --headless --path . --script res://tests/test_cekirdek.gd

const S = preload("res://scripts/sim/sabit.gd")
const Harita = preload("res://scripts/sim/harita.gd")
const Dunya = preload("res://scripts/sim/dunya.gd")
const Komut = preload("res://scripts/sim/komut.gd")

var gecti := 0
var kaldi := 0

func bekle(kosul: bool, ad: String, ek := "") -> void:
	if kosul:
		gecti += 1
	else:
		kaldi += 1
		print("KALDI: ", ad, " ", ek)

func _init() -> void:
	_harita_testleri()
	_silah_testleri()
	_barikat_testi()
	_kaldirma_testi()
	_final_testi()
	_esya_testi()
	_hiz_testi()
	print("SONUC: %d gecti, %d kaldi" % [gecti, kaldi])
	quit()

func _ulasilan(h: Harita, bas: Vector2i) -> PackedByteArray:
	var gor := PackedByteArray()
	gor.resize(S.W * S.H)
	var q := [bas]
	gor[bas.y * S.W + bas.x] = 1
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= S.W or n.y >= S.H:
				continue
			if gor[n.y * S.W + n.x] == 1 or S.kati(h.t(n.x, n.y)):
				continue
			gor[n.y * S.W + n.x] = 1
			q.append(n)
	return gor

func _harita_testleri() -> void:
	var sorunlu := 0
	var kap_ulasilmaz := 0
	for tohum in range(1, 41):
		var h := Harita.new(tohum)
		var b := Vector2i(int(h.baslangic.x / S.T), int(h.baslangic.y / S.T))
		if S.kati(h.t(b.x, b.y)):
			sorunlu += 1
			continue
		var gor := _ulasilan(h, b)
		var tp := Vector2i(int(h.tahliye.x / S.T), int(h.tahliye.y / S.T))
		var tl := Vector2i(int(h.telsiz.x / S.T), int(h.telsiz.y / S.T))
		if gor[tp.y * S.W + tp.x] != 1 or gor[tl.y * S.W + tl.x] != 1:
			sorunlu += 1
		for k in h.kaplar:
			var c: Vector2i = k["p"]
			if gor[c.y * S.W + c.x] != 1:
				kap_ulasilmaz += 1
		if tohum == 1:
			var guvenli := 0
			for bb in h.binalar:
				if bb["guvenli"] and bb["tezgah"] != Vector2i(-1, -1):
					guvenli += 1
			bekle(guvenli == 2, "iki guvenli ev tezgahli", str(guvenli))
			bekle(h.binalar.size() >= 12, "yeterli bina", str(h.binalar.size()))
			bekle(h.kaplar.size() >= 30, "yeterli kap", str(h.kaplar.size()))
			bekle(h.zombiler.size() >= 40, "zombi yerlesimi", str(h.zombiler.size()))
			bekle(h.baslangic.distance_to(h.tahliye) > 1800.0, "tahliye uzakta", str(h.baslangic.distance_to(h.tahliye)))
			var silah := 0
			for k in h.kaplar:
				for e in k["esya"]:
					if e["tur"] == "silah":
						silah += 1
			bekle(silah == 2, "pompali ve tufek haritada", str(silah))
		var piller := 0
		for k in h.kaplar:
			for e in k["esya"]:
				if e["tur"] == "pil":
					piller += 1
		if piller != S.PIL_GEREK or h.pil_kaplar.size() != S.PIL_GEREK:
			sorunlu += 1
	bekle(sorunlu == 0, "40 tohumda baslangic->tahliye ulasilir", str(sorunlu))
	bekle(kap_ulasilmaz == 0, "butun kaplara ulasilir", str(kap_ulasilmaz))
	var a := Harita.new(7)
	var b2 := Harita.new(7)
	bekle(a.tiles == b2.tiles, "ayni tohum ayni sehir")
	bekle(a.tiles != Harita.new(8).tiles, "farkli tohum farkli sehir")

func _bos_dunya(kisi := 1) -> Dunya:
	var d := Dunya.new(3, kisi)
	d.zombiler.clear()
	d.yerler.clear()
	d.suru_sayac = 9999.0
	d._nufus_sayac = 9999.0
	return d

func _acik_yer(d: Dunya) -> Vector2:
	# başlangıç noktası sokakta; yanında 8 karo açık bir yön bul
	return d.oyuncular[0].p

func _komut(nisan: Vector2, ates_bas := false) -> Komut:
	var k := Komut.new()
	k.nisan = nisan
	k.ates_bas = ates_bas
	k.ates = ates_bas
	return k

func _acik_yon(d: Dunya, p: Vector2) -> Vector2:
	for a in 16:
		var y := Vector2.from_angle(a * TAU / 16.0)
		if d.gorus(p, p + y * 160.0):
			return y
	return Vector2.RIGHT

func _silah_testleri() -> void:
	var d := _bos_dunya()
	var o = d.oyuncular[0]
	var y := _acik_yon(d, o.p)
	var z = d._zombi_ekle(o.p + y * 120.0, 0, 0)
	var vurus := 0
	for i in 40:
		d.adim(1.0 / 60.0, [_komut(y, i % 14 == 0)])
		if i % 14 == 0:
			vurus += 1
		if not d.zombiler.has(z):
			break
	bekle(not d.zombiler.has(z), "tabanca yuruyeni oldurur", "can %.1f" % z.can)
	bekle(o.oldurme == 1 and o.isabet >= 2, "isabet ve oldurme sayilir", "%d %d" % [o.oldurme, o.isabet])
	bekle(o.sarjor[1] < 12, "mermi harcandi")
	# gürültü uzaktaki zombiyi çeker
	var uzak = d._zombi_ekle(o.p + y.rotated(PI) * 500.0, 0, 0)
	o.bekleme = 0.0
	o.sarjor[1] = 5
	d.adim(1.0 / 60.0, [_komut(y, true)])
	d.adim(1.0 / 60.0, [_komut(y, false)])
	bekle(uzak.durum >= 1, "silah sesi zombiyi ceker", str(uzak.durum))
	# levye sessiz
	var d2 := _bos_dunya()
	var o2 = d2.oyuncular[0]
	o2.silah = 0
	var y2 := _acik_yon(d2, o2.p)
	var yakin = d2._zombi_ekle(o2.p + y2 * 30.0, 0, 0)
	var uzak2 = d2._zombi_ekle(o2.p + y2.rotated(PI) * 400.0, 0, 0)
	for i in 120:
		d2.adim(1.0 / 60.0, [_komut(y2, i % 30 == 0)])
	bekle(not d2.zombiler.has(yakin), "levye oldurur")
	bekle(uzak2.durum == 0, "levye sessiz", str(uzak2.durum))
	# pompalı çok saçma, yakında tek atış
	var d3 := _bos_dunya()
	var o3 = d3.oyuncular[0]
	o3.silahlar[2] = true
	o3.silah = 2
	o3.sarjor[2] = 6
	var y3 := _acik_yon(d3, o3.p)
	var z3 = d3._zombi_ekle(o3.p + y3 * 70.0, 0, 0)
	d3.adim(1.0 / 60.0, [_komut(y3, true)])
	bekle(not d3.zombiler.has(z3), "pompali yakinda tek atista", "can %.1f" % z3.can)
	# doldurma
	o3.sarjor[2] = 2
	o3.yedek["fisek"] = 10
	var kd := Komut.new()
	kd.doldur = true
	d3.adim(1.0 / 60.0, [kd])
	for i in 200:
		d3.adim(1.0 / 60.0, [Komut.new()])
	bekle(o3.sarjor[2] == 6 and o3.yedek["fisek"] == 6, "pompali fisek fisek dolar", "%d %d" % [o3.sarjor[2], o3.yedek["fisek"]])

func _barikat_testi() -> void:
	var d := _bos_dunya()
	# bir kapı bul, oyuncuyu kapının dışına koy
	var kapi := Vector2i(-1, -1)
	for yy in S.H:
		for xx in S.W:
			if d.harita.t(xx, yy) == S.KAPI and d.harita.t(xx - 1, yy) == S.DUVAR and d.harita.t(xx + 1, yy) == S.DUVAR and not S.kati(d.harita.t(xx, yy + 1)) and not S.kati(d.harita.t(xx, yy - 1)):
				kapi = Vector2i(xx, yy)
				break
		if kapi.x >= 0:
			break
	if kapi.x < 0:
		bekle(false, "test icin kapi bulunamadi")
		return
	var o = d.oyuncular[0]
	var kp: Vector2 = d.harita.merkez(kapi)
	var dis := kp + Vector2(0, S.T)
	var ic := kp - Vector2(0, S.T)
	o.p = dis
	o.tahta = 1
	var k := Komut.new()
	k.etkilesim = true
	var h: Dictionary = d.etkilesim_hedefi(o)
	bekle(h.get("tur", "") == "barikat", "kapi yaninda barikat secenegi", str(h.get("tur", "")))
	for i in 90:
		d.adim(1.0 / 60.0, [k])
	bekle(d.barikatlar.has(kapi.y * S.W + kapi.x), "barikat kuruldu")
	bekle(o.tahta == 0, "tahta harcandi")
	bekle(d.kati_hucre(kapi.x, kapi.y), "barikat gecilmez")
	# iri zombi barikatı kırar
	o.p = d.harita.baslangic
	var z = d._zombi_ekle(dis + (dis - kp).normalized() * 6.0, 2, 1)
	z.hedef = ic + (ic - kp) * 2.0
	for i in 900:
		d.adim(1.0 / 60.0, [Komut.new()])
		if not d.barikatlar.has(kapi.y * S.W + kapi.x):
			break
	bekle(not d.barikatlar.has(kapi.y * S.W + kapi.x), "iri zombi barikati kirar")

func _kaldirma_testi() -> void:
	var d := _bos_dunya(2)
	var a = d.oyuncular[0]
	var b = d.oyuncular[1]
	d.hasar_al(b, 200.0, b.p + Vector2(10, 0))
	bekle(b.dustu and not b.olu, "iki kiside yere duser")
	var k := Komut.new()
	k.etkilesim = true
	a.p = b.p + Vector2(20, 0)
	for i in int(S.KALDIRMA_SURE * 60) + 10:
		d.adim(1.0 / 60.0, [k, Komut.new()])
	bekle(not b.dustu and b.can > 0, "arkadas kaldirir")
	d.hasar_al(b, 200.0, b.p)
	for i in int(S.DUSME_SURE * 60) + 10:
		d.adim(1.0 / 60.0, [Komut.new(), Komut.new()])
	bekle(b.olu, "kaldirilmazsa olur")
	bekle(d.faz != "bitti", "biri ayaktaysa oyun surer")
	d.hasar_al(a, 300.0, a.p)
	d.adim(1.0 / 60.0, [Komut.new(), Komut.new()])
	bekle(d.faz == "bitti" and d.sonuc == "oldu", "herkes duserse biter")

func _final_testi() -> void:
	var d := _bos_dunya()
	var o = d.oyuncular[0]
	o.p = d.harita.telsiz + Vector2(10, 0)
	var k := Komut.new()
	k.etkilesim = true
	for i in 80:
		d.adim(1.0 / 60.0, [k])
	bekle(d.faz == "yol", "pilsiz telsiz calismaz", d.faz)
	d.yerler.append({"p": o.p, "tur": "pil", "n": 3})
	for i in 80:
		d.adim(1.0 / 60.0, [k])
	bekle(d.faz == "final", "telsiz finali baslatir", d.faz)
	o.can = 1e9
	o.can_max = 1e9
	d.final_sure = 0.5
	for i in 60:
		d.adim(1.0 / 60.0, [Komut.new()])
	bekle(d.faz == "inis", "sure bitince helikopter iner", d.faz)
	o.p = d.harita.tahliye
	for i in int(S.BINIS_SURE * 60) + 10:
		d.adim(1.0 / 60.0, [Komut.new()])
	bekle(d.faz == "bitti" and d.sonuc == "kurtuldu", "pistte binilir", d.sonuc)

func _esya_testi() -> void:
	var d := _bos_dunya()
	var o = d.oyuncular[0]
	d.yerler.append({"p": o.p, "tur": "silah", "n": 3})
	d.yerler.append({"p": o.p, "tur": "tabanca", "n": 10})
	var once: int = o.yedek["tabanca"]
	d.adim(1.0 / 60.0, [Komut.new()])
	bekle(o.silahlar[3] and o.silah == 3 and o.sarjor[3] == 30, "tufek alinir ve secilir")
	bekle(o.yedek["tabanca"] == once + 10, "mermi eklenir", str(o.yedek["tabanca"]))
	o.parca = 3
	bekle(d.gelistir(1, "sarjor") and d.sarjor_boy(o, 1) == 18, "gelistirme sarjor buyutur")
	bekle(not d.gelistir(1, "can"), "parca yetmezse gelismez")
	# kap aranınca eşya dökülür
	var k0: Dictionary = d.kaplar[0]
	o.p = d.harita.merkez(k0["p"]) + Vector2(0, 0)
	var n0 := d.yerler.size()
	var k := Komut.new()
	k.etkilesim = true
	for i in 60:
		d.adim(1.0 / 60.0, [k])
	bekle(k0["acik"], "kap acilir")

func _hiz_testi() -> void:
	var d := Dunya.new(11, 2)
	var t0 := Time.get_ticks_usec()
	var ks := []
	for i in 600:
		var a := Komut.new()
		a.hareket = Vector2(1, -0.3)
		a.nisan = Vector2.RIGHT
		a.ates = i % 20 == 0
		a.ates_bas = a.ates
		ks = [a, Komut.new()]
		d.adim(1.0 / 60.0, ks)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / 600.0
	print("  ortalama adim: %.2f ms, zombi %d" % [ms, d.zombiler.size()])
	bekle(ms < 6.0, "adim 6 ms altinda", "%.2f" % ms)
