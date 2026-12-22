extends Node2D
## Dünyanın görüntüsü: zemin (bir kez çizilir), lekeler, varlıklar (her kare), ışıklar ve gölgeler, kamera.
## Yalnız Dunya durumunu okur; kural değiştirmez.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Kayit = preload("res://scripts/oyun/kayit.gd")

var dunya
var kamera: Camera2D
var sarsinti_acik := true
var _pil_isiklari: Array = []      # [PointLight2D, kap indisi]
var _ates_isiklari: Array = []     # [PointLight2D, ateş indisi]
var serbest := false              # menüde kamera dünyayı kendi gezer
var serbest_konum := Vector2.ZERO
var _zemin: Node2D
var _lekeler: Node2D
var _varlik: Node2D
var _ust: Node2D
var _ortam: CanvasModulate
var _fenerler: Array = []
var _auralar: Array = []
var _parlamalar: Array = []
var _lambalar: Array = []
var _heli_isik: PointLight2D
var _izler: Array = []           # {a, b, t}
var _parcacik: Array = []        # {p, v, t, omur, renk, r}
var _leke_ag: ArrayMesh
var _leke_liste: Array = []      # {p, r, a, renk, tur}
var _sarsinti := 0.0
var _tepme := Vector2.ZERO
var _zaman := 0.0
var _goruntu_alani := Rect2()
var _rng := RandomNumberGenerator.new()

static var _koni_doku: Texture2D
static var _yuvarlak_doku: Texture2D

func kur(d) -> void:
	dunya = d
	for c in get_children():
		c.queue_free()
	_fenerler.clear()
	_auralar.clear()
	_parlamalar.clear()
	_lambalar.clear()
	_izler.clear()
	_parcacik.clear()
	_leke_liste.clear()
	_dokular()
	_ortam = CanvasModulate.new()
	_ortam.color = P.ORTAM
	add_child(_ortam)
	var dis := ColorRect.new()
	dis.color = P.GECE_0
	dis.light_mask = 0       # haritanın altında kalan tam ekran yüzeye ışık hesaplanmaz
	dis.mouse_filter = Control.MOUSE_FILTER_IGNORE   # yoksa fare olaylarını yutar, nişan çalışmaz
	dis.position = Vector2(-2000, -2000)
	dis.size = Vector2(S.W * S.T + 4000, S.H * S.T + 4000)
	add_child(dis)
	_zemin = Node2D.new()
	add_child(_zemin)
	_orman_ciz()
	_zemin_pisir(d.harita)
	_lekeler = Node2D.new()
	_lekeler.draw.connect(_lekeleri_ciz.bind(_lekeler))
	add_child(_lekeler)
	_varlik = Node2D.new()
	_varlik.draw.connect(_varliklari_ciz.bind(_varlik))
	add_child(_varlik)
	_ust = Node2D.new()
	_ust.draw.connect(_ustu_ciz.bind(_ust))
	_ust.z_index = 5
	add_child(_ust)
	_golgeler()
	for o in d.oyuncular:
		var f := PointLight2D.new()
		f.texture = _koni_doku
		f.texture_scale = 4.6
		f.color = P.FENER
		f.energy = 1.5
		f.shadow_enabled = true
		f.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		f.shadow_filter_smooth = 2.0
		f.shadow_color = Color(0, 0, 0, 0.92)
		add_child(f)
		_fenerler.append(f)
		var a := PointLight2D.new()
		a.texture = _yuvarlak_doku
		a.texture_scale = 1.5
		a.color = P.FENER.lerp(Color.WHITE, 0.3)
		a.energy = 0.6
		add_child(a)
		_auralar.append(a)
		var pa := PointLight2D.new()
		pa.texture = _yuvarlak_doku
		pa.texture_scale = 2.2
		pa.color = P.FENER
		pa.energy = 0.0
		add_child(pa)
		_parlamalar.append(pa)
	for lp in d.harita.lambalar:
		var l := PointLight2D.new()
		l.texture = _yuvarlak_doku
		l.texture_scale = 1.6
		l.color = P.LAMBA
		l.energy = 0.55
		l.position = lp
		add_child(l)
		_lambalar.append(l)
	for b in d.harita.binalar:
		if b["guvenli"]:
			var l2 := PointLight2D.new()
			l2.texture = _yuvarlak_doku
			l2.texture_scale = 1.9
			l2.color = P.GUVENLI_LAMBA
			l2.energy = 0.95
			l2.position = d.harita.merkez(b["r"].get_center())
			add_child(l2)
			_lambalar.append(l2)
	_heli_isik = PointLight2D.new()
	_heli_isik.texture = _yuvarlak_doku
	_heli_isik.texture_scale = 2.0
	_heli_isik.color = Color("#cfe6ff")
	_heli_isik.energy = 0.0
	_heli_isik.position = d.harita.tahliye
	add_child(_heli_isik)
	var tl := PointLight2D.new()
	tl.texture = _yuvarlak_doku
	tl.texture_scale = 0.7
	tl.color = P.FENER
	tl.energy = 0.8
	tl.position = d.harita.telsiz
	add_child(tl)
	_lambalar.append(tl)
	_ates_isiklari.clear()
	for ai in d.atesler.size():
		var al := PointLight2D.new()
		al.texture = _yuvarlak_doku
		al.texture_scale = 1.8
		al.color = P.ATES
		al.energy = 0.0
		al.position = d.atesler[ai]["p"]
		add_child(al)
		_ates_isiklari.append([al, ai])
	# pil saklı dolaplar: yanıp sönen sıcak işaret ışığı
	_pil_isiklari.clear()
	for i in d.harita.pil_kaplar:
		var pl := PointLight2D.new()
		pl.texture = _yuvarlak_doku
		pl.texture_scale = 0.55
		pl.color = P.FENER
		pl.energy = 0.9
		pl.position = d.harita.merkez(d.kaplar[i]["p"])
		add_child(pl)
		_pil_isiklari.append([pl, i])
	kamera = Camera2D.new()
	kamera.position_smoothing_enabled = true
	kamera.position_smoothing_speed = 7.0
	kamera.limit_left = 0
	kamera.limit_top = 0
	kamera.limit_right = S.W * S.T
	kamera.limit_bottom = S.H * S.T
	add_child(kamera)
	kamera.position = d.merkez()
	kamera.reset_smoothing()
	kamera.make_current()

