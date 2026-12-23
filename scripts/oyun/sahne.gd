extends Node2D
## Dünyanın görüntüsü: zemin (bir kez çizilir), lekeler, varlıklar (her kare), ışıklar ve gölgeler, kamera.
## Yalnız Dunya durumunu okur; kural değiştirmez.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Kayit = preload("res://scripts/oyun/kayit.gd")
const Zemin = preload("res://scripts/oyun/zemin.gd")
const Atlas = preload("res://scripts/oyun/atlas.gd")

const FENER_GUC := 0.82
const KONI := Rect2i(108, 54, 148, 148)      # fener dokusunun dolu yeri (256'lık karede)

var dunya
var kamera: Camera2D
var sarsinti_acik := true
var _pil_isiklari: Array = []      # [PointLight2D, kap indisi]
var _ates_isiklari: Array = []     # [PointLight2D, ateş indisi]
var serbest := false              # menüde kamera dünyayı kendi gezer
var serbest_konum := Vector2.ZERO
var cekim = null                  # ara sahne kamerası: Vector3(x, y, yakınlık); null: oyunun kendi kamerası
var ek := Callable()              # ara sahnede en üste eklenen çizim: (CanvasItem)
var _zemin: Node2D
var _parcalar: Zemin
var _ilk := true
var _suzgec := Light2D.SHADOW_FILTER_PCF5
var _lekeler: Node2D
var _varlik: Node2D
var _ust: Node2D
var _parilti: Node2D              # kendi ışığı olan şeyler: alev, göz, namlu, lamba halesi (toplanır)
var _atlas: SubViewport
var doku: Texture2D
var mont := P.KUM                 # 1. oyuncunun montu (marketten renk alınabilir)
var _mont_pisen := P.KUM
var fener := P.FENER               # 1. oyuncunun fener ışığı (efsane ürünle değişir)
var _ayak: Array = []             # oyuncunun son ayak izleri [konum, açı]
var _ayak_yol := [0.0, 0.0]
var _efekt_t := 0.0               # kor, duman ve nefes doğurma saati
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
		if c != _atlas and c != _orman:
			c.queue_free()
	if _atlas != null and _mont_pisen != mont:
		_atlas.queue_free()
		_atlas = null
	if _atlas == null:
		_mont_pisen = mont
		_atlas = Atlas.pisir(mont)
		add_child(_atlas)
		doku = _atlas.get_texture()
	_ayak.clear()
	_ayak_yol = [0.0, 0.0]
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
	_zemin = Node2D.new()
	add_child(_zemin)
	_orman_ciz()
	_parcalar = Zemin.new()
	_parcalar.h = d.harita
	_zemin.add_child(_parcalar)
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
	_parilti = Node2D.new()
	var topla := CanvasItemMaterial.new()
	topla.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	topla.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_parilti.material = topla
	_parilti.draw.connect(_parilti_ciz.bind(_parilti))
	add_child(_parilti)
	_golgeler()
	for o in d.oyuncular:
		var isik: Color = fener if _fenerler.is_empty() else P.FENER
		var f := PointLight2D.new()
		f.texture = _koni_doku
		f.texture_scale = 4.6
		f.offset = (Vector2(KONI.get_center()) - Vector2(128, 128)) * f.texture_scale
		f.color = isik
		f.energy = FENER_GUC
		f.shadow_enabled = true
		f.shadow_filter = _suzgec
		f.shadow_filter_smooth = 2.0
		f.shadow_color = Color(0, 0, 0, 0.92)
		add_child(f)
		_fenerler.append(f)
		var a := PointLight2D.new()
		a.texture = _yuvarlak_doku
		a.texture_scale = 1.5
		a.color = isik.lerp(Color.WHITE, 0.3)
		a.energy = 0.22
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
		l.texture_scale = 2.2
		l.color = P.LAMBA
		l.energy = 0.52
		l.position = lp + Vector2(0, 13)
		add_child(l)
		_lambalar.append(l)
		if _lambalar.size() % 4 == 2:
			l.set_meta(&"bozuk", true)
	for b in d.harita.binalar:
		if b["guvenli"]:
			var l2 := PointLight2D.new()
			l2.texture = _yuvarlak_doku
			l2.texture_scale = 1.9
			l2.color = P.GUVENLI_LAMBA
			l2.energy = 0.46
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
	for l in _lambalar:
		l.range_item_cull_mask = 2       # zemine işlendi, burada yalnız resimleri aydınlatır
		_parcalar.isiklar.append([l.position, 128.0 * l.texture_scale, l.energy, l.color])
	for pl2 in _pil_isiklari:
		pl2[0].range_item_cull_mask = 2
	_varlik.light_mask = 3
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
	_ilk = true

