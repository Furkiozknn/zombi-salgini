extends RefCounted
## Tohumlu şehir üretimi: sokak ızgarası, girilebilir binalar, park, otopark, güvenli evler, tahliye pisti.

const S = preload("res://scripts/sim/sabit.gd")

var tiles := PackedByteArray()
var binalar: Array = []          # {r: Rect2i, guvenli: bool, tezgah: Vector2i}
var pil_kaplar: Array = []       # pil saklı dolapların indisleri (işaretli binalar)
var yagma_kap := -1              # pili yağmacının aldığı dolap (açınca boş çıkar)
var atesler: Array = []          # {p: Vector2, tur: "varil"|"soba", yanik: bool}
var kaplar: Array = []           # {p: Vector2i, esya: Array, acik: bool, bina: int}
var zombiler: Array = []         # {p: Vector2, tur: int}
var yerler: Array = []           # yerdeki eşya {p: Vector2, tur: String, n: int}
var lambalar: Array = []         # sokak lambası (piksel)
var baslangic := Vector2.ZERO
var tahliye := Vector2.ZERO
var telsiz := Vector2.ZERO
var bloklar: Array = []
var _rng := RandomNumberGenerator.new()

func _init(tohum: int) -> void:
	_rng.seed = tohum
	tiles.resize(S.W * S.H)
	tiles.fill(S.ASFALT)
	_uret()

