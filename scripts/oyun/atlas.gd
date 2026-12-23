extends RefCounted
## Hareketli her şeyin resmi tek dokuda: zombiler, oyuncular, eşya, ateş, duman, kan. Doku açılışta bir kez çizilir;
## oyunda her nesne tek dörtgen, bütün sahne iki çizim komutudur. Ayrıntı arttı, işlemci yükü azaldı.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Kayit = preload("res://scripts/oyun/kayit.gd")
const Zemin = preload("res://scripts/oyun/zemin.gd")

const H := 128                   # hücre (doku pikseli)
const BIRIM := 64.0              # hücrenin dünyadaki boyu
const SUT := 16
const SAT := 10
const KARE := 6                  # yürüme karesi
# hücre sıraları
const ZOMBI := 0                 # 9 görünüş x 6 kare: yürüyen x3, koşucu x2, iri, yağmacı, çığırtkan, ayaz
const OYUNCU := 54               # (oyuncu 2 x karakter 4) x 6 kare
const CESET := 102               # 9
const ESYA := 111                # aşağıdaki adlar
const ESYALAR := ["tabanca", "fisek", "tufek", "ok", "sargi", "parca", "pil", "saat", "tahta", "kap", "kap_acik", "varil", "varil_yarik", "soba", "tezgah", "telsiz", "plaka"]
const SILAH := 128               # levye, tabanca, pompalı, tüfek, yay, yay (kirişte ok)
const KAN := 134                 # 4
const PUF := 138                 # yumuşak top
const NOKTA := 139               # parlak çekirdek
const YILDIZ := 140              # namlu ateşi
const IZ := 141                  # ayak izi
const KOVAN := 142
const ALEV := 143
const HALKA := 144
const BUZ := 145                 # donmuş zombinin kabuğu
const DAMLA := 146
const DUZ := 147                 # düz beyaz

const KUMAS := [Color("#4d5b46"), Color("#46566b"), Color("#6a5140"), Color("#5f6c78"), Color("#74463f"), Color("#5b584c"), Color("#6b5337"), Color("#5d4768"), Color("#7fa3bd")]
const TUR_YERI := [0, 3, 5, 6, 7, 8]
const TUR_CESIT := [3, 2, 1, 1, 1, 1]

static var _uvler: Array = []
static var _dortgen := PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
static var _bos_i := PackedInt32Array()
static var _bos_f := PackedFloat32Array()

var v := PackedVector2Array()
var r := PackedColorArray()
var u := PackedVector2Array()


static func esya(ad: String) -> int:
	return ESYA + ESYALAR.find(ad)


## Zombinin karesi: aynı türden zombiler farklı giyinir.
static func zombi(tur: int, id: int, adim: float) -> int:
	return ZOMBI + (TUR_YERI[tur] + id % TUR_CESIT[tur]) * KARE + int(adim * 0.085) % KARE


static func ceset(tur: int, id: int) -> int:
	return CESET + TUR_YERI[tur] + id % TUR_CESIT[tur]


func koy(hucre: int, p: Vector2, aci: float, boy: float, renk: Color) -> void:
	v.append_array(Transform2D(aci, Vector2(boy, boy), 0.0, p) * _dortgen)
	r.append_array(PackedColorArray([renk, renk, renk, renk, renk, renk]))
	u.append_array(_uvler[hucre])


## Uzayan parça (mermi izi, alev dili): boyu ve eni ayrı.
func uzun(hucre: int, p: Vector2, aci: float, boy: Vector2, renk: Color) -> void:
	v.append_array(Transform2D(aci, boy, 0.0, p) * _dortgen)
	r.append_array(PackedColorArray([renk, renk, renk, renk, renk, renk]))
	u.append_array(_uvler[hucre])


func bas(c: CanvasItem, doku: Texture2D) -> void:
	if v.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _bos_i, v, r, u, _bos_i, _bos_f, doku.get_rid())
	v = PackedVector2Array()
	r = PackedColorArray()
	u = PackedVector2Array()


func ag() -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = r
	a[Mesh.ARRAY_TEX_UV] = u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Dokuyu çizen görünüm; sahneye eklenir ve orada kalır.
static func pisir(mont := P.KUM) -> SubViewport:
	if _uvler.is_empty():
		var bs := Vector2(1.0 / SUT, 1.0 / SAT)
		var pay := bs * (1.0 / H)
		for i in SUT * SAT:
			var a := Vector2(i % SUT, i / SUT) * bs + pay
			var b := Vector2(i % SUT + 1, i / SUT + 1) * bs - pay
			_uvler.append(PackedVector2Array([a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]))
	var vp := SubViewport.new()
	vp.size = Vector2i(SUT * H, SAT * H)
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Kayit.new()
	for i in 9:
		for k in KARE:
			_yer(c, ZOMBI + i * KARE + k)
			_zombi(c, i, k * TAU / KARE)
		_yer(c, CESET + i)
		_ceset(c, i)
	for o in 2:
		for i in 4:
			for k in KARE:
				_yer(c, OYUNCU + (o * 4 + i) * KARE + k)
				_oyuncu(c, mont if o == 0 else P.BUZ, i, k * TAU / KARE)
	for i in ESYALAR.size():
		_yer(c, ESYA + i)
		_esya(c, ESYALAR[i])
	for i in 6:
		_yer(c, SILAH + i)
		_silah(c, i)
	_kalan(c)
	var mi := MeshInstance2D.new()
	mi.mesh = c.ag()
	vp.add_child(mi)
	return vp