## Telefonda harita kenarında oyuncu yazıların ve ekran tuşlarının altında kalmasın: kamera kenarı aşar, dışarısı ormandır.
func dokunmatik_pay(acik: bool) -> void:
	var p := Vector2i(420, 230) if acik else Vector2i.ZERO
	kamera.limit_left = -p.x
	kamera.limit_top = -p.y
	kamera.limit_right = S.W * S.T + p.x
	kamera.limit_bottom = S.H * S.T + p.y

## Zemin bir kez bir SubViewport'ta çizilir, parçalara bölünüp doku olarak gösterilir (her kare binlerce
## çizim komutunu ve ışık geçişlerini önler).
func _zemin_pisir(h) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(S.W * S.T, S.H * S.T)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var z := Zemin.new()
	z.h = h
	vp.add_child(z)
	add_child(vp)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if not is_instance_valid(_zemin):
		return
	var P2 := 192     # küçük parça: her parça yalnız kendine değen ışıkları hesaplar
	for y in range(0, img.get_height(), P2):
		for x in range(0, img.get_width(), P2):
			var r := Rect2i(x, y, mini(P2, img.get_width() - x), mini(P2, img.get_height() - y))
			var sp := Sprite2D.new()
			sp.texture = ImageTexture.create_from_image(img.get_region(r))
			sp.centered = false
			sp.position = Vector2(x, y)
			_zemin.add_child(sp)

## Haritanın çevresi: karanlık orman. Parça parça ağ, ışık yalnız değdiği parçada hesaplanır.
func _orman_ciz() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 4242
	var en: int = S.W * S.T
	var boy: int = S.H * S.T
	var B := 256
	for y in range(-B * 3, boy + B * 3, B):
		for x in range(-B * 4, en + B * 4, B):
			var kare := Rect2(x, y, B, B)
			if Rect2(0, 0, en, boy).encloses(kare):
				continue
			var k := Kayit.new()
			k.draw_rect(kare, P.CIM)
			for i in 7:
				var m := kare.position + Vector2(g.randf_range(20, B - 20), g.randf_range(20, B - 20))
				if Rect2(0, 0, en, boy).grow(24).has_point(m):
					continue
				var r := g.randf_range(17.0, 25.0)
				k.draw_circle(m + Vector2(4, 6), r, Color(0, 0, 0, 0.35))
				k.draw_circle(m, r, P.AGAC)
				k.draw_circle(m + Vector2(-3, -3), r * 0.7, P.AGAC_IC)
				k.draw_circle(m + Vector2(-5, -6), r * 0.35, P.AGAC_IC.lightened(0.06))
			var mi := MeshInstance2D.new()
			mi.mesh = k.ag()
			_zemin.add_child(mi)

func _dokular() -> void:
	if _koni_doku != null:
		return
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var img2 := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5) / (n * 0.5)
			var l := d.length()
			var a := absf(d.angle())
			var koni := 1.0 - smoothstep(0.42, 0.6, a)
			var dus := clampf(1.0 - l, 0.0, 1.0)
			dus = dus * dus * (3.0 - 2.0 * dus)
			var cekirdek := clampf(1.0 - l / 0.14, 0.0, 1.0) * 0.6
			var v := clampf(koni * dus * (0.75 + 0.25 * (1.0 - l)) + cekirdek, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
			var r := clampf(1.0 - l, 0.0, 1.0)
			r = r * r
			img2.set_pixel(x, y, Color(r, r, r, 1.0))
	_koni_doku = ImageTexture.create_from_image(img)
	_yuvarlak_doku = ImageTexture.create_from_image(img2)

## Duvar, ağaç ve araba ışığı keser (birleştirilmiş yatay şeritler).
func _golgeler() -> void:
	var h = dunya.harita
	for y in S.H:
		var x := 0
		while x < S.W:
			var tt: int = h.t(x, y)
			if tt == S.DUVAR or tt == S.ARABA:
				var x0 := x
				while x < S.W and h.t(x, y) == tt:
					x += 1
				var r := Rect2(x0 * S.T, y * S.T, (x - x0) * S.T, S.T)
				if tt == S.ARABA:
					r = r.grow(-5)
				_occluder(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
			elif tt == S.AGAC:
				var m: Vector2 = h.merkez(Vector2i(x, y))
				var pts := PackedVector2Array()
				for i in 8:
					pts.append(m + Vector2.from_angle(i * TAU / 8.0) * 11.0)
				_occluder(pts)
				x += 1
			else:
				x += 1

func _occluder(pts: PackedVector2Array) -> void:
	var o := LightOccluder2D.new()
	var p := OccluderPolygon2D.new()
	p.polygon = pts
	p.cull_mode = OccluderPolygon2D.CULL_DISABLED
	o.occluder = p
	add_child(o)

# ------------------------------------------------------------------ olaylar

func olay(e: Dictionary) -> void:
	match e["t"]:
		"ates":
			for son in e["izler"]:
				_izler.append({"a": e["p"], "b": son, "t": 0.0})
				_kivilcim(son, 3, P.FENER)
			var pa: PointLight2D = _parlamalar[e["o"] - 1]
			pa.position = e["p"]
			pa.energy = 1.6 if e["s"] == 2 else (0.0 if e["s"] == S.YAY else 1.1)
			var guc: float = [0.0, 2.5, 6.0, 1.8, 0.6][e["s"]]
			_tepme += -(e["yon"] as Vector2) * guc
			_sarsinti = maxf(_sarsinti, guc * 0.6)
			_leke_liste.append({"p": (e["p"] as Vector2) + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14)), "r": 1.6, "a": _rng.randf() * TAU, "renk": P.FENER.darkened(0.45), "tur": 1})
		"vur":
			_parcacik.append({"p": (e["p"] as Vector2) + (e["yon"] as Vector2) * 30.0, "v": Vector2.ZERO, "t": 0.0, "omur": 0.14, "renk": P.KUM, "r": 0.0, "yay": (e["yon"] as Vector2).angle()})
		"isabet":
			for i in 5:
				var v: Vector2 = ((e["yon"] as Vector2).rotated(_rng.randf_range(-0.7, 0.7))) * _rng.randf_range(60, 180)
				_parcacik.append({"p": e["p"], "v": v, "t": 0.0, "omur": _rng.randf_range(0.25, 0.5), "renk": P.KAN.lightened(0.15), "r": _rng.randf_range(1.5, 3.0)})
			if _rng.randf() < 0.5:
				_leke(e["p"] + (e["yon"] as Vector2) * 14.0, _rng.randf_range(5, 9))
		"zombi_oldu":
			_leke(e["p"], 13.0 if e["tur"] != 2 else 20.0)
			for i in 10:
				var v2: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(40, 160) + (e["yon"] as Vector2) * 80.0
				_parcacik.append({"p": e["p"], "v": v2, "t": 0.0, "omur": _rng.randf_range(0.3, 0.6), "renk": P.KAN, "r": _rng.randf_range(2, 3.5)})
		"hasar":
			_sarsinti = maxf(_sarsinti, 7.0)
			_leke(e["p"], 5.0)
		"barikat", "barikat_vur", "barikat_kirildi":
			_kivilcim(e["p"], 6 if e["t"] != "barikat_kirildi" else 14, Color("#6b5a45"))
		"arandi", "aldi":
			_kivilcim(e["p"], 4, P.KUM)
		"patladi":
			_sarsinti = maxf(_sarsinti, 14.0)
			_kivilcim(e["p"], 40, P.ATES)
			_kivilcim(e["p"], 24, P.FENER)
			_parcacik.append({"p": e["p"], "v": Vector2.ZERO, "t": 0.0, "omur": 0.3, "renk": Color(P.FENER, 0.8), "r": S.PATLAMA_R * 0.8})
			_leke_liste.append({"p": e["p"], "r": 34.0, "a": 0.0, "renk": Color("#15110f"), "tur": 0})
			_lekeler.queue_redraw()
		"buz_kirildi":
			_sarsinti = maxf(_sarsinti, 2.0)
			_kivilcim(e["p"], 22, P.AYAZ)
		"ciglik":
			_sarsinti = maxf(_sarsinti, 5.0)
			for k in 3:
				_parcacik.append({"p": e["p"], "v": Vector2.ZERO, "t": -0.12 * k, "omur": 0.4, "renk": P.CIGIRTKAN, "r": 70.0 + 50.0 * k, "halka": true})
		"ayaz_patladi":
			_sarsinti = maxf(_sarsinti, 5.0)
			_kivilcim(e["p"], 30, P.AYAZ)
			_parcacik.append({"p": e["p"], "v": Vector2.ZERO, "t": 0.0, "omur": 0.45, "renk": P.AYAZ, "r": S.AYAZ_R, "halka": true})
		"son_nefes":
			_sarsinti = maxf(_sarsinti, 9.0)
			_parcacik.append({"p": e["p"], "v": Vector2.ZERO, "t": 0.0, "omur": 0.35, "renk": Color(P.FENER, 0.5), "r": 150.0})
		"buz_tuttu", "buz_cozuldu":
			_kivilcim(e["p"], 7, P.AYAZ)
		"yakti":
			_kivilcim(e["p"], 12, P.ATES)
		"yagmaci_oldu":
			_kivilcim(e["p"], 14, P.FENER)

