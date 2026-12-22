extends RefCounted
## Oyuncu botu: Dunya durumunu okuyup Komut üretir (profil ölçümleri ve otomatik ekran turu için).
## Ayarlar oyuncu tipini taklit eder: nişan hatası, tepki, yağma isteği, gürültü sakınma, sargı eşiği.

const S = preload("res://scripts/sim/sabit.gd")
const Komut = preload("res://scripts/sim/komut.gd")

var no := 1
var ayar := {"nisan_hata": 0.08, "tepki": 0.25, "yagma": 0.6, "sessiz": 0.3, "sargi_esik": 0.45, "kos": 0.5,
	"menzil": 430.0, "barikat": 0.3, "tezgah": true, "kaldir": true, "dikkat": 1.0}
var hedef := Vector2.ZERO
var hedef_tur := ""
var _yol := PackedInt32Array()
var _yol_hedef := Vector2i(-99, -99)
var _yol_sayac := 0.0
var _hedef_sayac := 0.0
var _tepki := 0.0
var _kilit = null
var _rng := RandomNumberGenerator.new()
var _onceki_ates := false
var _onceki_etk := false
var _takili := 0.0
var _son_p := Vector2.ZERO
var _yan := 1.0
var gecen_kaplar := {}
var gecen_tezgah := {}
var _ilerleme_t := 0.0
var _ilerleme_d := INF

func _init(n: int, tohum: int, a := {}) -> void:
	no = n
	_rng.seed = tohum * 31 + n
	for k in a:
		ayar[k] = a[k]

func komut(d, dt: float) -> Komut:
	var k := Komut.new()
	var o = d.oyuncular[no - 1]
	if not o.ayakta():
		return k
	# arkadaş yerdeyse kaldır
	if ayar["kaldir"]:
		for b in d.oyuncular:
			if b != o and b.dustu:
				hedef = b.p
				hedef_tur = "kaldir"
	_hedef_sayac -= dt
	if _hedef_sayac <= 0.0 or hedef_tur == "":
		_hedef_sayac = 1.0
		_hedef_sec(d, o)
	# tehdit
	var tehdit = null
	var td := INF
	var kovalayan := 0
	for z in d.zombiler:
		if z.donuk:
			continue
		var dd: float = z.p.distance_to(o.p)
		if z.durum == 2 and dd < 360.0:
			kovalayan += 1
		if dd < td and dd < ayar["menzil"] * ayar["dikkat"] and (dd < 90.0 or d.gorus(o.p, z.p)):
			td = dd
			tehdit = z
	# hedefe yaklaşamıyorsa bırak
	var hd: float = o.p.distance_to(hedef)
	if hd < _ilerleme_d - 24.0:
		_ilerleme_d = hd
		_ilerleme_t = 0.0
	else:
		_ilerleme_t += dt
	if _ilerleme_t > 6.0 and not hedef_tur in ["pist", "kaldir", "isin", "yagmaci"]:
		if hedef_tur.begins_with("kap"):
			gecen_kaplar[int(hedef_tur.substr(3))] = true
		elif hedef_tur == "tezgah":
			gecen_tezgah[hedef] = true
		_ilerleme_t = 0.0
		_ilerleme_d = INF
		_hedef_sec(d, o)
	# hareket
	var git := _yol_yon(d, o, hedef, dt)
	if tehdit != null and td < 80.0 and o.silah != 0:
		# çok yakın: geri çekil, yana kay
		git = ((o.p - tehdit.p).normalized() + (o.p - tehdit.p).orthogonal().normalized() * _yan * 0.6).normalized()
	k.hareket = git
	k.kos = (kovalayan >= 3 and ayar["kos"] > 0.5) or (tehdit != null and td < 80.0 and ayar["kos"] > 0.2) or hedef_tur == "kaldir"
	# nişan ve ateş
	_tepki -= dt
	if tehdit != null:
		if _kilit == null:
			_tepki = ayar["tepki"]       # tepki süresi yalnız yeni bir tehdit belirdiğinde
		_kilit = tehdit
		var nis: Vector2 = (tehdit.p + tehdit.itme * 0.05 - o.p).normalized().rotated(_rng.randf_range(-1, 1) * ayar["nisan_hata"])
		k.nisan = nis
		var mermi_var: bool = o.silah > 0 and (o.sarjor[o.silah] > 0 or o.yedek[S.SILAHLAR[o.silah]["mermi"]] > 0)
		# silah seçimi: yakın ve tekse levye (sessiz), kalabalıksa pompalı, uzaksa tüfek
		var istenen: int = o.silah
		if td < 60.0 and kovalayan <= 1 and _rng.randf() < ayar["sessiz"] * 0.2:
			istenen = 0
		elif kovalayan >= 4 and o.silahlar[2] and _mermi(o, 2) > 0 and td < 220.0:
			istenen = 2
		elif o.silahlar[S.YAY] and _mermi(o, S.YAY) > 0 and td > 130.0 and kovalayan <= 1:
			istenen = S.YAY
		elif o.silahlar[3] and _mermi(o, 3) > 0 and td > 160.0:
			istenen = 3
		elif o.silah == 0 or not mermi_var:
			istenen = 0
			for s in [1, 3, 2, 4]:
				if o.silahlar[s] and _mermi(o, s) > 0:
					istenen = s
					break
		if istenen != o.silah:
			k.silah = istenen
		if _tepki <= 0.0:
			var oto: bool = S.SILAHLAR[o.silah]["otomatik"]
			var menzil: float = S.SILAHLAR[o.silah]["menzil"] if o.silah > 0 else 56.0
			if td < menzil:
				if oto:
					k.ates = true
					k.ates_bas = not _onceki_ates
				else:
					k.ates_bas = not _onceki_ates
					k.ates = k.ates_bas
	else:
		_kilit = null
		if git.length() > 0.1:
			k.nisan = git
		if o.silah > 0 and o.sarjor[o.silah] < S.SILAHLAR[o.silah]["sarjor"] * 0.6 and o.doldurma <= 0.0:
			k.doldur = true
	# kalabalık kovalıyorsa çalar saati arkaya at
	if o.saat_n > 0 and kovalayan >= 4 and d.saatler.is_empty() and _rng.randf() < 0.05 * ayar["dikkat"]:
		k.firlat = true
	_onceki_ates = k.ates_bas or (k.ates and S.SILAHLAR[o.silah]["otomatik"])
	# sargı
	if o.can < o.can_max * ayar["sargi_esik"] and o.sargi_n > 0 and (tehdit == null or td > 160.0):
		k.sargi = true
	# etkileşim
	var h: Dictionary = d.etkilesim_hedefi(o)
	if not h.is_empty():
		var ist := false
		match h["tur"]:
			"ara": ist = tehdit == null or td > 140.0
			"kaldir": ist = true
			"telsiz": ist = d.final_tahmini() <= ayar.get("bekle", 85.0)
			"tezgah": ist = ayar["tezgah"] and o.parca >= S.GELISTIRME_FIYAT
			"yak": ist = o.isi < 75.0 and not d.yanan_ates_yakin(o.p)
			"barikat": ist = _rng.randf() < ayar["barikat"] * 0.05
		if ist:
			k.etkilesim = true
			k.etkilesim_bas = not _onceki_etk
			if h["tur"] in ["ara", "kaldir", "telsiz", "yak"]:
				k.hareket = Vector2.ZERO
	_onceki_etk = k.etkilesim
	# takılma: yerinde sayıyorsa yan değiştir
	if o.p.distance_to(_son_p) < 0.5 and k.hareket.length() > 0.1:
		_takili += dt
		if _takili > 1.0:
			_takili = 0.0
			_yan = -_yan
			_yol_sayac = 0.0
			k.hareket = k.hareket.rotated(_yan * 1.2)
	else:
		_takili = 0.0
	_son_p = o.p
	return k

