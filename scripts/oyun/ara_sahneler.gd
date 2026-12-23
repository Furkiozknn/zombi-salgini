extends RefCounted
## Zombi Salgını'nın ara sahneleri: karlı şehir, telsiz ve helikopter. Oyunun kendi haritası ve ışığı; kamera `sahne.cekim`, ek çizim `sahne.ek`.
## Giriş ilk tek kişilik koşuda, ilk tipi, telsiz çağrısı ve ilk yenilgi birer kez; kurtuluş her kaçışta.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Dunya = preload("res://scripts/sim/dunya.gd")

var ana


func _init(a) -> void:
	ana = a


static func _y(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func _bak(p: Vector2, yakin: float) -> void:
	var b: Vector2 = ana.sahne.get_viewport_rect().size
	ana.sahne.cekim = Vector3(p.x, p.y, yakin * minf(b.y / 720.0, b.x / 1280.0 * 1.55))      # dik ekranda kadrajın eni korunur


func _ac(l: Array, bitti: Callable, koru := 0.35) -> void:
	var eski: String = ana.durum
	ana.durum = "sahne"
	ana._ekran.visible = false
	var hud: bool = ana.arayuz.visible
	ana.arayuz.visible = true
	ana.arayuz.yalniz_hava = true
	ana.arayuz.nisangah = Vector2(-1, -1)
	for k: Dictionary in l:      # kamera yeni yere atlar: zemin karartma sırasında hazırlanır
		var gir: Callable = k.get("gir", Callable())
		k["gir"] = func() -> void:
			if gir.is_valid():
				gir.call()
			ana.sahne._ilk = true
	ana.ara.oyna(l, func() -> void:
		ana.sahne.cekim = null
		ana.sahne.ek = Callable()
		ana.sahne._ortam.color = P.ORTAM
		ana.sahne._ilk = true
		ana.arayuz.yalniz_hava = false
		ana.arayuz.visible = hud
		ana._ekran.visible = true
		ana.durum = eski
		bitti.call()
		if ana.durum == "oyun":
			ana.sahne.kamera.position = ana.dunya.merkez()
			ana.sahne.kamera.reset_smoothing(), koru)


## Zombiyi hedefe doğru sürükler (kural işletmeden, yalnız görüntü).
func _yuru(z, hedef: Vector2, hiz: float, dt: float) -> void:
	z.durum = 1
	z.hedef = hedef
	if z.p.distance_to(hedef) > 6.0:
		z.p += (hedef - z.p).normalized() * hiz * dt
		z.adim += hiz * dt


func _yurut(o, yon: Vector2, hiz: float, dt: float) -> void:
	o.yon = yon
	o.v = yon * hiz
	if not ana.dunya.kati_nokta(o.p + yon * 16.0):
		o.p += yon * hiz * dt
		o.mesafe += hiz * dt


## Tepeden görünen helikopter. boy: yükseldikçe büyür; golge: yerdeki gölgenin uzaklığı.
func _heli(c: CanvasItem, p: Vector2, aci: float, boy: float, golge: float, t: float) -> void:
	for kat in 2:
		var koyu := kat == 0
		c.draw_set_transform(p + (Vector2(golge * 0.8, golge) if koyu else Vector2.ZERO), aci, Vector2.ONE * (boy * (0.9 if koyu else 1.0)))
		var g := Color(0.0, 0.01, 0.03, 0.45)
		var govde := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			govde.append(Vector2(cos(a) * 40.0 + (6.0 if cos(a) > 0.0 else 0.0), sin(a) * 17.0))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-26, -7), Vector2(-92, -3), Vector2(-92, 3), Vector2(-26, 7)]), g if koyu else Color("#6d7f73"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-84, -15), Vector2(-96, -15), Vector2(-90, 15), Vector2(-80, 15)]), g if koyu else Color("#5b6c62"))
		c.draw_colored_polygon(govde, g if koyu else Color("#8fa597"))
		if not koyu:
			c.draw_rect(Rect2(-22, -17.5, 34, 4), Color("#5b6c62"))
			c.draw_rect(Rect2(-22, 13.5, 34, 4), Color("#5b6c62"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(20, -11), Vector2(38, -7), Vector2(44, 0), Vector2(38, 7), Vector2(20, 11)]), Color("#24394a"))
			c.draw_line(Vector2(24, -8), Vector2(36, -5), Color(0.8, 0.92, 1.0, 0.6), 2.0)
			c.draw_rect(Rect2(-14, -3, 18, 6), P.ALARM)
			c.draw_rect(Rect2(-8, -9, 6, 18), P.ALARM)
			if fmod(t, 0.8) < 0.3:
				c.draw_circle(Vector2(-92, 0), 5.0, Color(1.0, 0.35, 0.3))
			c.draw_circle(Vector2(0, 0), 78.0, Color(0.85, 0.92, 1.0, 0.07))
		for i in 4:      # dönen pala
			var u := Vector2.from_angle(t * 26.0 + i * PI * 0.5) * 78.0
			c.draw_line(Vector2.ZERO, u, Color(g, 0.25) if koyu else Color(0.12, 0.15, 0.18, 0.55), 5.0)
		if not koyu:
			c.draw_circle(Vector2.ZERO, 5.0, Color("#24303a"))
	c.draw_set_transform(Vector2.ZERO)