func _leke(p: Vector2, r: float) -> void:
	_leke_liste.append({"p": p, "r": r, "a": _rng.randf() * TAU, "renk": P.KAN, "tur": 0})
	if _leke_liste.size() > 260:
		_leke_liste.remove_at(0)
	_lekeler.queue_redraw()

func _kivilcim(p: Vector2, n: int, renk: Color) -> void:
	for i in n:
		_parcacik.append({"p": p, "v": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(40, 140), "t": 0.0, "omur": _rng.randf_range(0.15, 0.35), "renk": renk, "r": 1.4})

# ------------------------------------------------------------------ kare

func _process(delta: float) -> void:
	if dunya == null:
		return
	_zaman += delta
	# kamera
	var m: Vector2 = dunya.merkez()
	var yakinlik := 1.0
	var ayakta := 0
	var en_uzak := 0.0
	for o in dunya.oyuncular:
		if not o.olu and not o.bindi:
			ayakta += 1
			en_uzak = maxf(en_uzak, o.p.distance_to(m))
	if ayakta > 1:
		yakinlik = clampf(330.0 / maxf(en_uzak, 1.0), 0.72, 1.0)
	kamera.zoom = kamera.zoom.lerp(Vector2.ONE * yakinlik, minf(delta * 2.0, 1.0))
	_tepme = _tepme.lerp(Vector2.ZERO, minf(delta * 12.0, 1.0))
	_sarsinti = maxf(_sarsinti - delta * 30.0, 0.0)
	var s := _sarsinti if sarsinti_acik else 0.0
	kamera.position = serbest_konum if serbest else m
	kamera.offset = (_tepme if sarsinti_acik else Vector2.ZERO) + Vector2(_rng.randf_range(-s, s), _rng.randf_range(-s, s))
	var vp := get_viewport_rect().size / kamera.zoom
	_goruntu_alani = Rect2(kamera.get_screen_center_position() - vp * 0.5, vp).grow(64)
	# ışıklar
	for i in dunya.oyuncular.size():
		var o = dunya.oyuncular[i]
		var f: PointLight2D = _fenerler[i]
		var gorunur: bool = not o.olu and not o.bindi
		f.visible = gorunur and not o.dustu
		f.position = o.p + o.yon * 6.0
		f.rotation = o.yon.angle()
		f.energy = 1.5 + sin(_zaman * 31.0 + i) * 0.02
		_auralar[i].visible = gorunur
		_auralar[i].position = o.p
		var pa: PointLight2D = _parlamalar[i]
		pa.energy = maxf(pa.energy - delta * 14.0, 0.0)
		pa.visible = pa.energy > 0.01
	for l in _lambalar:
		l.visible = _isik_gorunur(l)
	if dunya.faz == "inis" or dunya.faz == "final":
		_heli_isik.energy = 1.3 if dunya.faz == "inis" else 0.35 + 0.25 * sin(_zaman * 3.0)
	_heli_isik.visible = _heli_isik.energy > 0.0 and _isik_gorunur(_heli_isik)
	# izler ve parçacıklar
	var i2 := 0
	while i2 < _izler.size():
		_izler[i2]["t"] += delta
		if _izler[i2]["t"] > 0.09:
			_izler.remove_at(i2)
		else:
			i2 += 1
	i2 = 0
	while i2 < _parcacik.size():
		var pc: Dictionary = _parcacik[i2]
		pc["t"] += delta
		pc["p"] += pc["v"] * delta
		pc["v"] *= 1.0 - minf(delta * 6.0, 1.0)
		if pc["t"] > pc["omur"]:
			_parcacik.remove_at(i2)
		else:
			i2 += 1
	_varlik.queue_redraw()
	_ust.queue_redraw()