static func _yer(c, i: int) -> void:
	c.draw_set_transform(Vector2(i % SUT + 0.5, i / SUT + 0.5) * H, 0.0, Vector2.ONE * (H / BIRIM))


static func _oval(c, m: Vector2, b: Vector2, renk: Color, aci := 0.0) -> void:
	var p := PackedVector2Array()
	var t := Transform2D(aci, b, 0.0, m)
	for i in 28:
		p.append(t * Vector2.from_angle(i * TAU / 28.0))
	c.draw_colored_polygon(p, renk)


static func _uzuv(c, a: Vector2, b: Vector2, kalin: float, renk: Color) -> void:
	c.draw_circle(a, kalin * 0.5, renk)
	c.draw_circle(b, kalin * 0.5, renk)
	c.draw_line(a, b, renk, kalin)


## Hepsi +x yönüne bakar.
static func _zombi(c, cesit: int, f: float) -> void:
	var tur: int = [0, 0, 0, 1, 1, 2, 3, 4, 5][cesit]
	var r: float = S.ZOMBILER[tur]["r"]
	var cilt: Color = [P.ZOMBI_CILT, P.KOSUCU_CILT, P.IRI_CILT, P.YAGMACI_CILT, P.CIGIRTKAN, P.AYAZ][tur]
	cilt = cilt.lightened(0.12)
	var ku: Color = KUMAS[cesit]
	var koyu := Color("#07090c")
	var s := sin(f)
	for y: float in [-1.0, 1.0]:         # ayaklar
		var ay := Vector2(s * y * r * 0.62 + r * 0.05, y * r * 0.40)
		_uzuv(c, Vector2(-r * 0.05, y * r * 0.34), ay, r * 0.42, ku.darkened(0.62))
		_oval(c, ay + Vector2(r * 0.18, 0), Vector2(r * 0.30, r * 0.19), koyu)
	if tur == S.YAGMACI:           # sırt çantası
		c.draw_colored_polygon(Zemin.yumusak_kutu(Rect2(-r * 1.35, -r * 0.72, r * 0.95, r * 1.44), 3), Color("#2c2419"))
		c.draw_colored_polygon(Zemin.yumusak_kutu(Rect2(-r * 1.25, -r * 0.62, r * 0.75, r * 1.24), 3), Color("#77603f"))
		c.draw_line(Vector2(-r * 0.9, -r * 0.6), Vector2(-r * 0.9, r * 0.6), Color("#4a3a26"), 1.6)
	if tur == S.AYAZ:
		for k in 9:
			var by := Vector2.LEFT.rotated((k - 4) * 0.36)
			var bo := by.orthogonal() * 2.6
			var uz := r + 6.0 + 4.0 * (k % 2)
			c.draw_colored_polygon(PackedVector2Array([by * r * 0.6 + bo, by * uz, by * r * 0.6 - bo]), Color("#7fb2d6"))
			c.draw_colored_polygon(PackedVector2Array([by * r * 0.6 + bo, by * uz, by * r * 0.6]), Color("#e6f6ff"))
	for y: float in [-1.0, 1.0]:         # kollar: biri önde, biri geride
		var omuz := Vector2(r * 0.05, y * r * 0.80)
		var uzan := r * (1.35 if tur != 1 else 1.55) + s * y * r * 0.16
		var el := Vector2(uzan, y * r * (0.50 + 0.10 * s))
		var dirsek := omuz.lerp(el, 0.5) + Vector2(0, y * r * 0.14)
		var ka := r * 0.42
		_uzuv(c, omuz, dirsek, ka + 1.6, koyu)
		_uzuv(c, dirsek, el, ka * 0.8 + 1.4, koyu)
		_uzuv(c, omuz, dirsek, ka, ku.darkened(0.12))
		_uzuv(c, dirsek, el, ka * 0.72, cilt.darkened(0.22))
		for p in 3:
			c.draw_line(el, el + Vector2.from_angle((p - 1) * 0.5 - y * 0.15) * r * 0.34, cilt, 1.7)
	_oval(c, Vector2(-r * 0.10, 0), Vector2(r * 0.66, r * 1.04), koyu)
	_oval(c, Vector2(-r * 0.10, 0), Vector2(r * 0.58, r * 0.96), ku.darkened(0.30))
	_oval(c, Vector2(-r * 0.06, 0), Vector2(r * 0.46, r * 0.86), ku)
	_oval(c, Vector2(r * 0.04, 0), Vector2(r * 0.24, r * 0.72), ku.lightened(0.12))
	# yırtık ve kan
	_oval(c, Vector2(-r * 0.05, r * 0.52), Vector2(r * 0.16, r * 0.20), cilt.darkened(0.35), 0.5)
	_oval(c, Vector2(r * 0.18, -r * 0.45), Vector2(r * 0.20, r * 0.24), P.KAN.darkened(0.15), 0.8)
	_oval(c, Vector2(r * 0.05, -r * 0.62), Vector2(r * 0.09, r * 0.16), P.KAN)
	if cesit == 1:                 # atkı
		_oval(c, Vector2(r * 0.12, 0), Vector2(r * 0.34, r * 0.56), Color("#8a3b36"))
	if tur == 2:                   # iri: omuz kütleleri
		for y: float in [-1.0, 1.0]:
			_oval(c, Vector2(-r * 0.05, y * r * 0.72), Vector2(r * 0.42, r * 0.34), ku.lightened(0.06))
	var bas := Vector2(r * 0.22, 0)
	var br := r * (0.50 if tur != 2 else 0.42)
	c.draw_circle(bas, br + 1.2, koyu)
	c.draw_circle(bas, br, cilt.darkened(0.18))
	_oval(c, bas + Vector2(br * 0.18, 0), Vector2(br * 0.74, br * 0.80), cilt)
	if tur == 1 or cesit == 2:     # kapüşon ya da saç
		_oval(c, bas + Vector2(-br * 0.35, 0), Vector2(br * 0.72, br * 0.96), ku.darkened(0.25) if tur == 1 else Color("#2b2420"))
	elif tur != S.AYAZ:
		_oval(c, bas + Vector2(-br * 0.50, br * 0.15), Vector2(br * 0.48, br * 0.70), Color("#23211d"))
	if tur == S.CIGIRTKAN:         # koca ağız
		_oval(c, bas + Vector2(br * 0.55, 0), Vector2(br * 0.36, br * 0.52), Color("#1a0610"))
		_oval(c, bas + Vector2(br * 0.62, 0), Vector2(br * 0.18, br * 0.30), P.ALARM)
	else:
		_oval(c, bas + Vector2(br * 0.86, 0), Vector2(br * 0.18, br * 0.42), Color("#3a0f10"))
	for y: float in [-1.0, 1.0]:
		c.draw_circle(bas + Vector2(br * 0.52, y * br * 0.40), br * 0.20, Color("#140a08"))
		c.draw_circle(bas + Vector2(br * 0.58, y * br * 0.40), br * 0.11, Color("#ffd9a0"))