## Görüntü kademesi: yavaş aygıtta el fenerinin gölgesi yumuşatılmaz (tablette karenin altıda biri buydu).
func kalite(k: int) -> void:
	_suzgec = Light2D.SHADOW_FILTER_PCF5 if k == 0 else Light2D.SHADOW_FILTER_NONE
	for f in _fenerler:
		f.shadow_filter = _suzgec

## Telefonda harita kenarında oyuncu yazıların ve ekran tuşlarının altında kalmasın: kamera kenarı aşar, dışarısı ormandır.
func dokunmatik_pay(acik: bool) -> void:
	var p := Vector2i(420, 230) if acik else Vector2i.ZERO
	kamera.limit_left = -p.x
	kamera.limit_top = -p.y
	kamera.limit_right = S.W * S.T + p.x
	kamera.limit_bottom = S.H * S.T + p.y

## Haritanın çevresi: karlı orman. Dört öbek bir kez resme çizilir, sırayla kullanılır (ağaçlar tek tek çizilince her biri fener ışığını yeniden hesaplatıyordu).
const ORMAN_B := 256
var _orman: SubViewport
func _orman_pisir() -> SubViewport:
	var B := ORMAN_B
	var vp := SubViewport.new()
	vp.size = Vector2i(B, B) * 4      # 2x2 öbek, iki kat sık
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var g := RandomNumberGenerator.new()
	g.seed = 4242
	var k := Kayit.new()
	k.draw_rect(Rect2(0, 0, B * 2, B * 2), P.CIM.darkened(0.25))
	for n in 4:
		for i in 9:
			var m := Vector2(g.randf_range(20, B - 20), g.randf_range(20, B - 20))
			var r := g.randf_range(17.0, 26.0)
			m = m.clamp(Vector2.ONE * r * 1.15, Vector2(B - 10 - r * 0.8, B - 14 - r * 0.8).min(Vector2.ONE * (B - r * 1.15)))      # öbekten taşmaz
			Zemin.cam(k, Vector2(n % 2, n / 2) * B + m, r, g)
	var mi := MeshInstance2D.new()
	mi.mesh = k.ag()
	mi.scale = Vector2(2, 2)
	vp.add_child(mi)
	return vp

func _orman_ciz() -> void:
	var B := ORMAN_B
	if _orman == null:
		_orman = _orman_pisir()
		add_child(_orman)
	var en: int = S.W * S.T
	var boy: int = S.H * S.T
	var disi := [Rect2(-B * 3, -B * 2, en + B * 7, B * 2), Rect2(-B * 3, boy, en + B * 7, B * 3), Rect2(-B * 3, 0, B * 3, boy), Rect2(en, 0, B * 4, boy)]
	for y in range(-B * 2, boy + B * 2, B):
		for x in range(-B * 3, en + B * 3, B):
			var n := posmod(x / B * 7 + y / B * 3, 4)
			for d: Rect2 in disi:         # haritanın altında kalan yer çizilmez
				var kes := d.intersection(Rect2(x, y, B, B))
				if not kes.has_area():
					continue
				var sp := Sprite2D.new()
				sp.texture = _orman.get_texture()
				sp.centered = false
				sp.region_enabled = true
				sp.region_rect = Rect2((Vector2(n % 2, n / 2) * B + kes.position - Vector2(x, y)) * 2.0, kes.size * 2.0)
				sp.scale = Vector2(0.5, 0.5)
				sp.position = kes.position
				_zemin.add_child(sp)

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
	# Koninin boş çevresi kesilir: ışık ve gölge hesabı dokunun kapladığı her noktada yapılıyor, bu üçte biri.
	_koni_doku = ImageTexture.create_from_image(img.get_region(KONI))
	_yuvarlak_doku = ImageTexture.create_from_image(img2)