# ------------------------------------------------------------------ çizim

func _lekeleri_ciz(kim: Node2D) -> void:
	if kim != _lekeler:
		return   # silinmeyi bekleyen eski düğüm
	var ky := Kayit.new()
	for l in _leke_liste:
		var p: Vector2 = l["p"]
		var c: Color = l["renk"]
		if l["tur"] == 1:
			ky.draw_rect(Rect2(p - Vector2(2, 1), Vector2(4, 2)), c)
			continue
		var r: float = l["r"]
		c.a = 0.75
		ky.draw_circle(p, r, c)
		for k in 5:
			var a: float = l["a"] + k * 1.3
			ky.draw_circle(p + Vector2.from_angle(a) * r * (0.8 + 0.25 * (k % 3)), r * 0.38, c)
	_leke_ag = ky.ag()
	_lekeler.draw_mesh(_leke_ag, null)

func _isik_gorunur(l: PointLight2D) -> bool:
	return _goruntu_alani.grow(128.0 * l.texture_scale).has_point(l.position)

func _gorunur(p: Vector2) -> bool:
	return _goruntu_alani.has_point(p)

func _varliklari_ciz(kim: Node2D) -> void:
	if kim != _varlik:
		return
	var c := Kayit.new()
	var h = dunya.harita
	# kaplar
	for k in dunya.kaplar:
		var kp: Vector2 = h.merkez(k["p"])
		if not _gorunur(kp):
			continue
		var r := Rect2(kp - Vector2(11, 9), Vector2(22, 18))
		c.draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.35))
		c.draw_rect(r, Color("#3b342b") if not k["acik"] else Color("#24201b"))
		c.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color("#4e463a") if not k["acik"] else Color("#2c2721"))
		c.draw_line(Vector2(kp.x, r.position.y + 5), Vector2(kp.x, r.end.y - 2), Color(0, 0, 0, 0.4), 1.0)
		if not k["acik"]:
			var parilti := 0.35 + 0.3 * sin(_zaman * 3.0 + kp.x * 0.05)
			c.draw_circle(kp + Vector2(0, -1), 2.0, Color(P.KUM, parilti))
	for pi in _pil_isiklari:
		var acik: bool = dunya.kaplar[pi[1]]["acik"]
		var yan := fmod(_zaman, 1.2) < 0.6
		(pi[0] as PointLight2D).energy = 0.0 if acik else (1.1 if yan else 0.25)
		pi[0].visible = not acik and _isik_gorunur(pi[0])
		if not acik:
			var pp: Vector2 = h.merkez(dunya.kaplar[pi[1]]["p"])
			c.draw_circle(pp + Vector2(7, -5), 2.5, P.FENER if yan else P.FENER.darkened(0.6))
	# ateşler: varil ve soba
	for ai2 in _ates_isiklari:
		var a: Dictionary = dunya.atesler[ai2[1]]
		var ap: Vector2 = a["p"]
		var kalan: float = a["kalan"]
		var yan2: bool = kalan > 0.0
		var al2: PointLight2D = ai2[0]
		al2.energy = (2.6 + 0.3 * sin(_zaman * 13.0 + ap.x) + 0.06 * sin(_zaman * 29.0)) * clampf(kalan / 12.0, 0.3, 1.0) if yan2 else 0.0
		al2.visible = yan2 and _goruntu_alani.grow(200).has_point(ap)
		if not _gorunur(ap):
			continue
		if yan2:
			# sıcak hale (ısınma alanı kadar)
			for g in 4:
				c.draw_circle(ap, S.ATES_R * (1.0 - g * 0.22), Color(P.ATES, 0.035 + g * 0.02))
		if a["tur"] == "soba":
			c.draw_rect(Rect2(ap - Vector2(11, 9), Vector2(22, 18)), Color("#2b2a28"))
			c.draw_rect(Rect2(ap - Vector2(11, 9), Vector2(22, 18)), Color("#4a4741"), false, 2.0)
			c.draw_line(ap + Vector2(6, -9), ap + Vector2(6, -18), Color("#4a4741"), 4.0)
			c.draw_rect(Rect2(ap + Vector2(-6, -2), Vector2(12, 7)), P.ATES if yan2 else Color(0, 0, 0, 0.6))
		else:
			if a.has("patladi"):                 # patlamış varil: yarılmış gövde
				for pk in 5:
					c.draw_line(ap + Vector2.from_angle(pk * 1.3) * 5.0, ap + Vector2.from_angle(pk * 1.3 + 0.3) * 14.0, Color("#3b2f28"), 4.0)
				continue
			c.draw_circle(ap + Vector2(2, 3), 11.0, Color(0, 0, 0, 0.35))
			c.draw_circle(ap, 10.0, Color("#3b2f28"))
			c.draw_arc(ap, 10.0, 0, TAU, 20, Color("#5a4636"), 2.0)
			c.draw_circle(ap, 6.5, Color("#1a1512"))
		if yan2:
			for f in 4:
				var fa := _zaman * (5.0 + f) + f * 1.7
				var fp := ap + Vector2(cos(fa) * 3.0, -2.0 - f * 2.0 + sin(fa * 1.3) * 1.5)
				c.draw_circle(fp, 4.5 - f * 0.9, P.ATES.lerp(P.FENER, f * 0.25) if a["tur"] == "varil" else Color(0, 0, 0, 0))
			if kalan < 20.0 and fmod(_zaman, 0.8) < 0.4:
				c.draw_arc(ap, 15.0, 0, TAU * kalan / 20.0, 18, Color(P.ATES, 0.7), 1.5)
		else:
			c.draw_circle(ap + Vector2(-2, 1), 2.0, Color("#3a3633"))
			c.draw_circle(ap + Vector2(2, -1), 1.6, Color("#3a3633"))
	# tezgâh ve telsiz
	for b in h.binalar:
		if b["guvenli"] and b["tezgah"] != Vector2i(-1, -1):
			var tp: Vector2 = h.merkez(b["tezgah"])
			if _gorunur(tp):
				c.draw_rect(Rect2(tp - Vector2(15, 10), Vector2(30, 20)), Color("#4a3d2e"))
				c.draw_rect(Rect2(tp - Vector2(15, 10), Vector2(30, 5)), Color("#5f4f3b"))
				c.draw_line(tp + Vector2(-8, 2), tp + Vector2(2, -2), P.SOLUK, 2.0)
				c.draw_circle(tp + Vector2(8, 3), 3.0, P.SOLUK.darkened(0.3))
	var tl: Vector2 = h.telsiz
	if _gorunur(tl):
		c.draw_rect(Rect2(tl - Vector2(10, 8), Vector2(20, 16)), Color("#2f3a40"))
		c.draw_line(tl + Vector2(6, -8), tl + Vector2(10, -22), P.SOLUK, 1.5)
		if dunya.faz == "yol":
			c.draw_circle(tl + Vector2(-4, 0), 2.5, P.FENER if fmod(_zaman, 1.0) < 0.5 else P.FENER.darkened(0.6))
	# barikatlar
	for bi in dunya.barikatlar:
		var cp: Vector2 = h.merkez(Vector2i(bi % S.W, bi / S.W))
		if not _gorunur(cp):
			continue
		var oran: float = dunya.barikatlar[bi] / S.BARIKAT_CAN
		var dikey: bool = S.kati(h.t(bi % S.W, bi / S.W - 1))
		var n := 1 + int(ceil(oran * 2.0))
		for j in n:
			var o := -8.0 + j * 8.0
			var a := cp + (Vector2(o, -14) if dikey else Vector2(-14, o))
			var b2 := cp + (Vector2(o + 3, 14) if dikey else Vector2(14, o + 3))
			c.draw_line(a + Vector2(1, 2), b2 + Vector2(1, 2), Color(0, 0, 0, 0.4), 6.0)
			c.draw_line(a, b2, Color("#6b5a45"), 5.0)
			c.draw_line(a, b2, Color("#7d6a52"), 1.5)
	# yerdeki eşya
	for y in dunya.yerler:
		var yp: Vector2 = y["p"]
		if _gorunur(yp):
			_esya_ciz(c, yp, y["tur"], y["n"])
	# çalan saatler
	for st in dunya.saatler:
		var sp: Vector2 = st["p"] + Vector2(sin(_zaman * 60.0) * 1.5, 0)
		if _gorunur(sp):
			for hk in 2:
				var hr := fmod(_zaman * 1.6 + hk * 0.5, 1.0)
				c.draw_arc(sp, 12.0 + hr * 46.0, 0, TAU, 32, Color(P.FENER, 0.5 * (1.0 - hr)), 2.0)
			_saat_ciz(c, sp)
	# zombiler
	for z in dunya.zombiler:
		if _gorunur(z.p):
			_zombi_ciz(c, z)
	# oyuncular
	for o in dunya.oyuncular:
		if not o.olu and not o.bindi:
			_oyuncu_ciz(c, o)
	# izler
	for iz in _izler:
		var a2: float = 1.0 - iz["t"] / 0.09
		var d: Vector2 = (iz["b"] as Vector2) - (iz["a"] as Vector2)
		c.draw_line(iz["a"] + d * 0.15, iz["b"], Color(P.FENER, a2 * 0.55), 2.0)
		c.draw_line(iz["a"] + d * 0.5, iz["b"], Color(1, 1, 1, a2 * 0.8), 1.0)
	for pc in _parcacik:
		if pc["t"] < 0.0:
			continue
		var k2: float = 1.0 - pc["t"] / pc["omur"]
		if pc.has("yay"):
			c.draw_arc(pc["p"] - Vector2.from_angle(pc["yay"]) * 30.0, 30.0, pc["yay"] - 0.8, pc["yay"] + 0.8, 10, Color(P.KUM, k2 * 0.7), 3.0)
		elif pc.has("halka"):    # dışa yayılan ince halka
			c.draw_circle(pc["p"], pc["r"] * (1.0 - k2 * 0.8), Color(pc["renk"], k2 * 0.1))
			c.draw_arc(pc["p"], pc["r"] * (1.0 - k2 * 0.8), 0, TAU, 40, Color(pc["renk"], k2 * 0.7), 3.0)
		else:
			c.draw_circle(pc["p"], pc["r"] * (0.5 + 0.5 * k2), Color(pc["renk"], k2))
	# helikopter
	if dunya.faz == "inis":
		var hp: Vector2 = h.tahliye
		c.draw_circle(hp, S.PIST_R, Color(P.KUM, 0.08))
		c.draw_arc(hp, S.PIST_R, 0, TAU, 48, Color(P.KUM, 0.5), 2.0)
	c.bas(_varlik)