static func _ceset(c, cesit: int) -> void:
	var tur: int = [0, 0, 0, 1, 1, 2, 3, 4, 5][cesit]
	var r: float = S.ZOMBILER[tur]["r"]
	var ku: Color = KUMAS[cesit].darkened(0.45)
	var cilt: Color = [P.ZOMBI_CILT, P.KOSUCU_CILT, P.IRI_CILT, P.YAGMACI_CILT, P.CIGIRTKAN, P.AYAZ][tur].darkened(0.40)
	_lekeler(c, 70 + cesit, r * 1.05, Color(P.KAN.darkened(0.35), 0.85))
	for q in [[-0.55, -2.55], [0.55, 2.7], [-0.75, -0.95], [0.8, 1.25]]:     # açılmış kollar, bacaklar
		var a := Vector2(-r * 0.5 if absf(q[1]) > 2.0 else r * 0.25, q[0] * r)
		var b := a + Vector2.from_angle(q[1]) * r * 1.05
		_uzuv(c, a, b, r * 0.42, ku.darkened(0.3) if absf(q[1]) > 2.0 else ku)
		c.draw_circle(b, r * 0.20, Color("#0b0d10") if absf(q[1]) > 2.0 else cilt)
	_oval(c, Vector2(-r * 0.1, 0), Vector2(r * 0.78, r * 0.74), ku.darkened(0.25))
	_oval(c, Vector2(-r * 0.05, 0), Vector2(r * 0.64, r * 0.60), ku)
	c.draw_circle(Vector2(r * 0.86, r * 0.18), r * 0.42, cilt.darkened(0.3))
	c.draw_circle(Vector2(r * 0.90, r * 0.16), r * 0.32, cilt)
	_oval(c, Vector2(r * 0.1, -r * 0.1), Vector2(r * 0.26, r * 0.30), P.KAN.darkened(0.1), 0.6)