## Duvar, ağaç ve araba ışığı keser (birleştirilmiş yatay şeritler).
func _golgeler() -> void:
	var h = dunya.harita
	var gecti := {}
	for y in S.H:
		for x in S.W:
			var tt: int = h.t(x, y)
			if tt == S.AGAC:
				var m: Vector2 = h.merkez(Vector2i(x, y))
				var pts := PackedVector2Array()
				for i in 6:
					pts.append(m + Vector2.from_angle(i * TAU / 6.0) * 11.0)
				_occluder(pts)
			elif (tt == S.DUVAR or tt == S.ARABA) and not gecti.has(y * S.W + x):      # olabildiğince büyük dikdörtgenler
				var en := 1
				while x + en < S.W and h.t(x + en, y) == tt and not gecti.has(y * S.W + x + en):
					en += 1
				var boy := 1
				while y + boy < S.H and range(en).all(func(i): return h.t(x + i, y + boy) == tt and not gecti.has((y + boy) * S.W + x + i)):
					boy += 1
				for j in boy:
					for i in en:
						gecti[(y + j) * S.W + x + i] = true
				var r := Rect2(x * S.T, y * S.T, en * S.T, boy * S.T)
				if tt == S.ARABA:
					r = r.grow(-5)
				_occluder(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))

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
			var yon: Vector2 = e["yon"]
			if e["s"] != S.YAY:
				_leke_liste.append({"p": (e["p"] as Vector2) + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14)), "r": 5.0, "a": _rng.randf() * TAU, "renk": Color.WHITE, "h": Atlas.KOVAN})
				_parcacik.append({"p": (e["p"] as Vector2) + yon * 9.0, "v": Vector2.ZERO, "t": 0.0, "omur": 0.07, "renk": P.FENER, "r": 26.0 + 5.0 * guc, "namlu": yon.angle()})
				for i in 3:
					_duman((e["p"] as Vector2) + yon * 10.0, yon.rotated(_rng.randf_range(-0.4, 0.4)) * _rng.randf_range(25, 80), 0.6, 9.0, Color(0.62, 0.66, 0.72, 0.20))
		"vur":
			_parcacik.append({"p": (e["p"] as Vector2) + (e["yon"] as Vector2) * 30.0, "v": Vector2.ZERO, "t": 0.0, "omur": 0.14, "renk": P.KUM, "r": 0.0, "yay": (e["yon"] as Vector2).angle()})
		"isabet":
			for i in 5:
				var v: Vector2 = ((e["yon"] as Vector2).rotated(_rng.randf_range(-0.7, 0.7))) * _rng.randf_range(60, 180)
				_parcacik.append({"p": e["p"], "v": v, "t": 0.0, "omur": _rng.randf_range(0.25, 0.5), "renk": P.KAN.lightened(0.15), "r": _rng.randf_range(1.5, 3.0)})
			if _rng.randf() < 0.5:
				_leke(e["p"] + (e["yon"] as Vector2) * 14.0, _rng.randf_range(5, 9))
		"zombi_oldu":
			_leke(e["p"] + (e["yon"] as Vector2) * 12.0, 13.0 if e["tur"] != 2 else 20.0)
			_leke_liste.append({"p": e["p"], "r": 64.0, "a": (e["yon"] as Vector2).angle() + PI + _rng.randf_range(-0.7, 0.7), "renk": Color.WHITE, "h": Atlas.ceset(e["tur"], _rng.randi() % 6)})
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
			_leke_liste.append({"p": e["p"], "r": 130.0, "a": 0.0, "renk": Color(0.02, 0.02, 0.03, 0.85), "h": Atlas.PUF})
			for i in 9:
				_duman(e["p"], Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(20, 110), _rng.randf_range(1.0, 1.8), 30.0, Color(0.10, 0.10, 0.11, 0.55))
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
	_leke_liste.append({"p": p, "r": r * 3.0, "a": _rng.randf() * TAU, "renk": Color.WHITE, "h": Atlas.KAN + _rng.randi() % 4})
	if _leke_liste.size() > 260:
		_leke_liste.remove_at(0)
	_lekeler.queue_redraw()

func _kivilcim(p: Vector2, n: int, renk: Color) -> void:
	for i in n:
		_parcacik.append({"p": p, "v": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(40, 140), "t": 0.0, "omur": _rng.randf_range(0.15, 0.35), "renk": renk, "r": 1.4, "kor": true})

## Büyüyerek dağılan yumuşak duman; nefes, namlu ve ateş dumanı da budur.
func _duman(p: Vector2, v: Vector2, omur: float, r: float, renk: Color) -> void:
	_parcacik.append({"p": p, "v": v, "t": 0.0, "omur": omur, "renk": renk, "r": r, "duman": true})