func t(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= S.W or y >= S.H:
		return S.DUVAR
	return tiles[y * S.W + x]

func koy(x: int, y: int, v: int) -> void:
	if x >= 0 and y >= 0 and x < S.W and y < S.H:
		tiles[y * S.W + x] = v

func merkez(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * S.T, (c.y + 0.5) * S.T)

func bolge(p: Vector2) -> float:
	var top := baslangic.distance_to(tahliye)
	return clampf(p.distance_to(baslangic) / maxf(top, 1.0), 0.0, 1.0)

func _uret() -> void:
	# blok ızgarası
	var xs := []
	var x := 4
	while x + 14 <= S.W - 4:
		var bw := _rng.randi_range(14, 18)
		if x + bw > S.W - 4:
			bw = S.W - 4 - x
		if bw < 12:
			break
		xs.append([x, bw])
		x += bw + 5
	var ys := []
	var y := 4
	while y + 12 <= S.H - 4:
		var bh := _rng.randi_range(12, 15)
		if y + bh > S.H - 4:
			bh = S.H - 4 - y
		if bh < 11:
			break
		ys.append([y, bh])
		y += bh + 5
	# başlangıç sol alt, tahliye sağ üst (yön tohumla aynalanır)
	var ayna_x := _rng.randf() < 0.5
	var ayna_y := _rng.randf() < 0.5
	var bas_i := Vector2i(0, ys.size() - 1)
	var son_i := Vector2i(xs.size() - 1, 0)
	if ayna_x:
		bas_i.x = xs.size() - 1
		son_i.x = 0
	if ayna_y:
		bas_i.y = 0
		son_i.y = ys.size() - 1
	for j in ys.size():
		for i in xs.size():
			var r := Rect2i(xs[i][0], ys[j][0], xs[i][1], ys[j][1])
			bloklar.append(r)
			_kaldirim(r)
			var ic := r.grow(-1)
			if Vector2i(i, j) == son_i:
				_park(ic, true)
			elif Vector2i(i, j) == bas_i:
				_binalar(ic, true)
			else:
				var z := _rng.randf()
				if z < 0.14:
					_park(ic, false)
				elif z < 0.26:
					_otopark(ic)
				else:
					_binalar(ic, false)
	# başlangıç: başlangıç bloğunun sokağa bakan köşesi
	var br: Rect2i = bloklar[bas_i.y * xs.size() + bas_i.x]
	var bx := br.position.x - 3 if not ayna_x else br.end.x + 2
	var by := br.end.y + 2 if not ayna_y else br.position.y - 3
	baslangic = merkez(Vector2i(clampi(bx, 1, S.W - 2), clampi(by, 1, S.H - 2)))
	_sokak_arabalari()
	_lambalar()
	_guvenli_evler()
	_esyalar()
	_atesler()
	_zombiler()

func _kaldirim(r: Rect2i) -> void:
	for yy in range(r.position.y, r.end.y):
		for xx in range(r.position.x, r.end.x):
			koy(xx, yy, S.KALDIRIM)

func _park(r: Rect2i, pist: bool) -> void:
	for yy in range(r.position.y, r.end.y):
		for xx in range(r.position.x, r.end.x):
			koy(xx, yy, S.CIM)
	var m := r.get_center()
	if pist:
		for yy in range(m.y - 3, m.y + 3):
			for xx in range(m.x - 3, m.x + 3):
				koy(xx, yy, S.PIST)
		tahliye = Vector2(m.x * S.T, m.y * S.T)
		telsiz = tahliye + Vector2(-4 * S.T, 4 * S.T - 8)
		koy(m.x - 5, m.y + 3, S.PIST)
	var n := int(r.size.x * r.size.y / (40 if pist else 18))
	for k in n:
		var c := Vector2i(_rng.randi_range(r.position.x + 1, r.end.x - 2), _rng.randi_range(r.position.y + 1, r.end.y - 2))
		if pist and absi(c.x - m.x) < 7 and absi(c.y - m.y) < 6:
			continue
		koy(c.x, c.y, S.AGAC)

func _otopark(r: Rect2i) -> void:
	for yy in range(r.position.y, r.end.y):
		for xx in range(r.position.x, r.end.x):
			koy(xx, yy, S.ASFALT)
	for yy in range(r.position.y + 1, r.end.y - 1, 4):
		for xx in range(r.position.x + 1, r.end.x - 1, 3):
			if _rng.randf() < 0.55:
				koy(xx, yy, S.ARABA)
				koy(xx, yy + 1, S.ARABA)

func _binalar(r: Rect2i, ilk: bool) -> void:
	# blok iç alanını 1-3 binaya böl (aralarda 2 karo ara sokak)
	var parcalar := [r]
	if not ilk and r.size.x >= 14 and _rng.randf() < 0.6:
		var k := _rng.randi_range(6, r.size.x - 8)
		parcalar = [Rect2i(r.position.x, r.position.y, k, r.size.y), Rect2i(r.position.x + k + 2, r.position.y, r.size.x - k - 2, r.size.y)]
	elif not ilk and r.size.y >= 12 and _rng.randf() < 0.4:
		var k2 := _rng.randi_range(5, r.size.y - 7)
		parcalar = [Rect2i(r.position.x, r.position.y, r.size.x, k2), Rect2i(r.position.x, r.position.y + k2 + 2, r.size.x, r.size.y - k2 - 2)]
	for p in parcalar:
		var b: Rect2i = p.grow(-1) if ilk else p
		if b.size.x < 5 or b.size.y < 5:
			continue
		_bina(b)

func _bina(b: Rect2i) -> void:
	for yy in range(b.position.y, b.end.y):
		for xx in range(b.position.x, b.end.x):
			var kenar := xx == b.position.x or yy == b.position.y or xx == b.end.x - 1 or yy == b.end.y - 1
			koy(xx, yy, S.DUVAR if kenar else S.IC)
	# iç bölme duvarı
	if b.size.x >= 10 and _rng.randf() < 0.7:
		var k := _rng.randi_range(b.position.x + 4, b.end.x - 5)
		for yy in range(b.position.y + 1, b.end.y - 1):
			koy(k, yy, S.DUVAR)
		koy(k, _rng.randi_range(b.position.y + 2, b.end.y - 3), S.IC)
	elif b.size.y >= 10 and _rng.randf() < 0.7:
		var k2 := _rng.randi_range(b.position.y + 4, b.end.y - 5)
		for xx in range(b.position.x + 1, b.end.x - 1):
			koy(xx, k2, S.DUVAR)
		koy(_rng.randi_range(b.position.x + 2, b.end.x - 3), k2, S.IC)
	# kapılar: 2 ayrı kenarda
	var kenarlar := [0, 1, 2, 3]
	_karistir(kenarlar)
	for i in 2:
		for deneme in 12:
			var c := _kenar_nokta(b, kenarlar[i])
			var ic := c + _ice(b, kenarlar[i])
			if t(ic.x, ic.y) == S.IC:
				koy(c.x, c.y, S.KAPI)
				break
	# bölmeli binada her odaya ulaşılabilmesi için içte kapalı kalan oda yok: bölmede geçit var
	binalar.append({"r": b, "guvenli": false, "tezgah": Vector2i(-1, -1)})
	var bi := binalar.size() - 1
	var adet := clampi(int(b.size.x * b.size.y / 22), 2, 5)
	var denendi := 0
	while adet > 0 and denendi < 40:
		denendi += 1
		var c2 := Vector2i(_rng.randi_range(b.position.x + 1, b.end.x - 2), _rng.randi_range(b.position.y + 1, b.end.y - 2))
		if t(c2.x, c2.y) != S.IC:
			continue
		var duvar_dibi := t(c2.x - 1, c2.y) == S.DUVAR or t(c2.x + 1, c2.y) == S.DUVAR or t(c2.x, c2.y - 1) == S.DUVAR or t(c2.x, c2.y + 1) == S.DUVAR
		if not duvar_dibi or _kap_var(c2) or _kapi_yaninda(c2):
			continue
		kaplar.append({"p": c2, "esya": [], "acik": false, "bina": bi})
		adet -= 1

func _kap_var(c: Vector2i) -> bool:
	for k in kaplar:
		if (k["p"] as Vector2i).distance_squared_to(c) <= 2:
			return true
	return false

func _kapi_yaninda(c: Vector2i) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if t(c.x + d.x, c.y + d.y) == S.KAPI:
			return true
	return false

func _kenar_nokta(b: Rect2i, k: int) -> Vector2i:
	match k:
		0: return Vector2i(_rng.randi_range(b.position.x + 2, b.end.x - 3), b.position.y)
		1: return Vector2i(_rng.randi_range(b.position.x + 2, b.end.x - 3), b.end.y - 1)
		2: return Vector2i(b.position.x, _rng.randi_range(b.position.y + 2, b.end.y - 3))
		_: return Vector2i(b.end.x - 1, _rng.randi_range(b.position.y + 2, b.end.y - 3))

func _ice(b: Rect2i, k: int) -> Vector2i:
	match k:
		0: return Vector2i(0, 1)
		1: return Vector2i(0, -1)
		2: return Vector2i(1, 0)
		_: return Vector2i(-1, 0)

func _karistir(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var g = a[i]
		a[i] = a[j]
		a[j] = g

func _sokak_arabalari() -> void:
	var n := 0
	var deneme := 0
	while n < 34 and deneme < 600:
		deneme += 1
		var c := Vector2i(_rng.randi_range(1, S.W - 3), _rng.randi_range(1, S.H - 3))
		var yatay := _rng.randf() < 0.5
		var c2 := c + (Vector2i(1, 0) if yatay else Vector2i(0, 1))
		if t(c.x, c.y) != S.ASFALT or t(c2.x, c2.y) != S.ASFALT:
			continue
		if merkez(c).distance_to(baslangic) < 4 * S.T:
			continue
		# komşusu da araba olmasın (sokak tıkanmasın)
		var bos := true
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(2, 0), Vector2i(0, 2), Vector2i(-1, -1), Vector2i(1, 1)]:
			if t(c.x + d.x, c.y + d.y) == S.ARABA:
				bos = false
		if not bos:
			continue
		koy(c.x, c.y, S.ARABA)
		koy(c2.x, c2.y, S.ARABA)
		n += 1

func _lambalar() -> void:
	for r in bloklar:
		var rr: Rect2i = r
		for k in 2:
			var c := Vector2i(rr.position.x + (1 if k == 0 else rr.size.x - 2), rr.position.y if k == 0 else rr.end.y - 1)
			if _rng.randf() < 0.55:
				lambalar.append(merkez(c))

func _guvenli_evler() -> void:
	for hedef in [0.38, 0.68]:
		var en := -1
		var fark := 9.0
		for i in binalar.size():
			var b: Dictionary = binalar[i]
			if b["guvenli"]:
				continue
			var f := absf(bolge(merkez(b["r"].get_center())) - hedef)
			if f < fark:
				fark = f
				en = i
		if en < 0:
			continue
		var bb: Dictionary = binalar[en]
		bb["guvenli"] = true
		var r: Rect2i = bb["r"]
		for yy in range(r.position.y + 1, r.end.y - 1):
			for xx in range(r.position.x + 1, r.end.x - 1):
				var c := Vector2i(xx, yy)
				if t(xx, yy) == S.IC and t(xx, yy - 1) == S.DUVAR and not _kap_var(c) and not _kapi_yaninda(c):
					bb["tezgah"] = c
					break
			if bb["tezgah"] != Vector2i(-1, -1):
				break

func _esyalar() -> void:
	# kapların içi bölgeye göre
	var pompali_kondu := false
	var tufek_kondu := false
	var sirali := range(kaplar.size())
	sirali.sort_custom(func(a, b): return bolge(merkez(kaplar[a]["p"])) < bolge(merkez(kaplar[b]["p"])))
	for i in sirali:
		var k: Dictionary = kaplar[i]
		var z := bolge(merkez(k["p"]))
		var e: Array = k["esya"]
		if not pompali_kondu and z > 0.22:
			e.append({"tur": "silah", "n": 2})
			e.append({"tur": "fisek", "n": 6})
			pompali_kondu = true
			continue
		if not tufek_kondu and z > 0.52:
			e.append({"tur": "silah", "n": 3})
			e.append({"tur": "tufek", "n": 30})
			tufek_kondu = true
			continue
		var adet := 1 if _rng.randf() < 0.7 else 2
		for a in adet:
			var r := _rng.randf()
			if r < 0.36:
				e.append({"tur": "tabanca", "n": _rng.randi_range(10, 16)})
			elif r < 0.45:
				e.append({"tur": "fisek", "n": _rng.randi_range(4, 7)})
			elif r < 0.55 and z > 0.4:
				e.append({"tur": "tufek", "n": _rng.randi_range(10, 20)})
			elif r < 0.66:
				e.append({"tur": "sargi", "n": 1})
			elif r < 0.80:
				e.append({"tur": "parca", "n": _rng.randi_range(1, 2)})
			elif r < 0.91:
				e.append({"tur": "tahta", "n": _rng.randi_range(1, 2)})
			else:
				e.append({"tur": "saat", "n": 1})
	# telsiz pilleri: yolun üç bandında birer dolap
	for bant in [[0.18, 0.42], [0.42, 0.68], [0.68, 0.95]]:
		var aday := []
		var yedek := []
		for i in kaplar.size():
			var silahli0 := false
			for y in kaplar[i]["esya"]:
				if y["tur"] == "silah":
					silahli0 = true
			if silahli0 or pil_kaplar.has(i):
				continue
			yedek.append(i)
			var z0 := bolge(merkez(kaplar[i]["p"]))
			if z0 >= bant[0] and z0 < bant[1]:
				aday.append(i)
		if aday.is_empty():
			aday = yedek
		if aday.is_empty():
			continue
		var sec: int = aday[_rng.randi() % aday.size()]
		kaplar[sec]["esya"].append({"tur": "pil", "n": 1})
		pil_kaplar.append(sec)
	# aradığın pili senden önce biri bulmuş: orta banttaki pil yağmacının sırtında
	if pil_kaplar.size() >= 2:
		yagma_kap = pil_kaplar[1]
		var yk: Array = kaplar[yagma_kap]["esya"]
		for j in range(yk.size() - 1, -1, -1):
			if yk[j]["tur"] == "pil":
				yk.remove_at(j)
		# dördüncü pil: son bantta ayrı bir dolap
		var aday4 := []
		for i in kaplar.size():
			if pil_kaplar.has(i):
				continue
			var ok4 := true
			for y in kaplar[i]["esya"]:
				if y["tur"] == "silah":
					ok4 = false
			var z4 := bolge(merkez(kaplar[i]["p"]))
			if ok4 and z4 > 0.55 and z4 < 0.9:
				aday4.append(i)
		if not aday4.is_empty():
			var s4: int = aday4[_rng.randi() % aday4.size()]
			kaplar[s4]["esya"].append({"tur": "pil", "n": 1})
			pil_kaplar.append(s4)
	# senden önce gelen olmuş: bazı dolaplar çoktan boşaltılmış (açık görünür, vakit kaybettirmez)
	for ki in kaplar.size():
		var k: Dictionary = kaplar[ki]
		var silahli := false
		for y in k["esya"]:
			if y["tur"] == "silah" or y["tur"] == "pil":
				silahli = true
		if not silahli and ki != yagma_kap and bolge(merkez(k["p"])) > 0.15 and _rng.randf() < 0.1:
			k["esya"] = []
			k["acik"] = true
	# güvenli evlerde tahta ve parça hazır
	for b in binalar:
		if b["guvenli"]:
			var c: Vector2i = b["r"].get_center()
			yerler.append({"p": merkez(c), "tur": "tahta", "n": 3})
			yerler.append({"p": merkez(c) + Vector2(20, 10), "tur": "parca", "n": 2})
	# başlangıçta tahta ve sargı
	yerler.append({"p": baslangic + Vector2(26, -10), "tur": "tahta", "n": 2})
	yerler.append({"p": baslangic + Vector2(-20, 16), "tur": "sargi", "n": 1})

## Kış ateşleri: her güvenli evde soba, sokaklarda varil (başlangıçtaki yanık), pistte bir varil.
func _atesler() -> void:
	for b in binalar:
		if not b["guvenli"] or b["tezgah"] == Vector2i(-1, -1):
			continue
		var tz: Vector2i = b["tezgah"]
		for dx in [2, -2, 3, -3, 1, -1]:
			var c := tz + Vector2i(dx, 0)
			if t(c.x, c.y) == S.IC and not _kap_var(c) and not _kapi_yaninda(c):
				atesler.append({"p": merkez(c), "tur": "soba", "yanik": false})
				break
	atesler.append({"p": baslangic + Vector2(70, 40), "tur": "varil", "yanik": false})
	atesler.append({"p": tahliye + Vector2(-90, 60), "tur": "varil", "yanik": false})
	# sokak varilleri: bölge bantlarına yayılmış
	for bant in 9:
		var hedef := 0.08 + bant * 0.1
		var konan := false
		for deneme in 500:
			if konan:
				break
			var gev := 1.0 if deneme < 250 else 1.8   # bulunamazsa ölçüt gevşer
			var c := Vector2i(_rng.randi_range(2, S.W - 3), _rng.randi_range(2, S.H - 3))
			var tt := t(c.x, c.y)
			if tt != S.KALDIRIM and tt != S.CIM:
				continue
			var p := merkez(c)
			if absf(bolge(p) - hedef) > 0.05 * gev:
				continue
			var yakin := false
			for a in atesler:
				if (a["p"] as Vector2).distance_to(p) < 9 * S.T / gev:
					yakin = true
			if yakin:
				continue
			atesler.append({"p": p, "tur": "varil", "yanik": false})
			konan = true

func _zombiler() -> void:
	var hedef := 70
	var deneme := 0
	while zombiler.size() < hedef and deneme < 4000:
		deneme += 1
		var c := Vector2i(_rng.randi_range(1, S.W - 2), _rng.randi_range(1, S.H - 2))
		var tt := t(c.x, c.y)
		if S.kati(tt) or tt == S.PIST:
			continue
		var p := merkez(c) + Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8))
		if p.distance_to(baslangic) < 14 * S.T:
			continue
		var z := bolge(p)
		if _rng.randf() > 0.35 + z * 0.8:
			continue
		var tur := 0
		var r := _rng.randf()
		if z > 0.3 and r < 0.03 + 0.1 * z:
			tur = 2
		elif r < 0.12 + 0.22 * z:
			tur = 1
		zombiler.append({"p": p, "tur": tur})
	if yagma_kap >= 0:
		var kp := merkez(kaplar[yagma_kap]["p"])
		for deneme2 in 400:
			var c2 := Vector2i(int(kp.x / S.T) + _rng.randi_range(-9, 9), int(kp.y / S.T) + _rng.randi_range(-9, 9))
			var t2 := t(c2.x, c2.y)
			if S.kati(t2) or t2 == S.PIST or merkez(c2).distance_to(kp) < 4 * S.T:
				continue
			zombiler.append({"p": merkez(c2), "tur": S.YAGMACI})
			break