static func _oyuncu(c, renk: Color, kar: int, f: float) -> void:
	var r := S.OYUNCU_R
	var s := sin(f)
	var koyu := Color("#0a0c10")
	var mont := renk.darkened(0.30)
	for y: float in [-1.0, 1.0]:
		var ay := Vector2(s * y * r * 0.72, y * r * 0.40)
		_uzuv(c, Vector2(0, y * r * 0.34), ay, r * 0.46, Color("#2c3947"))
		_oval(c, ay + Vector2(r * 0.18, 0), Vector2(r * 0.36, r * 0.22), Color("#15110e"))
	# sırt çantası
	var canta: Color = [Color("#4c5a3f"), Color("#b9c6cc"), Color("#7a5733"), Color("#c8742e")][kar]
	c.draw_colored_polygon(Zemin.yumusak_kutu(Rect2(-r * 1.18, -r * 0.58, r * 0.80, r * 1.16), 2.6), koyu)
	c.draw_colored_polygon(Zemin.yumusak_kutu(Rect2(-r * 1.10, -r * 0.50, r * 0.66, r * 1.00), 2.2), canta)
	c.draw_line(Vector2(-r * 0.78, -r * 0.46), Vector2(-r * 0.78, r * 0.46), canta.darkened(0.35), 1.2)
	if kar == 1:
		c.draw_rect(Rect2(-r * 0.90, -r * 0.09, r * 0.34, r * 0.18), P.ALARM)
		c.draw_rect(Rect2(-r * 0.82, -r * 0.17, r * 0.18, r * 0.34), P.ALARM)
	for y: float in [-1.0, 1.0]:         # kollar öndeki silahı tutar
		var omuz := Vector2(0, y * r * 0.78)
		var el := Vector2(r * (0.95 if y > 0 else 1.15), y * r * 0.18 + r * 0.30)
		var di := omuz.lerp(el, 0.5) + Vector2(r * 0.1, y * r * 0.26)
		_uzuv(c, omuz, di, r * 0.50 + 1.4, koyu)
		_uzuv(c, di, el, r * 0.42 + 1.4, koyu)
		_uzuv(c, omuz, di, r * 0.50, mont.darkened(0.12))
		_uzuv(c, di, el, r * 0.42, mont)
		c.draw_circle(el, r * 0.23, Color("#3a2f27"))
	_oval(c, Vector2(-r * 0.05, 0), Vector2(r * 0.66, r * 1.02), koyu)
	_oval(c, Vector2(-r * 0.05, 0), Vector2(r * 0.58, r * 0.94), mont.darkened(0.25))
	_oval(c, Vector2(0, 0), Vector2(r * 0.46, r * 0.84), mont)
	_oval(c, Vector2(r * 0.12, 0), Vector2(r * 0.24, r * 0.70), renk.darkened(0.08))
	if renk == P.PILOT:                  # efsane mont: omuzlarda reflektör şeridi
		for y: float in [-1.0, 1.0]:
			c.draw_line(Vector2(-r * 0.42, y * r * 0.62), Vector2(r * 0.36, y * r * 0.62), Color("#f4fbff"), 1.8)
	# baş: karakterin başlığı
	var bas := Vector2(r * 0.10, 0)
	var br := r * 0.52
	c.draw_circle(bas, br + 1.1, koyu)
	c.draw_circle(bas + Vector2(br * 0.12, 0), br * 0.92, Color("#d9ab84"))
	match kar:
		0:        # bekçi: siperli şapka
			_oval(c, bas + Vector2(br * 0.72, 0), Vector2(br * 0.52, br * 0.76), Color("#1d2733"))
			c.draw_circle(bas - Vector2(br * 0.1, 0), br * 0.92, Color("#2f4056"))
			c.draw_circle(bas - Vector2(br * 0.18, 0), br * 0.62, Color("#40566f"))
			c.draw_rect(Rect2(bas + Vector2(br * 0.42, -br * 0.18), Vector2(br * 0.26, br * 0.36)), P.FENER)
		1:        # hemşire: toplanmış saç, beyaz başlık
			c.draw_circle(bas + Vector2(-br * 0.75, 0), br * 0.42, Color("#5a3524"))
			c.draw_circle(bas - Vector2(br * 0.12, 0), br * 0.86, Color("#6b4230"))
			_oval(c, bas + Vector2(br * 0.10, 0), Vector2(br * 0.30, br * 0.80), Color("#eef3f5"))
			c.draw_circle(bas + Vector2(br * 0.12, 0), br * 0.15, P.ALARM)
		2:        # marangoz: sarı baret
			_oval(c, bas + Vector2(br * 0.24, 0), Vector2(br * 1.02, br * 0.92), Color("#a87418"))
			c.draw_circle(bas, br * 0.90, Color("#e0a32e"))
			c.draw_rect(Rect2(bas + Vector2(-br * 0.8, -br * 0.14), Vector2(br * 1.6, br * 0.28)), Color("#f4c860"))
		3:        # kurye: turuncu bere
			c.draw_circle(bas - Vector2(br * 0.1, 0), br * 0.94, Color("#a8481f"))
			c.draw_circle(bas - Vector2(br * 0.16, 0), br * 0.74, Color("#df6f34"))
			c.draw_circle(bas - Vector2(br * 0.2, 0), br * 0.26, Color("#f3e3cf"))


static func _kutu(c, r: Rect2, yc: float, renk: Color) -> void:
	c.draw_colored_polygon(Zemin.yumusak_kutu(r, yc), renk)