func _efektler(delta: float) -> void:
	_efekt_t += delta
	var vur := _efekt_t > 0.16
	if vur:
		_efekt_t = 0.0
		for a in dunya.atesler:
			var ap: Vector2 = a["p"]
			if float(a["kalan"]) > 0.0 and _gorunur(ap):
				_parcacik.append({"p": ap + Vector2(_rng.randf_range(-6, 6), -6), "v": Vector2(_rng.randf_range(-22, 10), _rng.randf_range(-95, -45)), "t": 0.0, "omur": _rng.randf_range(0.5, 1.1), "renk": P.ATES, "r": 1.3, "kor": true})
				if _rng.randf() < 0.45:
					_duman(ap + Vector2(0, -16), Vector2(_rng.randf_range(-34, -8), _rng.randf_range(-60, -34)), 1.7, 13.0, Color(0.30, 0.31, 0.34, 0.20))
	for i in dunya.oyuncular.size():
		var o = dunya.oyuncular[i]
		if not o.ayakta():
			continue
		if vur and fmod(_zaman + i * 0.9, 2.4) < 0.34:       # soğukta nefes
			_duman(o.p + o.yon * 13.0, o.yon * 26.0 + Vector2(-8, -6), 0.9, 6.0, Color(0.80, 0.88, 0.96, 0.17))
		if o.mesafe - _ayak_yol[i] > 25.0:
			_ayak_yol[i] = o.mesafe
			if dunya.disarida(o.p):
				_ayak.append([o.p, o.v.angle()])
				if _ayak.size() > 70:
					_ayak.pop_front()
				_lekeler.queue_redraw()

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
	kamera.position_smoothing_enabled = cekim == null
	if cekim != null:
		kamera.position = Vector2(cekim.x, cekim.y)
		kamera.zoom = Vector2(cekim.z, cekim.z)
		kamera.limit_left = -100000
		kamera.limit_top = -100000
		kamera.limit_right = 100000
		kamera.limit_bottom = 100000
	var vp := get_viewport_rect().size / kamera.zoom
	_goruntu_alani = Rect2(kamera.get_screen_center_position() - vp * 0.5, vp).grow(64)
	_parcalar.iste(_goruntu_alani.grow(260.0), _ilk)
	_ilk = false
	# ışıklar
	for i in dunya.oyuncular.size():
		var o = dunya.oyuncular[i]
		var f: PointLight2D = _fenerler[i]
		var gorunur: bool = not o.olu and not o.bindi
		f.visible = gorunur and not o.dustu
		f.position = o.p + o.yon * 6.0
		f.rotation = o.yon.angle()
		f.energy = FENER_GUC + sin(_zaman * 31.0 + i) * 0.02
		_auralar[i].visible = gorunur
		_auralar[i].position = o.p
		var pa: PointLight2D = _parlamalar[i]
		pa.energy = maxf(pa.energy - delta * 14.0, 0.0)
		pa.visible = pa.energy > 0.01
	for l in _lambalar:
		l.visible = _isik_gorunur(l)
		if l.visible and l.has_meta(&"bozuk"):      # bozuk lamba arada bir titrer
			l.energy = 0.52 * (0.35 if sin(_zaman * 2.1 + l.position.x) > 0.80 and sin(_zaman * 47.0) > -0.2 else 1.0)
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
	_parilti.queue_redraw()
	_ust.queue_redraw()
	_efektler(delta)

# ------------------------------------------------------------------ çizim

func _lekeleri_ciz(kim: Node2D) -> void:
	if kim != _lekeler:
		return   # silinmeyi bekleyen eski düğüm
	var k := Atlas.new()
	for i in _ayak.size():
		k.koy(Atlas.IZ, _ayak[i][0], _ayak[i][1], 19.0, Color(0.03, 0.05, 0.09, 0.42 * float(i + 1) / _ayak.size()))
	for l in _leke_liste:
		k.koy(l["h"], l["p"], l["a"], l["r"], l["renk"])
	_leke_ag = k.ag()
	_lekeler.draw_mesh(_leke_ag, doku)

func _isik_gorunur(l: PointLight2D) -> bool:
	return _goruntu_alani.grow(128.0 * l.texture_scale).has_point(l.position)

func _gorunur(p: Vector2) -> bool:
	return _goruntu_alani.has_point(p)

const GOLGE := Color(0.0, 0.01, 0.03, 0.85)