func giris(bitti: Callable) -> void:
	var d = Dunya.new(4242, 1, [S.KARAKTERLER[ana._karakter(0)]["id"]])
	ana.dunya = d
	ana.arayuz.dunya = d
	ana.arayuz.sahne = ana.sahne
	ana.sahne.kur(d)
	ana.sahne.serbest = false
	var h = d.harita
	var o = d.oyuncular[0]
	var orta := Vector2(S.W, S.H) * S.T * 0.5
	var lamba: Vector2 = h.lambalar[0]
	for l: Vector2 in h.lambalar:
		if l.distance_to(orta) < lamba.distance_to(orta):
			lamba = l
	var gezen: Array = []
	for i in 7:
		var q := lamba + Vector2(-330.0 + i * 62.0, 34.0 + (i % 3) * 34.0)
		if not d.kati_nokta(q):
			gezen.append(d._zombi_ekle(q, 1 if i == 3 else 0, 1))
	var kap: Vector2 = h.merkez(h.kaplar[h.pil_kaplar[0]]["p"])
	var yag = d.yagmaci()
	var yag0: Vector2 = yag.p if yag != null else kap
	o.p = h.baslangic + Vector2(0, -3000)
	var ileri := Vector2(signf(orta.x - h.baslangic.x), 0)
	_ac([
		{"sure": 4.2, "yazi": "Salgının üçüncü haftası. Kar yağdı, şehir sustu. Onlar susmadı.", "gir": func() -> void: ana.ses.cal("inilti", -4.0, 0.8),
			"kare": func(k: float, _t: float, dt: float) -> void:
				for z in gezen:
					_yuru(z, z.p + Vector2(100, 0), 34.0 + (z.id % 3) * 7.0, dt)
				_bak(lamba + Vector2(lerpf(-150.0, 30.0, k), 50.0), lerpf(1.15, 1.75, _y(k)))},
		{"sure": 3.8, "yazi": "Şehrin öbür ucunda çalışan bir telsiz var. Yalnız dört pili eksik.", "gir": func() -> void: ana.ses.cal("telsiz", -8.0),
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak((h.tahliye as Vector2).lerp(h.telsiz, _y(k)), lerpf(1.05, 2.3, _y(k)))},
		{"sure": 4.4, "yazi": "Üçü sarı ışıklı dolaplarda. Dördüncüyü senden önce biri bulmuş.",
			"kare": func(k: float, _t: float, dt: float) -> void:
				if k < 0.5 or yag == null:
					_bak(kap + Vector2(0, 24.0 - 40.0 * k), lerpf(1.7, 2.3, k * 2.0))
					return
				if yag.p == yag0:
					ana.sahne._ilk = true
					ana.ses.cal("hirilti", -4.0, 0.7)
				_yuru(yag, yag.p + Vector2(60, 0) if not d.kati_nokta(yag.p + Vector2(22, 0)) else yag.p, 40.0, dt)
				yag.p.x += 0.01
				_bak(yag.p, lerpf(2.5, 2.1, k * 2.0 - 1.0))},
		{"sure": 4.4, "yazi": "Pilot şafakta kalkacak. Sabaha kadar ısın, sessiz yürü, karşıya geç.", "gir": func() -> void:
				o.p = h.baslangic
				ana.sahne._fenerler[0].position = o.p,
			"kare": func(k: float, _t: float, dt: float) -> void:
				_yurut(o, ileri.rotated(sin(k * 5.0) * 0.25), 70.0 if k > 0.12 else 0.0, dt)
				_bak(o.p + ileri * 60.0, lerpf(2.2, 1.2, _y(k)))},
	], bitti)


func tipi(bitti: Callable) -> void:
	var d = ana.dunya
	var o = d.oyuncular[0]
	var buz = null
	for z in d.zombiler:
		if z.donuk and d.disarida(z.p) and (buz == null or z.p.distance_to(o.p) < buz.p.distance_to(o.p)):
			buz = z
	var l := [{"sure": 3.4, "yazi": "Tipi bastırdı. Dışarıda kalan donar: içeri gir ya da ateş yak.", "gir": func() -> void: ana.arayuz._tipi_g = 0.35,
		"kare": func(k: float, _t: float, _dt: float) -> void: _bak(o.p, lerpf(2.3, 1.3, _y(k)))}]
	if buz != null:
		l.append({"sure": 3.4, "yazi": "Soğuk onları da tutuyor. Buz kesmiş zombi, levyeyle tek vuruşta kırılır.", "gir": func() -> void: ana.ses.cal("buz", -6.0, 1.6),
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak(buz.p, lerpf(1.7, 3.0, _y(k)))})
	_ac(l, bitti, 0.8)