## Eşya hücresi dünyada 40 birim genişliğinde basılır: çizimler buna göre büyük tutulur.
static func _esya(c, ad: String) -> void:
	var koyu := Color("#0c0f13")
	match ad:
		"tabanca":
			_kutu(c, Rect2(-13, -9, 26, 18), 2, koyu)
			_kutu(c, Rect2(-12, -8, 24, 16), 2, Color("#5d6b48"))
			_kutu(c, Rect2(-12, -8, 24, 6), 2, Color("#7d8d62"))
			for i in 5:
				c.draw_circle(Vector2(-8 + i * 4, 3), 1.6, Color("#e0b25a"))
		"fisek":
			for i in 3:
				var q := Vector2(-10 + i * 7.5, -10)
				_kutu(c, Rect2(q - Vector2.ONE, Vector2(7, 21)), 1.5, koyu)
				_kutu(c, Rect2(q, Vector2(5, 19)), 1.2, Color("#c04a34"))
				c.draw_rect(Rect2(q + Vector2(0, 13), Vector2(5, 6)), Color("#e6bb62"))
				c.draw_rect(Rect2(q + Vector2(1, 1), Vector2(1.2, 11)), Color("#e58a72"))
		"tufek":
			_kutu(c, Rect2(-8, -13, 16, 27), 2, koyu)
			_kutu(c, Rect2(-7, -8, 14, 21), 2, Color("#4b5943"))
			c.draw_rect(Rect2(-7, -4, 14, 2), Color("#37422f"))
			c.draw_rect(Rect2(-5, -1, 3, 11), Color("#66775a"))
			for i in 3:
				_kutu(c, Rect2(-5.5 + i * 4, -13, 3, 7), 1.2, Color("#e0b25a"))
		"ok":
			for i in 3:
				var k := Vector2(-5 + i * 6, i * 2 - 2)
				c.draw_line(k + Vector2(-12, 11), k + Vector2(10, -11), koyu, 3.6)
				c.draw_line(k + Vector2(-12, 11), k + Vector2(10, -11), Color("#b89a6c"), 2.0)
				c.draw_line(k + Vector2(-12, 11), k + Vector2(-7, 6), Color("#e05a4e"), 4.2)
				c.draw_line(k + Vector2(8, -9), k + Vector2(12, -13), Color("#dbe6ee"), 3.4)
		"sargi":
			c.draw_circle(Vector2.ZERO, 11.5, koyu)
			c.draw_circle(Vector2.ZERO, 10.4, Color("#efe9da"))
			for i in 3:
				c.draw_arc(Vector2.ZERO, 8.6 - i * 2.3, 0.3 * i, TAU * 0.9 + 0.3 * i, 24, Color("#c3b9a2"), 1.1)
			c.draw_rect(Rect2(-1.8, -5.5, 3.6, 11), P.ALARM)
			c.draw_rect(Rect2(-5.5, -1.8, 11, 3.6), P.ALARM)
		"parca":
			for i in 8:
				c.draw_line(Vector2.ZERO, Vector2.from_angle(i * TAU / 8.0) * 12.0, koyu, 6.4)
			for i in 8:
				c.draw_line(Vector2.ZERO, Vector2.from_angle(i * TAU / 8.0) * 11.0, Color("#93a5b1"), 4.6)
			c.draw_circle(Vector2.ZERO, 8.0, Color("#aebdc7"))
			c.draw_circle(Vector2(-1, -1.4), 5.6, Color("#d3dee5"))
			c.draw_circle(Vector2.ZERO, 3.4, Color("#273039"))
		"pil":
			_kutu(c, Rect2(-8, -14, 16, 29), 2.6, koyu)
			_kutu(c, Rect2(-7, -11, 14, 25), 2.2, Color("#2f3a45"))
			_kutu(c, Rect2(-7, -11, 14, 10), 2.2, Color("#ffbf4d"))
			c.draw_rect(Rect2(-3, -14, 6, 3), Color("#dfe8ee"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(1.5, -1), Vector2(-4, 6), Vector2(-0.5, 6), Vector2(-1.5, 12), Vector2(4, 4), Vector2(0.5, 4)]), Color("#ffe39a"))
			c.draw_rect(Rect2(-5.4, -9, 1.8, 20), Color(1, 1, 1, 0.25))
		"saat":
			for y: float in [-1.0, 1.0]:
				c.draw_circle(Vector2(y * 7, -10), 5.0, koyu)
				c.draw_circle(Vector2(y * 7, -10), 4.0, Color("#d9583e"))
				c.draw_line(Vector2(y * 6, 9), Vector2(y * 9, 13), koyu, 3.0)
			c.draw_circle(Vector2.ZERO, 12.4, koyu)
			c.draw_circle(Vector2.ZERO, 11.4, Color("#d9583e"))
			c.draw_circle(Vector2.ZERO, 8.8, Color("#f5ecd6"))
			for i in 12:
				c.draw_circle(Vector2.from_angle(i * TAU / 12.0) * 7.2, 0.7, koyu)
			c.draw_line(Vector2.ZERO, Vector2(0, -6), koyu, 1.7)
			c.draw_line(Vector2.ZERO, Vector2(4.4, 2.2), koyu, 1.7)
		"tahta":
			for i in 3:
				var q := Vector2(-15, -9 + i * 6.5)
				_kutu(c, Rect2(q, Vector2(30, 6)), 1, koyu)
				_kutu(c, Rect2(q + Vector2(1, 0.8), Vector2(28, 4.4)), 1, [Color("#a98457"), Color("#8f6d46"), Color("#b8946a")][i])
				c.draw_line(q + Vector2(3, 3), q + Vector2(25, 2.6), Color("#6d5133"), 0.9)
				c.draw_circle(q + Vector2(4, 2.6), 0.9, Color("#dfe6ea"))
		"plaka":        # barikat tahtası: hücre boyunca uzanır
			_kutu(c, Rect2(-30, -5.4, 60, 10.8), 1.5, koyu)
			_kutu(c, Rect2(-29, -4.4, 58, 8.8), 1.2, Color("#8d6c47"))
			_kutu(c, Rect2(-29, -4.4, 58, 3.2), 1.2, Color("#ac875c"))
			c.draw_line(Vector2(-26, 1), Vector2(20, 1.6), Color("#64492e"), 1.0)
			c.draw_line(Vector2(-10, 3), Vector2(27, 2.8), Color("#64492e"), 0.8)
			for x: float in [-25.0, 25.0]:
				c.draw_circle(Vector2(x, 0), 1.8, Color("#20262c"))
				c.draw_circle(Vector2(x - 0.4, -0.5), 1.1, Color("#d5dee4"))
		"kap", "kap_acik":
			_kutu(c, Rect2(-19, -15, 38, 31), 2.4, koyu)
			_kutu(c, Rect2(-18, -14, 36, 29), 2, Color("#4a3725"))
			if ad == "kap":
				for s in [0, 1]:
					var q := Vector2(-16.5 + s * 17, -7)
					_kutu(c, Rect2(q, Vector2(16, 20)), 1.4, Color("#7d5f3f"))
					_kutu(c, Rect2(q + Vector2(2, 2), Vector2(12, 16)), 1, Color("#927150"))
					c.draw_circle(Vector2(-2.6 + s * 5.2, 3), 1.6, Color("#e9cf8f"))
				_kutu(c, Rect2(-18, -14, 36, 7), 2, Color("#a5835d"))
			else:
				_kutu(c, Rect2(-15.5, -7, 31, 19), 1, Color("#15100b"))
				c.draw_rect(Rect2(-15.5, 1, 31, 1.8), Color("#54402b"))
				_kutu(c, Rect2(-18, -14, 36, 7), 2, Color("#6d553b"))
				_kutu(c, Rect2(-24, -8, 7, 21), 1, Color("#664d33"))
				_kutu(c, Rect2(17, -8, 7, 21), 1, Color("#664d33"))
		"varil", "varil_yarik":
			if ad == "varil_yarik":
				for i in 13:
					c.draw_circle(Vector2.from_angle(i * 2.4) * (i * 1.4), 7.0, Color(0.03, 0.03, 0.04, 0.35))
				for i in 6:
					var d := Vector2.from_angle(i * 1.05)
					c.draw_line(d * 6.0, d.rotated(0.25) * (17.0 + (i % 3) * 3.0), Color("#1a1310"), 7.0)
					c.draw_line(d * 6.0, d.rotated(0.25) * (16.0 + (i % 3) * 3.0), Color("#7a4a30"), 4.6)
				return
			c.draw_circle(Vector2.ZERO, 15.4, koyu)
			c.draw_circle(Vector2.ZERO, 14.4, Color("#7b4630"))
			c.draw_arc(Vector2.ZERO, 13.2, PI * 0.8, PI * 1.8, 24, Color("#c07a50"), 2.0)
			c.draw_arc(Vector2.ZERO, 13.2, -PI * 0.2, PI * 0.8, 24, Color("#50291b"), 2.0)
			c.draw_circle(Vector2.ZERO, 11.0, Color("#130d0a"))
			for i in 5:
				var d2 := Vector2.from_angle(i * 1.9)
				c.draw_line(d2 * 8.0, -d2.rotated(0.5) * 6.0, Color("#4a3322"), 2.6)
				c.draw_line(d2 * 8.0, d2 * 3.0, Color("#73563a"), 1.2)
		"soba":
			_kutu(c, Rect2(-19, -15, 38, 31), 3, koyu)
			_kutu(c, Rect2(-18, -14, 36, 29), 3, Color("#454a4f"))
			_kutu(c, Rect2(-18, -14, 36, 9), 3, Color("#6a7177"))
			c.draw_circle(Vector2(10, -9), 5.4, koyu)
			c.draw_circle(Vector2(10, -9), 4.0, Color("#7f878d"))
			c.draw_circle(Vector2(10, -9), 2.4, Color("#121517"))
			_kutu(c, Rect2(-12, 0, 24, 12), 2, koyu)
			for i in 5:
				c.draw_rect(Rect2(-10 + i * 4.4, 2, 2.4, 8), Color("#2b2f33"))
		"tezgah":
			_kutu(c, Rect2(-26, -17, 52, 34), 2, koyu)
			_kutu(c, Rect2(-25, -16, 50, 32), 2, Color("#84633f"))
			for i in 4:
				c.draw_line(Vector2(-24, -9 + i * 7), Vector2(24, -9 + i * 7), Color("#5f452b"), 1.0)
			_kutu(c, Rect2(-25, -16, 50, 6), 2, Color("#a47e53"))
			c.draw_line(Vector2(-18, 8), Vector2(0, -3), Color("#4a2f1c"), 4.0)
			_kutu(c, Rect2(-3, -8, 9, 7), 1.5, Color("#b9c6cf"))
			c.draw_line(Vector2(8, 10), Vector2(21, 2), Color("#c9d5dd"), 2.6)
			c.draw_circle(Vector2(15, -3), 4.0, Color("#93a5b1"))
			c.draw_circle(Vector2(15, -3), 1.8, Color("#273039"))
		"telsiz":
			_kutu(c, Rect2(-17, -11, 34, 25), 2.4, koyu)
			_kutu(c, Rect2(-16, -10, 32, 23), 2, Color("#4c6157"))
			_kutu(c, Rect2(-16, -10, 32, 7), 2, Color("#6b8578"))
			for i in 4:
				c.draw_line(Vector2(1, 1 + i * 2.8), Vector2(13, 1 + i * 2.8), Color("#22302a"), 1.3)
			c.draw_circle(Vector2(-8, 5), 4.4, Color("#1d2723"))
			c.draw_circle(Vector2(-8, 5), 2.6, Color("#d8dfcf"))
			c.draw_line(Vector2(11, -8), Vector2(17, -28), koyu, 3.0)
			c.draw_line(Vector2(11, -8), Vector2(17, -28), Color("#c7d3d8"), 1.6)
			c.draw_circle(Vector2(17, -28), 1.8, P.ALARM)