func _varliklari_ciz(kim: Node2D) -> void:
	if kim != _varlik:
		return
	var c := Atlas.new()
	var h = dunya.harita
	for k in dunya.kaplar:
		var kp: Vector2 = h.merkez(k["p"])
		if _gorunur(kp):
			c.koy(Atlas.PUF, kp + Vector2(3, 4), 0.0, 46.0, GOLGE)
			c.koy(_KAP_ACIK if k["acik"] else _KAP, kp, 0.0, 40.0, Color.WHITE)
	for pi in _pil_isiklari:
		var acik: bool = dunya.kaplar[pi[1]]["acik"]
		(pi[0] as PointLight2D).energy = 0.0 if acik else (1.0 if fmod(_zaman, 1.2) < 0.6 else 0.25)
		pi[0].visible = not acik and _isik_gorunur(pi[0])
	# ateşler: varil ve soba (alevleri parıltı katında)
	for ai2 in _ates_isiklari:
		var a: Dictionary = dunya.atesler[ai2[1]]
		var ap: Vector2 = a["p"]
		var kalan: float = a["kalan"]
		var al2: PointLight2D = ai2[0]
		al2.energy = (0.85 + 0.16 * sin(_zaman * 13.0 + ap.x) + 0.08 * sin(_zaman * 29.0)) * clampf(kalan / 12.0, 0.3, 1.0) if kalan > 0.0 else 0.0
		al2.visible = kalan > 0.0 and _goruntu_alani.grow(200).has_point(ap)
		if not _gorunur(ap):
			continue
		if a.has("patladi"):
			c.koy(_VARIL_YARIK, ap, ap.x, 46.0, Color.WHITE)
			continue
		c.koy(Atlas.PUF, ap + Vector2(4, 5), 0.0, 46.0, GOLGE)
		c.koy(_SOBA if a["tur"] == "soba" else _VARIL, ap, 0.0, 44.0 if a["tur"] == "soba" else 46.0, Color.WHITE)
	# tezgâh ve telsiz
	for b in h.binalar:
		if b["guvenli"] and b["tezgah"] != Vector2i(-1, -1):
			var tp: Vector2 = h.merkez(b["tezgah"])
			if _gorunur(tp):
				c.koy(Atlas.PUF, tp + Vector2(4, 5), 0.0, 54.0, GOLGE)
				c.koy(_TEZGAH, tp, 0.0, 44.0, Color.WHITE)
	if _gorunur(h.telsiz):
		c.koy(Atlas.PUF, h.telsiz + Vector2(3, 5), 0.0, 44.0, GOLGE)
		c.koy(_TELSIZ, h.telsiz, 0.0, 44.0, Color.WHITE)
	# barikatlar
	for bi in dunya.barikatlar:
		var cp: Vector2 = h.merkez(Vector2i(bi % S.W, bi / S.W))
		if not _gorunur(cp):
			continue
		var oran: float = dunya.barikatlar[bi] / S.BARIKAT_CAN
		var dikey: bool = S.kati(h.t(bi % S.W, bi / S.W - 1))
		var n := 1 + int(ceil(oran * 2.0))
		c.koy(Atlas.PUF, cp + Vector2(3, 4), 0.0, 48.0, GOLGE)
		for j in n:
			var o := -9.0 + j * 9.0
			c.koy(_PLAKA, cp + (Vector2(o, 0) if dikey else Vector2(0, o)), (PI * 0.5 if dikey else 0.0) + [0.07, -0.09, 0.05][j % 3], 38.0, Color.WHITE)
	# yerdeki eşya
	for y in dunya.yerler:
		if _gorunur(y["p"]):
			_esya_ciz(c, y["p"], y["tur"], y["n"])
	for st in dunya.saatler:
		if _gorunur(st["p"]):
			c.koy(_SAAT, st["p"] + Vector2(sin(_zaman * 60.0) * 1.5, 0), sin(_zaman * 47.0) * 0.12, 30.0, Color.WHITE)
	for z in dunya.zombiler:
		if _gorunur(z.p):
			_zombi_ciz(c, z)
	for o in dunya.oyuncular:
		if not o.olu and not o.bindi:
			_oyuncu_ciz(c, o)
	for pc in _parcacik:
		if pc["t"] < 0.0 or pc.has("kor") or pc.has("namlu") or pc.has("halka") or pc.has("yay"):
			continue
		var k2: float = 1.0 - pc["t"] / pc["omur"]
		if pc.has("duman"):
			c.koy(Atlas.PUF, pc["p"], pc["t"], pc["r"] * (5.2 - 2.8 * k2), Color(pc["renk"], pc["renk"].a * k2))
		else:
			c.koy(Atlas.DAMLA, pc["p"], 0.0, pc["r"] * (1.2 + 1.2 * k2), Color(pc["renk"], k2 * pc["renk"].a))
	c.bas(_varlik, doku)