func _mermi(o, s: int) -> int:
	return o.sarjor[s] + o.yedek[S.SILAHLAR[s]["mermi"]]

func _hedef_sec(d, o) -> void:
	var eski := hedef
	_hedef_sec_ic(d, o)
	if hedef.distance_to(eski) > 1.0:
		_ilerleme_t = 0.0
		_ilerleme_d = INF

func _hedef_sec_ic(d, o) -> void:
	if hedef_tur == "kaldir":
		var hala := false
		for b in d.oyuncular:
			if b != o and b.dustu:
				hala = true
		if hala:
			return
	if d.faz == "inis":
		hedef = d.harita.tahliye
		hedef_tur = "pist"
		return
	if d.faz == "final":
		hedef = d.harita.tahliye + Vector2(0, 40)
		hedef_tur = "pist"
		return
	# soğuk: yanan ateşe git, yoksa tahtayla sönük olanı yak; ısınana dek bekle
	var esik: float = 40.0 * ayar.get("isi", 1.0)
	if d.tipi > 0.0 or d.tipi_uyari_verildi:
		esik = 101.0
	if hedef_tur in ["isin", "ates"] and (o.isi < 92.0 or d.tipi > 0.0) and (d.yanan_ates_yakin(o.p) or hedef_tur == "ates"):
		if hedef_tur == "ates" and d.yanan_ates_yakin(o.p):
			hedef_tur = "isin"
		return
	if o.isi < esik:
		var ya: Vector2 = d.en_yakin_ates(o.p, true)
		if ya.x >= 0.0 and ya.distance_to(o.p) < 1100.0:
			hedef = ya
			hedef_tur = "isin"
			return
		if o.tahta > 0:
			var sa: Vector2 = d.en_yakin_ates(o.p, false)
			if sa.x >= 0.0 and sa.distance_to(o.p) < 1100.0:
				hedef = sa
				hedef_tur = "ates"
				return
	# tezgâh (parça yetiyorsa)
	if ayar["tezgah"] and o.parca >= S.GELISTIRME_FIYAT and o.gelis.size() < 4:
		for b in d.harita.binalar:
			if b["guvenli"] and b["tezgah"] != Vector2i(-1, -1):
				var tp: Vector2 = d.harita.merkez(b["tezgah"])
				if tp.distance_to(o.p) < 700.0 and not gecen_tezgah.has(tp):
					hedef = tp
					hedef_tur = "tezgah"
					return
	# ana hedef: pil eksikse en yakın pil dolabı (ya da yerdeki pil), yoksa telsiz
	var ana: Vector2 = d.harita.telsiz
	var ana_tur := "telsiz"
	if d.pil < S.PIL_GEREK:
		var pd := INF
		for i in d.harita.pil_kaplar:
			if d.kaplar[i]["acik"]:
				continue
			var kp0: Vector2 = d.harita.merkez(d.kaplar[i]["p"])
			if kp0.distance_to(o.p) < pd:
				pd = kp0.distance_to(o.p)
				ana = kp0
				ana_tur = "kap%d" % i
		var yg = d.yagmaci() if d.yagma_acildi else null
		if yg != null and yg.p.distance_to(o.p) < pd:
			pd = yg.p.distance_to(o.p)
			ana = yg.p
			ana_tur = "yagmaci"
		for y in d.yerler:
			if y["tur"] == "pil" and (y["p"] as Vector2).distance_to(o.p) < pd:
				pd = (y["p"] as Vector2).distance_to(o.p)
				ana = y["p"]
				ana_tur = "pil"
	# piller tamam ama şafak uzak: telsizin yakınındaki ateşte bekle, yolda yağmala
	if d.pil >= S.PIL_GEREK and d.final_tahmini() > ayar.get("bekle", 85.0):
		var ba: Vector2 = d.en_yakin_ates(d.harita.telsiz + (o.p - d.harita.telsiz).normalized() * 500.0, false)
		if ba.x >= 0.0:
			ana = ba
			ana_tur = "bekle"
	# yağma: cephane azsa ya da isteği yüksekse yakın kap
	var mermi := 0
	for s in [1, 2, 3]:
		if o.silahlar[s]:
			mermi += _mermi(o, s)
	var istek: float = ayar["yagma"] * (1.6 if mermi < 16 else 1.0)
	var en := -1
	var en_d := 380.0 + istek * 380.0
	for i in d.kaplar.size():
		var kap: Dictionary = d.kaplar[i]
		if kap["acik"] or gecen_kaplar.has(i):
			continue
		var kp: Vector2 = d.harita.merkez(kap["p"])
		var dd := kp.distance_to(o.p)
		# hedefe doğru olanları yeğle
		var sapma: float = kp.distance_to(ana) - o.p.distance_to(ana)
		dd += maxf(sapma, 0.0) * (1.2 - istek)
		if dd < en_d:
			en_d = dd
			en = i
	if en >= 0 and _rng.randf() < 0.35 + istek * 0.6:
		hedef = d.harita.merkez(d.kaplar[en]["p"])
		hedef_tur = "kap%d" % en
		return
	hedef = ana
	hedef_tur = ana_tur