## Kabza (0,0), namlu +x. Dünyada 64 birimlik hücreyle, 1:1.
static func _silah(c, i: int) -> void:
	var koyu := Color("#07090b")
	match i:
		0:
			c.draw_line(Vector2(-3, 0), Vector2(20, 0), koyu, 5.0)
			c.draw_line(Vector2(-3, 0), Vector2(19, 0), Color("#b23a35"), 3.2)
			c.draw_line(Vector2(-3, -0.8), Vector2(19, -0.8), Color("#e0726a"), 1.0)
			c.draw_line(Vector2(18, 0), Vector2(22, 5), koyu, 4.4)
			c.draw_line(Vector2(18, 0), Vector2(21.4, 4.4), Color("#c8d2d8"), 2.6)
		1:
			_kutu(c, Rect2(-3, -2.6, 17, 5.2), 1.2, koyu)
			_kutu(c, Rect2(-2, -1.8, 15, 3.6), 1, Color("#4d5a66"))
			c.draw_rect(Rect2(-1, -1.6, 13, 1.1), Color("#93a3af"))
		2:
			_kutu(c, Rect2(-11, -2.8, 12, 5.6), 2, koyu)
			_kutu(c, Rect2(-10, -2, 11, 4), 1.6, Color("#8a5a34"))
			c.draw_rect(Rect2(0, -2.6, 23, 5.2), koyu)
			c.draw_rect(Rect2(1, -1.8, 21, 1.5), Color("#8b9aa5"))
			c.draw_rect(Rect2(1, 0.3, 21, 1.5), Color("#5c6872"))
			_kutu(c, Rect2(8, -2.6, 7, 5.2), 1, Color("#a56d40"))
		3:
			_kutu(c, Rect2(-12, -2.6, 9, 5.2), 1.4, koyu)
			_kutu(c, Rect2(-11, -1.8, 8, 3.6), 1.2, Color("#3f4a3a"))
			_kutu(c, Rect2(-4, -3, 17, 6), 1, koyu)
			_kutu(c, Rect2(-3, -2.2, 15, 4.4), 1, Color("#56644c"))
			c.draw_rect(Rect2(12, -1.5, 15, 3), koyu)
			c.draw_rect(Rect2(12, -0.9, 14, 1.4), Color("#9aa8b2"))
			_kutu(c, Rect2(2, 1, 4, 6.5), 1, Color("#2a3229"))
			c.draw_rect(Rect2(-1, -1.6, 9, 1), Color("#8fa07f"))
		4, 5:
			var uc := Vector2(13, 0)
			var pts := PackedVector2Array()
			for k in 13:
				var a := lerpf(-1.15, 1.15, k / 12.0)
				pts.append(uc + Vector2(cos(a) * 9.0 - 9.0, sin(a) * 16.0))
			c.draw_polyline(pts, koyu, 4.4)
			c.draw_polyline(pts, Color("#a2764a"), 2.8)
			var kiris := Vector2(-3, 0) if i == 5 else Vector2(8, 0)
			c.draw_polyline(PackedVector2Array([pts[0], kiris, pts[12]]), Color("#efe6cf"), 0.9)
			if i == 5:
				c.draw_line(kiris, Vector2(23, 0), koyu, 2.8)
				c.draw_line(kiris, Vector2(22, 0), Color("#d9c39a"), 1.6)
				c.draw_line(Vector2(20, 0), Vector2(24, 0), Color("#e6eef3"), 3.0)