static var _KAP := Atlas.esya("kap")
static var _KAP_ACIK := Atlas.esya("kap_acik")
static var _VARIL := Atlas.esya("varil")
static var _VARIL_YARIK := Atlas.esya("varil_yarik")
static var _SOBA := Atlas.esya("soba")
static var _TEZGAH := Atlas.esya("tezgah")
static var _TELSIZ := Atlas.esya("telsiz")
static var _PLAKA := Atlas.esya("plaka")
static var _SAAT := Atlas.esya("saat")

## Kendi ışığı olanlar: karanlıkta da parlar, üst üste toplanır.
func _parilti_ciz(kim: Node2D) -> void:
	if kim != _parilti:
		return
	var c := Atlas.new()
	var h = dunya.harita
	for l in _lambalar:
		if l.visible:
			c.koy(Atlas.NOKTA, l.position, 0.0, 74.0, Color(l.color, 0.9 * l.energy))
	for k in dunya.kaplar:            # aranmamış dolapta hafif parıltı
		if not k["acik"]:
			var kp: Vector2 = h.merkez(k["p"])
			if _gorunur(kp):
				c.koy(Atlas.NOKTA, kp + Vector2(0, 1), 0.0, 15.0, Color(P.KUM, 0.22 + 0.20 * sin(_zaman * 3.0 + kp.x * 0.05)))
	for pi in _pil_isiklari:
		if pi[0].visible:
			c.koy(Atlas.NOKTA, pi[0].position + Vector2(8, -6), 0.0, 34.0, Color(P.FENER, 0.9 * pi[0].energy))
	for ai2 in _ates_isiklari:
		if not ai2[0].visible:
			continue
		var a: Dictionary = dunya.atesler[ai2[1]]
		var ap: Vector2 = a["p"]
		var guc: float = clampf(a["kalan"] / 12.0, 0.4, 1.0)
		var soba: bool = a["tur"] == "soba"
		var agiz := ap + (Vector2(0, 5) if soba else Vector2.ZERO)
		c.koy(Atlas.PUF, ap, 0.0, S.ATES_R * 2.1, Color(P.ATES, 0.16 * guc))
		c.koy(Atlas.NOKTA, agiz, 0.0, 120.0 + 6.0 * sin(_zaman * 17.0), Color(P.ATES, 0.62 * guc))
		for f in 5:
			var fa := _zaman * (7.0 + f * 1.7) + f * 2.1 + ap.x
			var boy := (15.0 if soba else 31.0) * guc * (0.78 + 0.30 * sin(fa)) * (1.0 - 0.10 * f)
			c.uzun(Atlas.ALEV, agiz + Vector2(cos(f * 2.4) * (5.0 if soba else 6.0), -boy * 0.34 + 3.0), sin(fa * 0.6) * 0.16, Vector2(boy * 0.72, boy * 1.25), Color(P.ATES.lerp(P.FENER, f * 0.2), 0.75))
		if a["kalan"] < 20.0 and fmod(_zaman, 0.8) < 0.4:
			c.koy(Atlas.HALKA, ap, 0.0, 44.0, Color(P.ATES, 0.5))
	if _gorunur(h.telsiz) and dunya.faz == "yol" and fmod(_zaman, 1.0) < 0.5:
		c.koy(Atlas.NOKTA, h.telsiz + Vector2(11, -19), 0.0, 24.0, Color(P.ALARM, 0.9))
	for y in dunya.yerler:            # eşya halesi
		if _gorunur(y["p"]):
			var onemli: bool = y["tur"] == "pil" or y["tur"] == "silah"
			c.koy(Atlas.PUF, y["p"], 0.0, 66.0 if onemli else 46.0, Color(P.FENER if onemli else P.KUM, (0.30 if onemli else 0.15) * (0.7 + 0.3 * sin(_zaman * 4.0 + y["p"].x * 0.1))))
	for st in dunya.saatler:
		for hk in 2:
			var hr := fmod(_zaman * 1.6 + hk * 0.5, 1.0)
			c.koy(Atlas.HALKA, st["p"], 0.0, 28.0 + hr * 110.0, Color(P.FENER, 0.55 * (1.0 - hr)))
	for z in dunya.zombiler:
		if z.donuk or not _gorunur(z.p):
			continue
		if z.ciglik > 0.0:               # bağırmaya hazırlanıyor: daralan halka
			c.koy(Atlas.HALKA, z.p, 0.0, (z.r + 6.0 + 26.0 * (z.ciglik / S.CIGLIK_HAZIR)) * 2.4, Color(P.CIGIRTKAN, 0.9))
		if z.tur == S.AYAZ:
			c.koy(Atlas.PUF, z.p, 0.0, 74.0 + 5.0 * sin(_zaman * 3.0 + z.id), Color(P.AYAZ, 0.24))
		if z.durum == 2:                 # kovalayan zombinin gözleri karanlıkta yanar
			var yon := Vector2.from_angle(z.bakis)
			var goz: Vector2 = z.p + yon * z.r * 0.52
			var yan: Vector2 = yon.orthogonal() * z.r * 0.20
			var renk: Color = Color(P.AYAZ, 0.8) if z.tur == S.AYAZ else (Color(P.ALARM, 1.0) if z.ofke > 0.0 else Color(1.0, 0.45, 0.20, 0.75))
			c.koy(Atlas.NOKTA, goz + yan, 0.0, 9.0, renk)
			c.koy(Atlas.NOKTA, goz - yan, 0.0, 9.0, renk)
		if z.tur == S.YAGMACI and fmod(_zaman, 1.2) < 0.6:
			c.koy(Atlas.NOKTA, z.p - Vector2.from_angle(z.bakis) * z.r * 0.85, 0.0, 26.0, Color(P.FENER, 0.8))
	for iz in _izler:
		var a2: float = 1.0 - iz["t"] / 0.09
		var d: Vector2 = (iz["b"] as Vector2) - (iz["a"] as Vector2)
		c.uzun(Atlas.NOKTA, iz["a"] + d * 0.58, d.angle(), Vector2(d.length() * 0.9, 9.0), Color(P.FENER, a2 * 0.8))
		c.uzun(Atlas.DUZ, iz["a"] + d * 0.62, d.angle(), Vector2(d.length() * 0.7, 1.2), Color(1.0, 0.95, 0.8, a2 * 0.8))
	for pc in _parcacik:
		if pc["t"] < 0.0:
			continue
		var k2: float = 1.0 - pc["t"] / pc["omur"]
		if pc.has("kor"):
			c.uzun(Atlas.NOKTA, pc["p"], (pc["v"] as Vector2).angle(), Vector2(7.0 + (pc["v"] as Vector2).length() * 0.09, 5.0), Color(pc["renk"], k2))
		elif pc.has("namlu"):
			c.koy(Atlas.YILDIZ, pc["p"] + Vector2.from_angle(pc["namlu"]) * pc["r"] * 0.32, pc["namlu"], pc["r"] * (0.8 + 0.4 * k2), Color(1.0, 0.86, 0.55, k2))
			c.koy(Atlas.NOKTA, pc["p"], 0.0, pc["r"] * 2.2, Color(P.FENER, k2 * 0.6))
		elif pc.has("halka"):
			c.koy(Atlas.HALKA, pc["p"], 0.0, pc["r"] * (1.0 - k2 * 0.8) * 2.4, Color(pc["renk"], k2 * 0.8))
		elif pc.has("yay"):
			c.uzun(Atlas.HALKA, pc["p"] - Vector2.from_angle(pc["yay"]) * 22.0, pc["yay"], Vector2(62, 78), Color(P.KUM, k2 * 0.22))
	if dunya.faz == "inis":
		c.koy(Atlas.HALKA, h.tahliye, 0.0, S.PIST_R * 2.4, Color(P.KUM, 0.45 + 0.2 * sin(_zaman * 5.0)))
	c.bas(_parilti, doku)

