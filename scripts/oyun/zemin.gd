extends Node2D
## Haritanın zemini: 512'lik parçalar hâlinde, yaklaşıldıkça bir kez dokuya pişirilir; sonra bedeli yoktur. Bu yüzden ayrıntı
## burada boldur: her malzemenin dokusu gölgelendiriciyle (pütür, çatlak, kar, tahta damarı), üstüne ay ışığı gölgeleri ve
## nesneler. Hepsini tek seferde pişirmek tablette ekran kartını kilitliyordu; hazırlık karelere bölünür.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Kayit = preload("res://scripts/oyun/kayit.gd")

const DOKU := """
shader_type canvas_item;
render_mode unshaded;
uniform int tur = 0;      // 0 asfalt, 1 kaldırım, 2 tahta, 3 çim, 4 duvar üstü, 5 düz (yalnız pütür)
uniform float kar = 1.0;
varying vec2 w;
void vertex() { w = VERTEX; }
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fb(vec2 p) { return n(p) * 0.5 + n(p * 2.03 + 7.1) * 0.27 + n(p * 4.1 + 3.7) * 0.15 + n(p * 8.3) * 0.08; }
float catlak(vec2 p) {     // hücre sınırına uzaklık
	vec2 i = floor(p), f = fract(p);
	float a = 9.0, b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + vec2(h(i + g), h(i + g + 19.7)) - f);
		if (d < a) { b = a; a = d; } else if (d < b) b = d;
	}
	return b - a;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float buyuk = fb(w / 150.0), ince = h(floor(w)), isik = 1.0;
	float kabart = fb(w / 9.0) - fb((w + vec2(1.6, 1.6)) / 9.0);      // ay ışığı sol üstten
	if (tur == 0) {
		isik = 0.80 + buyuk * 0.42 + (ince - 0.5) * 0.10 + kabart * 0.35;
		float k = catlak(w / 74.0 + fb(w / 24.0) * 0.5);
		isik *= mix(1.0, 0.62, (1.0 - smoothstep(0.012, 0.045, k)) * smoothstep(0.46, 0.60, n(w / 210.0)));
		float islak = smoothstep(0.60, 0.72, fb(w / 95.0 + 40.0));
		c = mix(c, c * vec3(0.68, 0.78, 0.94), islak * 0.7);          // ıslak, koyu parça
		isik += islak * smoothstep(0.62, 0.72, n(w / vec2(30.0, 7.0))) * 0.30;
	} else if (tur == 1) {
		vec2 t = w / 16.0;
		t.x += mod(floor(t.y), 2.0) * 0.5;
		vec2 f = fract(t);
		float kenar = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		isik = 0.84 + h(floor(t)) * 0.17 + buyuk * 0.22 + (ince - 0.5) * 0.07 + kabart * 0.22;
		isik *= mix(0.68, 1.0, smoothstep(0.015, 0.075, kenar));
		isik += (1.0 - smoothstep(0.07, 0.15, min(f.x, f.y))) * smoothstep(0.03, 0.08, kenar) * 0.12;
	} else if (tur == 2) {
		float s = floor(w.y / 8.0);
		float x = w.x + h(vec2(s, 3.0)) * 90.0;
		vec2 kt = vec2(floor(x / 58.0), s);
		float y = fract(w.y / 8.0), ek = fract(x / 58.0) * 58.0;
		isik = 0.72 + h(kt) * 0.36 + (n(vec2(w.x / 26.0, w.y * 0.9 + h(kt) * 40.0)) - 0.5) * 0.34 + buyuk * 0.16;
		isik *= mix(0.52, 1.0, smoothstep(0.0, 0.16, y)) * mix(0.55, 1.0, smoothstep(0.0, 1.6, ek));
		isik += (1.0 - smoothstep(0.14, 0.32, y)) * smoothstep(0.10, 0.18, y) * 0.10;
	} else if (tur == 3) {
		float ot = n(w * vec2(0.55, 0.22) + fb(w / 14.0) * 5.0);
		isik = 0.62 + buyuk * 0.42 + ot * 0.40 + (ince - 0.5) * 0.16 + kabart * 0.55;
		c = mix(c, c * vec3(1.28, 1.10, 0.72), smoothstep(0.50, 0.66, fb(w / 60.0 + 11.0)) * 0.6);   // kuru ot
	} else if (tur == 4) {
		isik = 0.86 + buyuk * 0.20 + (ince - 0.5) * 0.10 + kabart * 0.40;
	} else {
		isik = 0.92 + buyuk * 0.12 + (ince - 0.5) * 0.06;
	}
	c *= isik;
	if (tur != 2 && kar > 0.0) {      // tutunmuş kar: yumuşak kenarlı yığınlar, sol üstü aydınlık
		float ks = fb(w / 120.0 + 70.0) + (fb(w / 17.0) - 0.5) * 0.34;
		float ks2 = fb((w + 4.0) / 120.0 + 70.0) + (fb((w + 4.0) / 17.0) - 0.5) * 0.34;
		float esik = tur == 0 ? 0.68 : (tur == 1 ? 0.63 : (tur == 3 ? 0.58 : 0.50));
		float m = smoothstep(esik, esik + 0.10, ks) * kar;
		vec3 kr = vec3(0.44, 0.52, 0.64) * (0.90 + clamp((ks - ks2) * 3.2, -0.22, 0.22) + (ince - 0.5) * 0.06);
		c = mix(c, kr, m * 0.80);
	}
	COLOR = vec4(c, COLOR.a);
}
"""