func _esya_ciz(c, p: Vector2, tur: String, n: int) -> void:
	var nab := 0.5 + 0.5 * sin(_zaman * 4.0 + p.x * 0.1)
	c.draw_circle(p, 13.0, Color(P.KUM, 0.06 + 0.06 * nab))
	c.draw_circle(p + Vector2(1, 3), 8.0, Color(0, 0, 0, 0.3))
	match tur:
		"tabanca":
			c.draw_rect(Rect2(p - Vector2(7, 5), Vector2(14, 10)), Color("#4b5440"))
			c.draw_rect(Rect2(p - Vector2(7, 5), Vector2(14, 3)), Color("#606b52"))
		"fisek":
			for i in 3:
				c.draw_rect(Rect2(p + Vector2(-7 + i * 5, -5), Vector2(4, 10)), Color("#b0703a"))
				c.draw_rect(Rect2(p + Vector2(-7 + i * 5, 2), Vector2(4, 3)), P.FENER.darkened(0.2))
		"tufek":
			c.draw_rect(Rect2(p - Vector2(5, 8), Vector2(10, 16)), Color("#3d4636"))
			c.draw_rect(Rect2(p - Vector2(3, 10), Vector2(6, 4)), P.FENER.darkened(0.3))
		"ok":
			for i in mini(n, 3):
				var kay := Vector2(-3 + i * 4, i * 2)
				c.draw_line(p + kay + Vector2(-8, 6), p + kay + Vector2(7, -7), Color("#9a8261"), 2.0)
				c.draw_line(p + kay + Vector2(-8, 6), p + kay + Vector2(-5, 3), P.KUM, 3.0)
		"sargi":
			c.draw_circle(p, 6.0, P.KUM)
			c.draw_circle(p, 2.5, P.KUM.darkened(0.3))
		"parca":
			for i in 6:
				c.draw_line(p, p + Vector2.from_angle(i * TAU / 6.0) * 7.0, P.SOLUK, 3.0)
			c.draw_circle(p, 4.0, P.SOLUK.darkened(0.2))
		"pil":
			c.draw_circle(p, 16.0, Color(P.FENER, 0.08 + 0.1 * nab))
			c.draw_rect(Rect2(p - Vector2(6, 9), Vector2(12, 18)), Color("#2b2f33"))
			c.draw_rect(Rect2(p - Vector2(6, 9), Vector2(12, 6)), P.FENER.darkened(0.1))
			c.draw_rect(Rect2(p - Vector2(2, 11), Vector2(4, 2)), P.SOLUK)
		"saat":
			_saat_ciz(c, p)
		"tahta":
			c.draw_line(p + Vector2(-9, -3), p + Vector2(9, -5), Color("#7d6a52"), 4.0)
			c.draw_line(p + Vector2(-9, 4), p + Vector2(9, 2), Color("#6b5a45"), 4.0)
		"silah":
			var uz := 26.0 if n == 3 else 22.0
			c.draw_circle(p, 16.0, Color(P.FENER, 0.08 + 0.1 * nab))
			if n == S.YAY:
				_yay_ciz(c, p, Vector2.RIGHT, true)
				return
			c.draw_line(p - Vector2(uz * 0.5, 0), p + Vector2(uz * 0.5, 0), Color("#2b2f33"), 5.0)
			c.draw_line(p - Vector2(uz * 0.5, 0), p - Vector2(uz * 0.2, 0), Color("#5a4632"), 6.0)
			c.draw_line(p - Vector2(uz * 0.5, -2), p + Vector2(uz * 0.5, -2), Color(P.SOLUK, 0.6), 1.0)