func _esya_ciz(c, p: Vector2, tur: String, n: int) -> void:
	c.koy(Atlas.PUF, p + Vector2(2, 4), 0.0, 34.0, GOLGE)
	if tur == "silah":
		c.koy(Atlas.SILAH + (5 if n == S.YAY else n), p - Vector2(7, 0), 0.0, 66.0, Color.WHITE)
	else:
		c.koy(Atlas.esya(tur), p, 0.0, 36.0 if tur == "tahta" else 31.0, Color.WHITE)

func _zombi_ciz(c, z) -> void:
	var yon := Vector2.ZERO
	var o = dunya._en_yakin_oyuncu(z.p)
	if z.durum == 2 and o != null:
		yon = o.p - z.p
	elif z.durum == 1:
		yon = z.hedef - z.p
	elif z.gez != Vector2.ZERO:
		yon = z.gez
	if yon != Vector2.ZERO and not z.donuk:
		z.bakis = lerp_angle(z.bakis, yon.angle(), 0.16)
	c.koy(Atlas.PUF, z.p + Vector2(3, 5), 0.0, z.r * 3.9, GOLGE)
	c.koy(Atlas.zombi(z.tur, z.id, z.adim), z.p, z.bakis + sin(z.adim * 0.09) * 0.07, Atlas.BIRIM, Color.WHITE)
	if z.donuk:            # buz kabuğu: çözülürken titrer ve saydamlaşır
		var tit: Vector2 = Vector2(sin(_zaman * 50.0), 0) * z.coz * 1.6
		c.koy(Atlas.BUZ, z.p + tit, float(z.id), (z.r + 6.0) * 2.35, Color(1, 1, 1, 1.0 - 0.55 * z.coz))
	if z.parlama > 0.0:
		c.koy(Atlas.DAMLA, z.p, 0.0, z.r * 2.5, Color(1, 1, 1, minf(z.parlama * 5.0, 0.8)))