## Yerinden oynamayan ışıklar (sokak lambası, güvenli ev) zemine burada işlenir; oyunda yalnız hareketli resimleri aydınlatırlar.
const ISIK := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D ekran : hint_screen_texture, filter_nearest;
uniform vec4 yer[8];      // xy konum, z yarıçap, w güç
uniform vec3 renk[8] : source_color;
uniform int n = 0;
uniform vec3 ortam;
varying vec2 w;
void vertex() { w = VERTEX; }
void fragment() {
	vec3 t = vec3(0.0);
	for (int i = 0; i < n; i++) {
		float r = clamp(1.0 - distance(w, yer[i].xy) / yer[i].z, 0.0, 1.0);
		t += renk[i] * yer[i].w * r * r;
	}
	COLOR = vec4(textureLod(ekran, SCREEN_UV, 0.0).rgb * (1.0 + t / ortam), 1.0);
}
"""
var isiklar: Array = []           # [konum, yarıçap, güç, renk]
const PARCA := 512                # piksel
static var _malzeme := {}
var h
var _g := RandomNumberGenerator.new()
var _b := Rect2i()                # çizilen parçanın karoları (kenar payıyla)
var _evler: Array = []            # parçaya değen binalar [Rect2i, renk]
var _hazir := {}                  # parça -> true
var _is: Array = []               # süren işin kalan adımları
var _vp: SubViewport
var _biten: Array = []            # pişmiş görünümler: çizimi atılacak


## Görünen alan: içinde pişmemiş parça varsa sıradaki adımı yapar. hemen: hepsini şimdi bitirir (oyun başı).
func iste(alan: Rect2, hemen := false) -> void:
	for v in _biten:
		v[1] -= 1
		if v[1] <= 0:
			for c in v[0].get_children():
				c.queue_free()
	_biten = _biten.filter(func(v): return v[1] > 0)
	while true:
		if _is.is_empty() and not _sec(alan):
			return
		(_is.pop_front() as Callable).call()
		if not hemen:
			return


func _sec(alan: Rect2) -> bool:
	var en := Vector2i(-1, -1)
	var ed := INF
	var o := alan.get_center()
	for y in range(maxi(0, int(alan.position.y / PARCA)), mini(ceili(float(S.H * S.T) / PARCA), int(alan.end.y / PARCA) + 1)):
		for x in range(maxi(0, int(alan.position.x / PARCA)), mini(ceili(float(S.W * S.T) / PARCA), int(alan.end.x / PARCA) + 1)):
			var d := o.distance_squared_to(Vector2(x + 0.5, y + 0.5) * PARCA)
			if not _hazir.has(Vector2i(x, y)) and d < ed:
				ed = d
				en = Vector2i(x, y)
	if en.x < 0:
		return false
	_hazir[en] = true
	var n := PARCA / S.T
	_b = Rect2i(en * n, Vector2i(n, n)).grow(2).intersection(Rect2i(0, 0, S.W, S.H))
	_evler.clear()
	for i in h.binalar.size():
		if (h.binalar[i]["r"] as Rect2i).intersects(_b):
			_evler.append([h.binalar[i]["r"], [P.IC_ZEMIN, Color("#5a4433"), Color("#4b4540"), Color("#604a33")][i % 4]])
	_vp = SubViewport.new()
	_vp.size = Vector2i(PARCA, PARCA)
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_is = [_taban, func(): _kat(_yol_isaretleri(), 5, 0.0), func(): _kat(_golge(), -1), func(): _kat(_duvar_yuzu(), 5, 0.0, 2); _kat(_kapilar(), 5, 0.0, 2),
		func(): _kat(_arabalar(), -1, 0.0, 2); _kat(_direkler(), -1, 0.0, 2); _kat(_agaclar(), -1, 0.0, 2), _aydinlat.bind(en), _goster.bind(en)]
	return true


func _aydinlat(en: Vector2i) -> void:
	var alan := Rect2(Vector2(en * PARCA), Vector2.ONE * PARCA)
	var yer := []
	var renk := PackedVector3Array()
	for i in isiklar:
		if alan.grow(i[1]).has_point(i[0]) and yer.size() < 8:
			yer.append(Vector4(i[0].x, i[0].y, i[1], i[2]))
			renk.append(Vector3(i[3].r, i[3].g, i[3].b))
	if yer.is_empty():
		return
	if not _malzeme.has("isik"):
		_malzeme["isik"] = Shader.new()
		_malzeme["isik"].code = ISIK
	var m := ShaderMaterial.new()
	m.shader = _malzeme["isik"]
	m.set_shader_parameter("yer", yer)
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("n", yer.size())
	m.set_shader_parameter("ortam", Vector3(P.ORTAM.r, P.ORTAM.g, P.ORTAM.b))
	var k := Kayit.new()
	k.draw_rect(alan, Color.WHITE)
	var mi := MeshInstance2D.new()
	mi.mesh = k.ag()
	mi.material = m
	mi.z_index = 3
	_vp.add_child(mi)


func _goster(en: Vector2i) -> void:
	add_child(_vp)
	_vp.canvas_transform = Transform2D(0.0, -Vector2(en * PARCA))
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_biten.append([_vp, 3])
	for i in 4:                   # dörde bölünür: her çeyrek yalnız kendine değen ışıkları hesaplar
		var sp := Sprite2D.new()
		sp.texture = _vp.get_texture()
		sp.centered = false
		sp.region_enabled = true
		sp.region_rect = Rect2(Vector2(i % 2, i / 2) * PARCA * 0.5, Vector2.ONE * PARCA * 0.5)
		sp.position = Vector2(en * PARCA) + sp.region_rect.position
		sp.region_rect.size = sp.region_rect.size.min(Vector2(S.W * S.T, S.H * S.T) - sp.position)      # harita dışı orman kalır
		if sp.region_rect.size.x <= 0.0 or sp.region_rect.size.y <= 0.0:
			sp.free()
			continue
		add_child(sp)


func _taban() -> void:
	var T := S.T
	var k := []
	for i in 6:
		k.append(Kayit.new())
	k[5].draw_rect(Rect2(_b.position * T, _b.size * T), P.GECE_0)
	for y in range(_b.position.y, _b.end.y):
		for x in range(_b.position.x, _b.end.x):
			var r := Rect2(x * T, y * T, T, T)
			match h.t(x, y):
				S.ASFALT, S.ARABA:
					k[0].draw_rect(r, P.ASFALT)
				S.KALDIRIM:
					k[1].draw_rect(r, P.KALDIRIM)
				S.IC, S.KAPI:
					k[2].draw_rect(r, _ahsap(x, y))
				S.CIM, S.AGAC:
					k[3].draw_rect(r, P.CIM)
				S.PIST:
					k[1].draw_rect(r, P.PIST)
				S.DUVAR:
					k[4].draw_rect(r, P.DUVAR_UST)
	for i in [5, 0, 1, 2, 3, 4]:
		_kat(k[i], i, 1.0, 1 if i == 4 else 0)      # duvar gölgenin üstünde


func _kat(k, tur: int, kar := 0.0, z := 0) -> void:
	if k.v.is_empty():
		return
	var m := MeshInstance2D.new()
	m.mesh = k.ag()
	if tur >= 0:
		var ad := "%d %d" % [tur, int(kar)]
		if not _malzeme.has(ad):
			if not _malzeme.has("g"):
				_malzeme["g"] = Shader.new()
				_malzeme["g"].code = DOKU
			_malzeme[ad] = ShaderMaterial.new()
			_malzeme[ad].shader = _malzeme["g"]
			_malzeme[ad].set_shader_parameter("tur", tur)
			_malzeme[ad].set_shader_parameter("kar", kar)
		m.material = _malzeme[ad]
	m.z_index = z
	_vp.add_child(m)


static func _hs(x: int, y: int) -> float:
	var v := sin(x * 127.1 + y * 311.7) * 43758.5453
	return v - floor(v)


## Her binanın döşemesi biraz farklı renkte.
func _ahsap(x: int, y: int) -> Color:
	for e in _evler:
		if (e[0] as Rect2i).has_point(Vector2i(x, y)):
			return e[1]
	return P.IC_ZEMIN


## Ay ışığının sağ alta düşürdüğü yumuşak gölgeler ve duvar dibi karartısı.
func _golge():
	var c := Kayit.new()
	var T := S.T
	for i in 9:
		var kay := Vector2(2.2, 2.9) * float(i + 1)
		for y in range(_b.position.y, _b.end.y):
			for x in range(_b.position.x, _b.end.x):
				var t: int = h.t(x, y)
				if t == S.DUVAR and h.t(x + 1, y + 1) != S.DUVAR or t == S.DUVAR and (h.t(x, y + 1) != S.DUVAR or h.t(x + 1, y) != S.DUVAR):
					c.draw_rect(Rect2(Vector2(x * T, y * T) + kay, Vector2(T, T)), Color(0.01, 0.02, 0.05, 0.085))
	for y in range(_b.position.y, _b.end.y):
		for x in range(_b.position.x, _b.end.x):
			if h.t(x, y) == S.DUVAR:
				var r := Rect2(x * T, y * T, T, T)
				for j in 5:
					c.draw_rect(r.grow(2.0 + j * 2.5), Color(0.01, 0.02, 0.05, 0.045))
	return c


func _yol_isaretleri():
	var c := Kayit.new()
	var T := S.T
	var boya := Color(P.SERIT, 0.55)
	for y in range(_b.position.y, _b.end.y):
		for x in range(_b.position.x, _b.end.x):
			if h.t(x, y) != S.ASFALT:
				continue
			if h.t(x, y - 2) == S.KALDIRIM and h.t(x, y + 2) == S.KALDIRIM and x % 2 == 0:
				c.draw_rect(Rect2(x * T + 2, y * T + T * 0.5 - 1.5, 22, 3), Color(boya, 0.30 + 0.28 * _hs(x, y)))
			if h.t(x - 2, y) == S.KALDIRIM and h.t(x + 2, y) == S.KALDIRIM and y % 2 == 0:
				c.draw_rect(Rect2(x * T + T * 0.5 - 1.5, y * T + 2, 3, 22), Color(boya, 0.30 + 0.28 * _hs(x, y)))
			# bordür: kaldırımın yola bakan kenarı
			for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				if h.t(x + d.x, y + d.y) != S.KALDIRIM:
					continue
				var q := Vector2(x * T, y * T)
				var a := q + Vector2(0 if d.x <= 0 else T, 0 if d.y <= 0 else T)
				var b := a + (Vector2(T, 0) if d.y != 0 else Vector2(0, T))
				var iceri := -Vector2(d) * 1.5
				c.draw_line(a - iceri, b - iceri, P.BORDUR, 3.0)
				c.draw_line(a + iceri, b + iceri, Color(0, 0, 0, 0.35), 3.0)
			# mazgal
			if h.t(x, y - 1) == S.KALDIRIM and _hs(x, y) > 0.95:
				var g := Vector2(x * T + 6, y * T + 4)
				c.draw_rect(Rect2(g, Vector2(20, 9)), Color("#10161d"))
				for i in 5:
					c.draw_rect(Rect2(g + Vector2(1.5 + i * 3.8, 1.5), Vector2(2, 6)), Color("#46535f"))
			if h.t(x, y - 1) == S.ASFALT and _hs(y, x) > 0.988:
				var m := Vector2(x * T + 16, y * T + 16)
				c.draw_circle(m, 11, Color("#141b22"))
				c.draw_circle(m, 9.6, Color("#3d4853"))
				for i in 3:
					c.draw_line(m + Vector2(-7, -4 + i * 4), m + Vector2(7, -4 + i * 4), Color("#26303a"), 1.4)
	# pist işareti
	var tp: Vector2 = h.tahliye
	if not Rect2(_b.position * T, _b.size * T).grow(70.0).has_point(tp):
		return c
	var by := Color(P.SERIT, 0.85)
	c.draw_arc(tp, 62.0, 0, TAU, 64, by, 4.0)
	c.draw_arc(tp, 54.0, 0, TAU, 64, Color(P.FENER, 0.30), 1.5)
	c.draw_rect(Rect2(tp + Vector2(-22, -26), Vector2(8, 52)), by)
	c.draw_rect(Rect2(tp + Vector2(14, -26), Vector2(8, 52)), by)
	c.draw_rect(Rect2(tp + Vector2(-14, -4), Vector2(28, 8)), by)
	return c


## Duvarın yukarıdan görünen kalınlığı: karla kaplı üst, tuğla ön yüz, ışık alan kenar.
func _duvar_yuzu():
	var c := Kayit.new()
	var T := S.T
	for y in range(_b.position.y, _b.end.y):
		for x in range(_b.position.x, _b.end.x):
			if h.t(x, y) != S.DUVAR:
				continue
			var p := Vector2(x * T, y * T)
			var sol: bool = h.t(x - 1, y) != S.DUVAR
			var sag: bool = h.t(x + 1, y) != S.DUVAR
			if h.t(x, y - 1) != S.DUVAR:
				c.draw_rect(Rect2(p, Vector2(T, 2.5)), P.DUVAR_ISIK)
			if sol:
				c.draw_rect(Rect2(p, Vector2(2.5, T)), P.DUVAR_ISIK)
			if sag:
				c.draw_rect(Rect2(p + Vector2(T - 2.5, 0), Vector2(2.5, T)), P.DUVAR_YUZ.darkened(0.25))
			if h.t(x, y + 1) != S.DUVAR:
				var y0 := p.y + T - 12.0
				c.draw_rect(Rect2(p.x, y0, T, 12), P.DUVAR_YUZ.darkened(0.45))
				for s in 3:
					for b in range(-1, 3):
						var bx := p.x + b * 12.0 + (6.0 if s % 2 == 1 else 0.0) + float((x * T) % 12)
						var a0 := maxf(bx, p.x)
						var a1 := minf(bx + 11.0, p.x + T)
						if a1 > a0:
							c.draw_rect(Rect2(a0, y0 + 0.8 + s * 3.8, a1 - a0, 3.0), P.DUVAR_YUZ.lightened((_hs(x * 5 + b, y * 7 + s) - 0.4) * 0.16))
				c.draw_rect(Rect2(p.x, y0 - 1.5, T, 2.0), P.DUVAR_ISIK.darkened(0.12))
	return c


func _kapilar():
	var c := Kayit.new()
	var T := S.T
	var kasa := Color("#7a6248")
	for y in range(_b.position.y, _b.end.y):
		for x in range(_b.position.x, _b.end.x):
			if h.t(x, y) != S.KAPI:
				continue
			var p := Vector2(x * T, y * T)
			var dikey: bool = S.kati(h.t(x, y - 1))
			c.draw_rect(Rect2(p, Vector2(T, T)), Color(0, 0, 0, 0.18))
			for i in 2:       # kasa ve eşik
				var u := i * (T - 5.0)
				c.draw_rect(Rect2(p + (Vector2(0, u) if dikey else Vector2(u, 0)), Vector2(T, 5) if dikey else Vector2(5, T)), kasa.darkened(0.25))
				c.draw_rect(Rect2(p + (Vector2(0, u + 1) if dikey else Vector2(u + 1, 0)), Vector2(T, 1.6) if dikey else Vector2(1.6, T)), kasa)
			# paspas
			var ic := Rect2(p + Vector2(8, 7), Vector2(16, 18))
			c.draw_rect(ic, Color("#4a2f2c"))
			c.draw_rect(ic.grow(-2), Color("#6a4038"), false, 1.0)
	return c


static func yumusak_kutu(r: Rect2, yc: float) -> PackedVector2Array:
	var u := PackedVector2Array()
	for i in 4:
		var m: Vector2 = [Vector2(r.end.x - yc, r.end.y - yc), Vector2(r.position.x + yc, r.end.y - yc), r.position + Vector2(yc, yc), Vector2(r.end.x - yc, r.position.y + yc)][i]
		for j in 5:
			u.append(m + Vector2.from_angle(i * PI * 0.5 + j * PI * 0.125) * yc)
	return u


func _arabalar():
	var c := Kayit.new()
	var T := S.T
	for y in range(_b.position.y, _b.end.y):
		for x in range(_b.position.x, _b.end.x):
			if h.t(x, y) != S.ARABA:
				continue
			var yatay: bool = h.t(x + 1, y) == S.ARABA and h.t(x - 1, y) != S.ARABA
			var dikey: bool = h.t(x, y + 1) == S.ARABA and h.t(x, y - 1) != S.ARABA
			if not yatay and not dikey:
				continue
			var o := Vector2((x + (1.0 if yatay else 0.5)) * T, (y + (0.5 if yatay else 1.0)) * T)
			var q := _hs(x, y)
			var renk: Color = P.ARABALAR[int(q * 97.0) % P.ARABALAR.size()]
			for i in 5:
				c.draw_colored_polygon(yumusak_kutu(Rect2(o + Vector2(2, 3) * i * 0.7 - (Vector2(30, 12) if yatay else Vector2(12, 30)), Vector2(60, 24) if yatay else Vector2(24, 60)), 6), Color(0.01, 0.02, 0.05, 0.13))
			c.draw_set_transform(o, (0.0 if yatay else PI * 0.5) + (PI if q > 0.5 else 0.0))
			_araba(c, renk, q)
			c.draw_set_transform(Vector2.ZERO)
	return c


## Burnu +x yönünde, 60x24.
func _araba(c, renk: Color, q: float) -> void:
	for t in [Vector2(-17, -12), Vector2(17, -12), Vector2(-17, 12), Vector2(17, 12)]:
		c.draw_rect(Rect2(t - Vector2(5, 2), Vector2(10, 4)), Color("#0b0e12"))
	c.draw_colored_polygon(yumusak_kutu(Rect2(-30, -12, 60, 24), 6), renk.darkened(0.45))
	c.draw_colored_polygon(yumusak_kutu(Rect2(-29, -11, 58, 22), 5), renk)
	c.draw_colored_polygon(yumusak_kutu(Rect2(-28, -10, 56, 9), 4), renk.lightened(0.10))      # ışık alan yan
	c.draw_line(Vector2(13, -7), Vector2(27, -6), renk.darkened(0.3), 1.0)
	c.draw_line(Vector2(13, 7), Vector2(27, 6), renk.darkened(0.3), 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(12, -9.5), Vector2(6, -7.5), Vector2(6, 7.5), Vector2(12, 9.5)]), Color("#0f1922"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(11, -8), Vector2(7, -6.5), Vector2(7, 0), Vector2(11, 1)]), Color("#5b7c94"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-21, -8.5), Vector2(-15, -7), Vector2(-15, 7), Vector2(-21, 8.5)]), Color("#16222d"))
	c.draw_rect(Rect2(-14, -9.6, 19, 1.8), Color("#16222d"))
	c.draw_rect(Rect2(-14, 7.8, 19, 1.8), Color("#16222d"))
	c.draw_colored_polygon(yumusak_kutu(Rect2(-15, -7.6, 21, 15.2), 3), renk.lightened(0.16))
	# kar örtüsü
	var kar := Color(0.62, 0.71, 0.84, 0.92)
	if q > 0.35:
		c.draw_colored_polygon(yumusak_kutu(Rect2(-14, -7, 18.0 * q, 13), 3), kar)
		c.draw_circle(Vector2(-25, -4), 3.6, kar)
		c.draw_circle(Vector2(-24, 2), 2.8, kar)
	if q > 0.6:
		c.draw_colored_polygon(yumusak_kutu(Rect2(15, -8, 9, 11), 3), kar)
	for s in [-1.0, 1.0]:
		c.draw_rect(Rect2(27, s * 7.5 - 2, 2.4, 4), Color("#cdd6c8"))
		c.draw_rect(Rect2(-29.6, s * 7.5 - 2, 2.2, 4), Color("#9c2b2e"))
	if int(q * 1000) % 3 == 0:      # kırık cam
		for i in 5:
			var d := Vector2.from_angle(i * 1.3 + q * 6.0)
			c.draw_line(Vector2(9, 1), Vector2(9, 1) + Vector2(d.x * 2.5, d.y * 7.0), Color(0.8, 0.9, 1.0, 0.6), 1.0)


func _direkler():
	var c := Kayit.new()
	for p: Vector2 in h.lambalar:
		if not Rect2(_b.position * S.T, _b.size * S.T).has_point(p):
			continue
		for i in 14:
			c.draw_circle(p + Vector2(1.5, 2.0) * i, 2.2, Color(0.01, 0.02, 0.05, 0.12))
		c.draw_circle(p, 5.5, Color("#151c24"))
		c.draw_circle(p, 4.2, Color("#55636f"))
		c.draw_line(p, p + Vector2(0, 13), Color("#1b242d"), 4.0)
		c.draw_line(p + Vector2(-0.8, 0), p + Vector2(-0.8, 13), Color("#6b7a86"), 1.4)
		c.draw_colored_polygon(yumusak_kutu(Rect2(p + Vector2(-6, 9), Vector2(12, 8)), 3), Color("#2b3641"))
		c.draw_colored_polygon(yumusak_kutu(Rect2(p + Vector2(-4.5, 10.5), Vector2(9, 5)), 2), Color("#f4f1da"))
	return c


## Karlı çam, tepeden. Çevredeki orman da bunu kullanır.
static func cam(c, m: Vector2, r: float, g: RandomNumberGenerator, golge := true) -> void:
	if golge:
		for i in 6:
			c.draw_circle(m + Vector2(2.0, 2.7) * i, r * (1.0 - i * 0.05), Color(0.01, 0.02, 0.05, 0.12))
	var renkler := [P.AGAC, P.AGAC.lerp(P.AGAC_IC, 0.5), P.AGAC_IC, P.AGAC_IC.lightened(0.10)]
	for kat in 4:
		var kr := r * (1.0 - kat * 0.24)
		var uc := 11 - kat
		var a0 := g.randf() * TAU
		var o := m + Vector2(-0.7, -1.0) * kat
		var pts := PackedVector2Array()
		var kar := PackedVector2Array()
		for i in uc * 2:
			var a := a0 + i * PI / uc
			var yr := kr * (g.randf_range(0.92, 1.08) if i % 2 == 0 else 0.70)
			pts.append(o + Vector2.from_angle(a) * yr)
			var isik := clampf(0.55 + 0.45 * Vector2.from_angle(a).dot(Vector2(-0.6, -0.8)), 0.0, 1.0)      # kar rüzgâr alan yüzde
			kar.append(o + Vector2(-0.8, -1.2) + Vector2.from_angle(a) * yr * lerpf(0.42, 0.86, isik))
		c.draw_colored_polygon(pts, renkler[kat])
		if kat < 3:
			c.draw_colored_polygon(kar, Color(0.55, 0.65, 0.78, 0.20 + 0.10 * kat))
	c.draw_circle(m + Vector2(-2.4, -3.6), r * 0.16, Color(0.72, 0.81, 0.92, 0.85))


func _agaclar():
	var c := Kayit.new()
	var T := S.T
	for y in range(_b.position.y, _b.end.y):
		for x in range(_b.position.x, _b.end.x):
			if h.t(x, y) == S.AGAC:
				_g.seed = x * 7919 + y
				cam(c, Vector2((x + 0.5) * T, (y + 0.5) * T), 18.0 + _hs(x, y) * 5.0, _g)
	return c