func _yay_ciz(c, p: Vector2, yon: Vector2, dolu: bool) -> void:
	var yan := yon.orthogonal()
	var uc := p + yon * 8.0
	c.draw_line(p - yon * 9.0, p + yon * 12.0, Color("#5a4632"), 4.0)
	c.draw_polyline([uc + yan * 13.0 - yon * 7.0, uc + yan * 6.0, uc - yan * 6.0, uc - yan * 13.0 - yon * 7.0], Color("#7d6a52"), 3.0)
	var kiris := p - yon * 5.0 if dolu else p + yon * 1.0
	c.draw_polyline([uc + yan * 13.0 - yon * 7.0, kiris, uc - yan * 13.0 - yon * 7.0], Color(P.KUM, 0.8), 1.0)
	if dolu:
		c.draw_line(kiris, p + yon * 16.0, P.KUM, 1.6)

func _saat_ciz(c, p: Vector2) -> void:
	for s in [-1.0, 1.0]:
		c.draw_circle(p + Vector2(s * 5.0, -7.0), 3.5, P.FENER.darkened(0.25))
	c.draw_circle(p, 8.0, P.FENER.darkened(0.45))
	c.draw_circle(p, 6.0, P.KUM)
	c.draw_line(p, p + Vector2(0, -4.5), P.GECE_0, 1.5)
	c.draw_line(p, p + Vector2(3.0, 1.5), P.GECE_0, 1.5)

func _zombi_ciz(c, z) -> void:
	var r: float = z.r
	var yon := Vector2.RIGHT
	var o = dunya._en_yakin_oyuncu(z.p)
	if z.durum == 2 and o != null:
		yon = (o.p - z.p).normalized()
	elif z.gez != Vector2.ZERO:
		yon = z.gez
	var sal := sin(z.adim * 0.12) * 0.35
	var cilt: Color = [P.ZOMBI_CILT, P.KOSUCU_CILT, P.IRI_CILT, P.YAGMACI_CILT, P.CIGIRTKAN, P.AYAZ][z.tur]
	if z.tur == S.YAGMACI:
		# sırt çantası ve içindeki pilin ışığı
		var arka: Vector2 = z.p - yon * r * 0.7
		c.draw_rect(Rect2(arka - Vector2(8, 8), Vector2(16, 16)), Color("#3d3428"))
		c.draw_circle(arka, 3.0, P.FENER if fmod(_zaman, 1.2) < 0.6 else P.FENER.darkened(0.5))
	c.draw_circle(z.p + Vector2(2, 4), r * 1.05, Color(0, 0, 0, 0.35))
	if z.tur == S.AYAZ:              # sırtından buz dikenleri çıkar, çevresi soğuk ışır
		c.draw_circle(z.p, r + 9.0, Color(P.AYAZ, 0.10 + 0.05 * sin(_zaman * 3.0 + z.id)))
		for k in 7:
			var by: Vector2 = (-yon).rotated((k - 3) * 0.42)
			var bo: Vector2 = by.orthogonal() * 3.0
			c.draw_colored_polygon([z.p + by * r * 0.8 + bo, z.p + by * (r + 7.0 + 3.0 * (k % 2)), z.p + by * r * 0.8 - bo], Color(P.AYAZ, 0.85))
	if z.ciglik > 0.0:               # bağırmaya hazırlanıyor: daralan halka
		var ho: float = z.ciglik / S.CIGLIK_HAZIR
		c.draw_arc(z.p, r + 6.0 + 26.0 * ho, 0, TAU, 32, Color(P.CIGIRTKAN, 0.9), 2.5)
	elif z.ofke > 0.0:
		c.draw_arc(z.p, r + 3.0, 0, TAU, 16, Color(P.ALARM, 0.6), 1.5)
	# kollar (öne uzanır)
	var yan := yon.orthogonal()
	var kol := r * (1.25 if z.tur == 1 else 1.0)
	for s in [-1.0, 1.0]:
		var omuz: Vector2 = z.p + yan * s * r * 0.75
		var el: Vector2 = omuz + yon.rotated(s * sal * 0.5) * kol + yan * s * 2.0
		c.draw_line(omuz, el, P.ZOMBI, 5.0 if z.tur != 2 else 8.0)
		c.draw_circle(el, 3.0 if z.tur != 2 else 4.5, cilt.darkened(0.25))
	c.draw_circle(z.p, r, P.ZOMBI)
	c.draw_arc(z.p, r - 1.0, yon.angle() - 1.2, yon.angle() + 1.2, 10, Color(cilt, 0.35), 2.0)
	c.draw_circle(z.p + yon * r * 0.35, r * 0.52, cilt)
	c.draw_circle(z.p + yon * r * 0.45 + yan * r * 0.12, r * (0.12 if z.tur != S.CIGIRTKAN else 0.3), Color(0, 0, 0, 0.6))
	if z.donuk:
		# buz kabuğu: çözülürken çatlaklar büyür, kabuk titrer
		var tit: Vector2 = Vector2(sin(_zaman * 50.0), 0) * z.coz * 1.6
		c.draw_circle(z.p + tit, r + 4.0, Color(P.AYAZ, 0.42 - 0.18 * z.coz))
		c.draw_arc(z.p + tit, r + 4.0, 0, TAU, 9, Color(1, 1, 1, 0.75), 1.6)
		c.draw_line(z.p + tit + Vector2(-r * 0.6, -r * 0.5), z.p + tit + Vector2(-r * 0.1, -r * 0.9), Color(1, 1, 1, 0.8), 2.0)
		for ck in 5:
			var cy := Vector2.from_angle(z.id + ck * 1.26)
			c.draw_line(z.p + cy * 3.0, z.p + cy.rotated(0.3) * (r + 3.0) * z.coz, Color(P.GECE_2, 0.9), 1.6)
	if z.parlama > 0.0:
		c.draw_circle(z.p, r + 1.0, Color(1, 1, 1, z.parlama * 5.0))