func _oyuncu_ciz(c, o) -> void:
	var r := S.OYUNCU_R
	var kar := 0
	for i in S.KARAKTERLER.size():
		if S.KARAKTERLER[i]["id"] == o.karakter:
			kar = i
	var hucre: int = Atlas.OYUNCU + ((o.no - 1) * 4 + kar) * Atlas.KARE
	c.koy(Atlas.PUF, o.p + Vector2(3, 5), 0.0, r * 4.2, GOLGE)
	if o.dustu:
		c.koy(Atlas.KAN + 1, o.p, 1.0, 54.0, Color.WHITE)
		c.koy(hucre + 1, o.p, o.yon.angle() + 0.6, Atlas.BIRIM, Color(0.62, 0.60, 0.62))
		return
	var yon: Vector2 = o.yon
	var yan := yon.orthogonal()
	var aci := yon.angle()
	var el: Vector2 = o.p + yon * r * 1.0 + yan * r * 0.30
	if o.silah == 0:
		var sal: float = 0.0 if o.bekleme <= 0.0 else (o.bekleme / 0.42) * 1.6 - 0.8
		c.koy(Atlas.SILAH, el, aci - sal, 58.0, Color.WHITE)
	elif o.silah == S.YAY:
		c.koy(Atlas.SILAH + (5 if o.sarjor[S.YAY] > 0 else 4), el, aci, 58.0, Color.WHITE)
	else:
		c.koy(Atlas.SILAH + o.silah, el - yon * 3.5 * clampf(o.bekleme * 6.0, 0.0, 1.0), aci, 58.0, Color.WHITE)
	c.koy(hucre + (int(o.mesafe * 0.10) % Atlas.KARE), o.p, aci, Atlas.BIRIM, Color.WHITE)
	if o.son_hasar < 0.15:
		c.koy(Atlas.DAMLA, o.p, 0.0, r * 2.6, Color(P.ALARM, 0.55))

## Duvarların üstü ve ön yüzü varlıkların üstüne çizilmez; etkileşim halkası, yön okları burada.
func _ustu_ciz(kim: Node2D) -> void:
	if kim != _ust:
		return
	if ek.is_valid():
		ek.call(_ust)
	if cekim != null:
		return
	for o in dunya.oyuncular:
		if o.dustu and not o.olu:
			_ust.draw_arc(o.p, S.OYUNCU_R + 10.0, -PI * 0.5, -PI * 0.5 + TAU * o.kanama / S.DUSME_SURE, 32, P.ALARM, 3.0)
		if o.etk_sure > 0.0 and o.ayakta():
			var h: Dictionary = dunya.etkilesim_hedefi(o)
			if not h.is_empty() and h["sure"] > 0.0:
				var oran: float = clampf(o.etk_sure / h["sure"], 0.0, 1.0)
				_ust.draw_arc(o.p + Vector2(0, -26), 9.0, -PI * 0.5, -PI * 0.5 + TAU * oran, 24, P.KUM, 3.0)
		if o.sargi_sure > 0.0:
			var oran2: float = 1.0 - o.sargi_sure / S.SARGI_SURE
			_ust.draw_arc(o.p + Vector2(0, -26), 9.0, -PI * 0.5, -PI * 0.5 + TAU * oran2, 24, P.BUZ, 3.0)