func telsiz(bitti: Callable) -> void:
	var d = ana.dunya
	var tel: Vector2 = d.harita.telsiz
	var suru = null
	var sehir: Vector2 = Vector2(S.W, S.H) * S.T * 0.5 - tel      # kamera ormana değil şehre döner
	for z in d.zombiler:
		if not z.donuk and z.p.distance_to(tel) > 420.0 and (z.p - tel).dot(sehir) > 0.0 and (suru == null or z.p.distance_to(tel) < suru.p.distance_to(tel)):
			suru = z
	_ac([
		{"sure": 3.6, "yazi": "Telsiz cızırdadı: “Seni duyuyorum. Işığını açık tut, geliyorum.”",
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak(tel, lerpf(1.5, 2.6, _y(k)))},
		{"sure": 3.4, "yazi": "Pilot duydu. Şehir de duydu.", "gir": func() -> void: ana.ses.cal("suru", -4.0),
			"kare": func(k: float, _t: float, _dt: float) -> void:
				_bak(tel.lerp(suru.p if suru != null else tel, _y(minf(1.0, k * 1.2))), lerpf(1.3, 1.6, _y(k)))},
	], bitti, 0.8)


func kurtulus(bitti: Callable) -> void:
	var d = ana.dunya
	var pist: Vector2 = d.harita.tahliye
	var takip: Array = []
	for i in 14:
		var q := pist + Vector2.from_angle(TAU * i / 14.0 + 0.2) * (300.0 + (i % 4) * 45.0)
		if not d.kati_nokta(q):
			takip.append(d._zombi_ekle(q, 1 if i % 5 == 0 else 0, 1))
	var yon: Vector2 = (Vector2(S.W, S.H) * S.T * 0.5 - pist).normalized()      # şehrin üstünden
	var yer := func(s: float) -> Vector2: return pist + yon * 70.0 * s * s      # hızlanarak uzaklaşır
	_ac([
		{"sure": 4.0, "yazi": "Ayakların yerden kesildi. Aşağıda onlarca el boş havayı tuttu.", "gir": func() -> void: ana.ses.dongu(1.0, 0.0),
			"kare": func(k: float, t: float, dt: float) -> void:
				for z in takip:
					if z.p.distance_to(pist) > 46.0 + (z.id % 5) * 16.0:
						_yuru(z, pist, 92.0, dt)
				var yuk := _y((k - 0.25) / 0.75)
				ana.sahne.ek = func(c: CanvasItem) -> void: _heli(c, pist, yon.angle(), 1.0 + 0.7 * yuk, 6.0 + 60.0 * yuk, t)
				_bak(pist, lerpf(2.0, 1.25, _y(k)))},
		{"sure": 4.6, "yazi": "Ufuk ağardı. Aşağıda tek bir pencerede hâlâ ışık yanıyordu.",
			"kare": func(k: float, t: float, _dt: float) -> void:
				ana.sahne._ortam.color = P.ORTAM.lerp(Color(1.0, 0.86, 0.80), _y(k))
				var p: Vector2 = yer.call(t * 0.9)
				ana.sahne.ek = func(c: CanvasItem) -> void: _heli(c, p, yon.angle(), 1.7, 66.0 + 40.0 * k, t)
				_bak(p - yon * 90.0 * k, lerpf(1.25, 0.95, _y(k)))},
	], bitti, 0.5)


func yenilgi(bitti: Callable) -> void:
	var d = ana.dunya
	var o = d.oyuncular[0]
	var gelen: Array = []
	for i in 6:
		var q: Vector2 = o.p + Vector2.from_angle(TAU * i / 6.0 + 0.5) * (230.0 + (i % 3) * 30.0)
		if not d.kati_nokta(q):
			gelen.append(d._zombi_ekle(q, 0, 1))
	_ac([
		{"sure": 3.8, "yazi": "Fenerin kara düştü. İzlerini kar örtmeye başladı.", "gir": func() -> void:
				o.olu = false      # yerde yatarken görünsün
				o.dustu = true,
			"kare": func(k: float, _t: float, dt: float) -> void:
				for z in gelen:
					if z.p.distance_to(o.p) > 62.0:
						_yuru(z, o.p, 30.0, dt)
				var f: PointLight2D = ana.sahne._fenerler[0]      # yerde yanan fener titreyip söner
				f.visible = true
				f.energy = 0.82 * (1.0 - 0.8 * _y(k)) * (0.3 if sin(k * 60.0) > 0.86 else 1.0)
				_bak(o.p, lerpf(2.8, 1.8, _y(k)))},
		{"sure": 3.4, "yazi": "Yarın gece, başka bir sokaktan yeniden denersin.",
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak(o.p, lerpf(1.7, 0.95, _y(k)))},
	], func() -> void:
		o.dustu = false
		o.olu = true
		bitti.call(), 0.5)