func _oyuncu_ciz(c, o) -> void:
	var renk: Color = P.KUM if o.no == 1 else P.BUZ
	var r := S.OYUNCU_R
	c.draw_circle(o.p + Vector2(2, 4), r * 1.1, Color(0, 0, 0, 0.4))
	if o.dustu:
		c.draw_set_transform(o.p, o.yon.angle(), Vector2(1.4, 0.8))
		c.draw_circle(Vector2.ZERO, r, renk.darkened(0.35))
		c.draw_set_transform(Vector2.ZERO)
		var oran: float = o.kanama / S.DUSME_SURE
		c.draw_arc(o.p, r + 8.0, -PI * 0.5, -PI * 0.5 + TAU * oran, 32, P.ALARM, 3.0)
		return
	var yon: Vector2 = o.yon
	var yan := yon.orthogonal()
	# silah
	var uz: float = [10.0, 18.0, 24.0, 28.0, 20.0][o.silah]
	var el: Vector2 = o.p + yon * 8.0 + yan * 4.0
	if o.silah == 0:
		var sal: float = 0.0 if o.bekleme <= 0.0 else (o.bekleme / 0.42) * 1.6 - 0.8
		c.draw_line(el, el + yon.rotated(-sal) * 22.0, Color("#545b62"), 4.0)
	elif o.silah == S.YAY:
		_yay_ciz(c, el + yon * 6.0, yon, o.sarjor[S.YAY] > 0)
	else:
		c.draw_line(el - yon * 4.0, el + yon * uz, Color("#1b1f23"), 5.0 if o.silah != 1 else 4.0)
		c.draw_line(el - yon * 4.0, el + yon * uz, Color(P.SOLUK, 0.5), 1.0)
	c.draw_circle(o.p, r, renk.darkened(0.5))
	c.draw_arc(o.p, r - 1.0, yon.angle() - 1.6, yon.angle() + 1.6, 12, renk.darkened(0.2), 3.0)
	c.draw_circle(o.p - yon * 1.5, r * 0.55, Color("#2a221c") if o.no == 1 else Color("#1d2630"))
	if o.son_hasar < 0.15:
		c.draw_circle(o.p, r + 1.0, Color(P.ALARM, 0.6))

## Duvarların üstü ve ön yüzü varlıkların üstüne çizilmez; etkileşim halkası, yön okları burada.
func _ustu_ciz(kim: Node2D) -> void:
	if kim != _ust:
		return
	for o in dunya.oyuncular:
		if o.etk_sure > 0.0 and o.ayakta():
			var h: Dictionary = dunya.etkilesim_hedefi(o)
			if not h.is_empty() and h["sure"] > 0.0:
				var oran: float = clampf(o.etk_sure / h["sure"], 0.0, 1.0)
				_ust.draw_arc(o.p + Vector2(0, -26), 9.0, -PI * 0.5, -PI * 0.5 + TAU * oran, 24, P.KUM, 3.0)
		if o.sargi_sure > 0.0:
			var oran2: float = 1.0 - o.sargi_sure / S.SARGI_SURE
			_ust.draw_arc(o.p + Vector2(0, -26), 9.0, -PI * 0.5, -PI * 0.5 + TAU * oran2, 24, P.BUZ, 3.0)

# ------------------------------------------------------------------ zemin