static func _lekeler(c, tohum: int, r: float, renk: Color) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = tohum
	var pts := PackedVector2Array()
	for i in 26:
		pts.append(Vector2.from_angle(i * TAU / 26.0) * r * g.randf_range(0.66, 1.05))
	c.draw_colored_polygon(pts, renk)
	for i in 9:
		var a := g.randf() * TAU
		var u2 := r * g.randf_range(0.9, 1.5)
		c.draw_circle(Vector2.from_angle(a) * u2, r * g.randf_range(0.05, 0.16), renk)
		if i < 4:
			c.draw_line(Vector2.from_angle(a) * r * 0.7, Vector2.from_angle(a) * u2, renk, r * 0.10)


## Kenara doğru sönen top; örtücülük (1 - uzaklık)^us olur.
static func _yumusak(c, us: float) -> void:
	var once := 0.0
	for i in 48:
		var u2 := 1.0 - i / 48.0
		var f := pow(1.0 - u2, us) * 0.96
		c.draw_circle(Vector2.ZERO, 31.0 * u2, Color(1, 1, 1, (f - once) / (1.0 - once)))
		once = f


static func _kalan(c) -> void:
	for i in 4:
		_yer(c, KAN + i)
		_lekeler(c, 11 + i, 19.0, Color(P.KAN.darkened(0.50), 0.72))
		_lekeler(c, 31 + i, 12.0, Color(P.KAN.darkened(0.30), 0.65))
		_oval(c, Vector2(-3, -4), Vector2(4.5, 2.4), Color(P.KAN.lightened(0.15), 0.35), 0.4)
	_yer(c, PUF)
	_yumusak(c, 1.5)
	_yer(c, NOKTA)
	_yumusak(c, 1.0)
	_yer(c, YILDIZ)
	for t in 5:
		var k := 1.0 - t * 0.17
		var pts := PackedVector2Array()
		for i in 16:
			var a := i * TAU / 16.0
			var uz: float = [30.0, 8.0, 17.0, 7.0][i % 4]
			if i == 0:
				uz = 31.0
			pts.append(Vector2.from_angle(a) * uz * k)
		c.draw_colored_polygon(pts, Color(1, 1, 1, 0.24))
	_yer(c, IZ)
	for y: float in [-1.0, 1.0]:
		_oval(c, Vector2(y * 8, y * 7), Vector2(8, 4), Color(1, 1, 1, 0.85))
		_oval(c, Vector2(y * 8 - 9, y * 7), Vector2(4, 3.4), Color(1, 1, 1, 0.85))
	_yer(c, KOVAN)
	_kutu(c, Rect2(-20, -7, 40, 14), 3, Color("#5a4216"))
	_kutu(c, Rect2(-19, -6, 38, 7), 3, Color("#f0c66a"))
	_yer(c, ALEV)            # yukarı (−y) uzanan dil
	for t in 9:
		var k2 := 1.0 - t * 0.095
		var pts2 := PackedVector2Array()
		for i in 25:
			var a2 := i * TAU / 24.0
			var yy := -cos(a2)
			var xx := sin(a2) * (13.0 if yy > 0.0 else 13.0 * pow(1.0 + yy, 0.75))
			pts2.append(Vector2(xx * k2, 13.0 + yy * (15.0 if yy > 0.0 else 41.0) * k2))
		pts2.remove_at(24)
		c.draw_colored_polygon(pts2, Color(1, 1, 1, 0.14))
	_yer(c, HALKA)
	for t in 6:
		c.draw_arc(Vector2.ZERO, 26.0, 0, TAU, 72, Color(1, 1, 1, 0.16), 9.0 - t * 1.5)
	_yer(c, BUZ)
	var g := RandomNumberGenerator.new()
	g.seed = 5
	var kb := PackedVector2Array()
	for i in 11:
		kb.append(Vector2.from_angle(i * TAU / 11.0) * g.randf_range(23.0, 30.0))
	c.draw_colored_polygon(kb, Color(0.62, 0.84, 1.0, 0.42))
	for i in 11:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-4, -6), kb[i], kb[(i + 1) % 11]]), Color(1, 1, 1, [0.05, 0.22, 0.10][i % 3]))
		c.draw_line(kb[i], kb[(i + 1) % 11], Color(0.92, 0.98, 1.0, 0.85), 1.6)
	c.draw_line(Vector2(-16, -10), Vector2(-7, -19), Color(1, 1, 1, 0.9), 3.0)
	c.draw_line(Vector2(-12, -5), Vector2(-3, -14), Color(1, 1, 1, 0.55), 1.6)
	_yer(c, DAMLA)
	c.draw_circle(Vector2.ZERO, 26.0, Color.WHITE)
	_yer(c, DUZ)
	c.draw_rect(Rect2(-32, -32, 64, 64), Color.WHITE)