func _yol_yon(d, o, h: Vector2, dt: float) -> Vector2:
	var hc: Vector2i = d.hucre(h)
	_yol_sayac -= dt
	if hc != _yol_hedef or _yol_sayac <= 0.0:
		_yol_hedef = hc
		_yol_sayac = 0.8
		_yol_hesapla(d, hc)
	if o.p.distance_to(h) < 20.0:
		if hedef_tur.begins_with("kap"):
			gecen_kaplar[int(hedef_tur.substr(3))] = true
		return Vector2.ZERO
	var c: Vector2i = d.hucre(o.p)
	if c.x < 0 or c.y < 0 or c.x >= S.W or c.y >= S.H:
		return (h - o.p).normalized()
	var d0 := _yol[c.y * S.W + c.x]
	if d0 <= 1:
		return (h - o.p).normalized()
	var en := d0
	var hedef_c := c
	for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var nx: int = c.x + n.x
		var ny: int = c.y + n.y
		if nx < 0 or ny < 0 or nx >= S.W or ny >= S.H:
			continue
		var dn := _yol[ny * S.W + nx]
		if dn < 0 or dn >= en:
			continue
		if n.x != 0 and n.y != 0 and (d.kati_hucre(c.x + n.x, c.y) or d.kati_hucre(c.x, c.y + n.y)):
			continue
		en = dn
		hedef_c = Vector2i(nx, ny)
	if hedef_c == c:
		return (h - o.p).normalized()
	return (d.harita.merkez(hedef_c) - o.p).normalized()

func _yol_hesapla(d, hc: Vector2i) -> void:
	_yol.resize(S.W * S.H)
	_yol.fill(-1)
	if hc.x < 0 or hc.y < 0 or hc.x >= S.W or hc.y >= S.H:
		return
	var q := PackedInt32Array([hc.y * S.W + hc.x])
	_yol[q[0]] = 0
	var bas := 0
	while bas < q.size():
		var i := q[bas]
		bas += 1
		var x := i % S.W
		var y := i / S.W
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + n.x
			var ny: int = y + n.y
			if nx < 0 or ny < 0 or nx >= S.W or ny >= S.H:
				continue
			var j := ny * S.W + nx
			if _yol[j] != -1 or d.kati_hucre(nx, ny):
				continue
			_yol[j] = _yol[i] + 1
			q.append(j)