class Zemin extends Node2D:
	var h

	func _ready() -> void:
		queue_redraw()

	func _hs(x: int, y: int) -> float:
		var v := sin(x * 127.1 + y * 311.7) * 43758.5453
		return v - floor(v)

	func _draw() -> void:
		var T := S.T
		draw_rect(Rect2(-2000, -2000, S.W * T + 4000, S.H * T + 4000), P.GECE_0)
		for y in S.H:
			for x in S.W:
				var tt: int = h.t(x, y)
				var r := Rect2(x * T, y * T, T, T)
				var q := _hs(x, y)
				match tt:
					S.ASFALT, S.ARABA:
						draw_rect(r, P.GECE_2.lightened(q * 0.04))
						if q > 0.86:
							draw_line(r.position + Vector2(q * 20, 6), r.position + Vector2(q * 20 + 9, 14), P.GECE_1, 1.0)
					S.KALDIRIM:
						draw_rect(r, P.GECE_3.lightened(q * 0.03))
						draw_rect(r, P.GECE_2.lightened(0.02), false, 1.0)
					S.IC, S.KAPI:
						draw_rect(r, P.IC_ZEMIN.lightened(q * 0.03))
						for k in 4:
							draw_line(r.position + Vector2(0, k * 8), r.position + Vector2(T, k * 8), P.IC_CIZGI, 1.0)
					S.CIM, S.AGAC:
						draw_rect(r, P.CIM.lightened(q * 0.04))
					S.PIST:
						draw_rect(r, P.PIST)
					S.DUVAR:
						draw_rect(r, P.GECE_1)
		# sokak şeritleri: uzun asfalt koşularının ortası
		for y in S.H:
			for x in S.W:
				if h.t(x, y) == S.ASFALT and h.t(x, y - 2) == S.KALDIRIM and h.t(x, y + 2) == S.KALDIRIM and x % 2 == 0:
					draw_rect(Rect2(x * T + 4, y * T + T * 0.5 - 1, 14, 2), Color(P.SOLUK, 0.18))
				if h.t(x, y) == S.ASFALT and h.t(x - 2, y) == S.KALDIRIM and h.t(x + 2, y) == S.KALDIRIM and y % 2 == 0:
					draw_rect(Rect2(x * T + T * 0.5 - 1, y * T + 4, 2, 14), Color(P.SOLUK, 0.18))
		# kapı eşikleri
		for y in S.H:
			for x in S.W:
				if h.t(x, y) == S.KAPI:
					var dikey: bool = S.kati(h.t(x, y - 1))
					var r2 := Rect2(x * T, y * T, T, T)
					if dikey:
						draw_rect(Rect2(r2.position + Vector2(0, 2), Vector2(4, T - 4)), P.GECE_4)
						draw_rect(Rect2(r2.position + Vector2(T - 4, 2), Vector2(4, T - 4)), P.GECE_4)
					else:
						draw_rect(Rect2(r2.position + Vector2(2, 0), Vector2(T - 4, 4)), P.GECE_4)
						draw_rect(Rect2(r2.position + Vector2(2, T - 4), Vector2(T - 4, 4)), P.GECE_4)
		# arabalar
		var renkler := [P.ARABA, Color("#33292d"), Color("#29342d"), Color("#36322a")]
		for y in S.H:
			for x in S.W:
				if h.t(x, y) != S.ARABA:
					continue
				var yatay: bool = h.t(x + 1, y) == S.ARABA and h.t(x - 1, y) != S.ARABA
				var dikey2: bool = h.t(x, y + 1) == S.ARABA and h.t(x, y - 1) != S.ARABA
				if not yatay and not dikey2:
					continue
				var rr := Rect2(x * T + 3, y * T + 5, T * 2 - 6, T - 10) if yatay else Rect2(x * T + 5, y * T + 3, T - 10, T * 2 - 6)
				var rk: Color = renkler[int(_hs(x, y) * 4.0) % 4]
				draw_rect(Rect2(rr.position + Vector2(3, 4), rr.size), Color(0, 0, 0, 0.4))
				draw_rect(rr, rk)
				var cam := rr.grow(-4)
				if yatay:
					draw_rect(Rect2(cam.position.x + cam.size.x * 0.22, cam.position.y, cam.size.x * 0.5, cam.size.y), P.ARABA_CAM.darkened(0.2))
					draw_rect(Rect2(cam.position.x + cam.size.x * 0.32, cam.position.y + 1, cam.size.x * 0.3, cam.size.y - 2), rk.lightened(0.08))
				else:
					draw_rect(Rect2(cam.position.x, cam.position.y + cam.size.y * 0.22, cam.size.x, cam.size.y * 0.5), P.ARABA_CAM.darkened(0.2))
					draw_rect(Rect2(cam.position.x + 1, cam.position.y + cam.size.y * 0.32, cam.size.x - 2, cam.size.y * 0.3), rk.lightened(0.08))
				draw_rect(rr, rk.lightened(0.12), false, 1.0)
		# ağaçlar
		for y in S.H:
			for x in S.W:
				if h.t(x, y) == S.AGAC:
					var m := Vector2((x + 0.5) * T, (y + 0.5) * T)
					var rr2 := 17.0 + _hs(x, y) * 5.0
					draw_circle(m + Vector2(4, 6), rr2, Color(0, 0, 0, 0.35))
					draw_circle(m, rr2, P.AGAC)
					draw_circle(m + Vector2(-3, -3), rr2 * 0.7, P.AGAC_IC)
					draw_circle(m + Vector2(-5, -6), rr2 * 0.35, P.AGAC_IC.lightened(0.06))
		# pist işareti
		var tp: Vector2 = h.tahliye
		draw_arc(tp, 62.0, 0, TAU, 48, Color(P.SOLUK, 0.5), 3.0)
		draw_rect(Rect2(tp + Vector2(-22, -26), Vector2(8, 52)), Color(P.SOLUK, 0.5))
		draw_rect(Rect2(tp + Vector2(14, -26), Vector2(8, 52)), Color(P.SOLUK, 0.5))
		draw_rect(Rect2(tp + Vector2(-14, -4), Vector2(28, 8)), Color(P.SOLUK, 0.5))
		# duvarların ön yüzü (aşağı bakan yüz) ve üst kenar ışığı: yükseklik hissi
		for y in S.H:
			for x in S.W:
				if h.t(x, y) != S.DUVAR:
					continue
				var r3 := Rect2(x * T, y * T, T, T)
				if h.t(x, y + 1) != S.DUVAR:
					draw_rect(Rect2(r3.position.x, r3.end.y - 9, T, 9), Color("#1a2430"))
					draw_rect(Rect2(r3.position.x, r3.end.y, T, 4), Color(0, 0, 0, 0.35))
				if h.t(x, y - 1) != S.DUVAR:
					draw_rect(Rect2(r3.position, Vector2(T, 2)), P.GECE_4)
				if h.t(x - 1, y) != S.DUVAR:
					draw_rect(Rect2(r3.position, Vector2(2, T)), P.GECE_4.darkened(0.3))
				if h.t(x + 1, y) != S.DUVAR:
					draw_rect(Rect2(r3.position + Vector2(T - 2, 0), Vector2(2, T)), P.GECE_4.darkened(0.3))
