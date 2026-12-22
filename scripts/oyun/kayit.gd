extends RefCounted
## Çizim kaydı: draw_* çağrılarını tek üçgen listesinde toplar. Her daire ve çokgen tek tek çizilince ekran kartına
## her karede yüzlerce küçük iş gidiyor ve web'de kare hızı düşüyordu; kayıt tek çizimdir.
## Köşeler hazır birim şekillerden tek dönüşümle üretilir: GDScript döngüsü web'de pahalıdır.

static var _birim := {}          # köşe sayısı -> birim dairenin üçgenleri
const TUY := 0.9                  # yumuşak kenarın genişliği (birim)
const KARE := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
static var _kare := PackedVector2Array(KARE)

var hedef: CanvasItem            # verilirse yazı ve resimden önce o ana kadarki çizim boşaltılır: sıra bozulmaz
var v := PackedVector2Array()
var r := PackedColorArray()
var _d := Transform2D.IDENTITY
var _donuk := false              # çizim dönüşümü birimden farklı


func draw_set_transform(p: Vector2, aci: float = 0.0, olcek: Vector2 = Vector2.ONE) -> void:
	_d = Transform2D(aci, olcek, 0.0, p)
	_donuk = _d != Transform2D.IDENTITY


func _init(c: CanvasItem = null) -> void:
	hedef = c


func _koy(ucgenler: PackedVector2Array, renk: Color) -> void:
	v.append_array(_d * ucgenler if _donuk else ucgenler)
	var c := PackedColorArray()
	c.resize(ucgenler.size())
	c.fill(renk)
	r.append_array(c)


func draw_colored_polygon(pts: PackedVector2Array, renk: Color) -> void:
	var u := PackedVector2Array()
	for i in Geometry2D.triangulate_polygon(pts):
		u.append(pts[i])
	_koy(u, renk)


func draw_circle(p: Vector2, yc: float, renk: Color) -> void:
	var n := clampi(int(yc * 0.4) * 4 + 8, 8, 64)
	if not _birim.has(n):
		var b := PackedVector2Array()
		for i in range(1, n - 1):
			b.append(Vector2.RIGHT)
			b.append(Vector2.from_angle(TAU * i / n))
			b.append(Vector2.from_angle(TAU * (i + 1) / n))
		_birim[n] = b
	_koy(Transform2D(Vector2(yc, 0), Vector2(0, yc), p) * (_birim[n] as PackedVector2Array), renk)


## Kenarı yumuşak daire.
func daire(p: Vector2, yc: float, renk: Color) -> void:
	draw_circle(p, yc, renk)
	if yc < 5.0:
		return
	var n := clampi(int(yc * 0.4) * 4 + 8, 8, 64)
	var o := Vector2.RIGHT
	for i in range(1, n + 1):
		var w := Vector2.from_angle(TAU * i / n)
		_tuy([p + o * yc, p + w * yc, p + w * (yc + TUY), p + o * (yc + TUY)], renk)
		o = w


func draw_dashed_line(a: Vector2, b: Vector2, renk: Color, kalin: float = 1.0, kesik: float = 2.0) -> void:
	var y := (b - a).normalized()
	var son := (b - a).length()
	var k := 0.0
	while k < son:
		draw_line(a + y * k, a + y * minf(k + kesik, son), renk, kalin)
		k += kesik * 2.0


func draw_rect(k: Rect2, renk: Color, dolu := true, kalin := 1.0) -> void:
	if dolu:
		_koy(Transform2D(Vector2(k.size.x, 0), Vector2(0, k.size.y), k.get_center()) * _kare, renk)
		return
	var h := maxf(kalin, 1.0) * 0.5
	draw_rect(Rect2(k.position - Vector2(h, h), Vector2(k.size.x + h * 2.0, h * 2.0)), renk)
	draw_rect(Rect2(Vector2(k.position.x - h, k.end.y - h), Vector2(k.size.x + h * 2.0, h * 2.0)), renk)
	draw_rect(Rect2(k.position + Vector2(-h, h), Vector2(h * 2.0, k.size.y - h * 2.0)), renk)
	draw_rect(Rect2(Vector2(k.end.x - h, k.position.y + h), Vector2(h * 2.0, k.size.y - h * 2.0)), renk)


func draw_line(a: Vector2, b: Vector2, renk: Color, kalin: float = 1.0, yumusak := false) -> void:
	var d := b - a
	var y := d.normalized().orthogonal() * maxf(kalin, 1.0)
	_koy(Transform2D(d, y, (a + b) * 0.5) * _kare, renk)
	if yumusak:
		y *= 0.5
		var s := y.normalized() * TUY
		_tuy([a + y, b + y, b + y + s, a + y + s], renk)
		_tuy([a - y, b - y, b - y - s, a - y - s], renk)


## Yumuşak kenar: [iç, iç, dış, dış]; dışa doğru saydamlaşan ince şerit.
func _tuy(q: Array, renk: Color) -> void:
	var u := PackedVector2Array([q[0], q[1], q[2], q[0], q[2], q[3]])
	v.append_array(_d * u if _donuk else u)
	var s := Color(renk, 0.0)
	r.append_array(PackedColorArray([renk, renk, s, renk, s, s]))


func draw_polyline(pts: PackedVector2Array, renk: Color, kalin: float = 1.0, yumusak := false) -> void:
	var n := pts.size()
	if n < 2:
		return
	var kapali := pts[0].is_equal_approx(pts[n - 1])
	var u := PackedVector2Array()
	var ust := Vector2.ZERO
	var alt := Vector2.ZERO
	for i in n:
		var once := pts[i] - pts[i - 1] if i > 0 else (pts[0] - pts[n - 2] if kapali else pts[1] - pts[0])
		var sonra := pts[i + 1] - pts[i] if i < n - 1 else (pts[1] - pts[0] if kapali else once)
		var y0 := once.normalized().orthogonal()
		var y := (y0 + sonra.normalized().orthogonal()).normalized()
		if y == Vector2.ZERO:
			y = y0
		y *= maxf(kalin, 1.0) * 0.5 / maxf(y.dot(y0), 0.4)
		var us := pts[i] + y
		var al := pts[i] - y
		if i > 0:
			u.append_array([ust, us, al, ust, al, alt])
			if yumusak:
				var s := y0 * TUY
				_tuy([ust, us, us + s, ust + s], renk)
				_tuy([alt, al, al - s, alt - s], renk)
		ust = us
		alt = al
	_koy(u, renk)


func draw_arc(p: Vector2, yc: float, a0: float, a1: float, n: int, renk: Color, kalin: float = 1.0, yumusak := false) -> void:
	var u := PackedVector2Array()
	var ic := (yc - maxf(kalin, 1.0) * 0.5) / yc
	var dis := (yc + maxf(kalin, 1.0) * 0.5) / yc
	var o := Vector2.from_angle(a0) * yc
	for i in range(1, n):
		var w := Vector2.from_angle(lerpf(a0, a1, float(i) / (n - 1))) * yc
		u.append_array([p + o * dis, p + w * dis, p + w * ic, p + o * dis, p + w * ic, p + o * ic])
		if yumusak:
			_tuy([p + o * dis, p + w * dis, p + w * (dis + TUY / yc), p + o * (dis + TUY / yc)], renk)
			_tuy([p + o * ic, p + w * ic, p + w * (ic - TUY / yc), p + o * (ic - TUY / yc)], renk)
		o = w
	_koy(u, renk)


func draw_polygon(pts: PackedVector2Array, renkler: PackedColorArray) -> void:
	if renkler.size() == 1:
		draw_colored_polygon(pts, renkler[0])
		return
	var u := PackedVector2Array()
	for i in Geometry2D.triangulate_polygon(pts):
		u.append(pts[i])
		r.append(renkler[i])
	v.append_array(_d * u if _donuk else u)


func draw_primitive(pts: PackedVector2Array, renkler: PackedColorArray, _uv: PackedVector2Array) -> void:
	v.append_array(_d * pts if _donuk else pts)
	r.append_array(renkler)


func draw_polyline_colors(pts: PackedVector2Array, renkler: PackedColorArray, kalin: float = 1.0, yumusak := false) -> void:
	for i in range(1, pts.size()):
		draw_line(pts[i - 1], pts[i], renkler[i - 1].lerp(renkler[i], 0.5), kalin, yumusak)


# Yazı ve resim üçgen listesine girmez: önce birikeni bas, sonra doğrudan çiz.

func _dogrudan() -> CanvasItem:
	bas(hedef)
	if _donuk:
		hedef.draw_set_transform_matrix(_d)
	return hedef


func _geri() -> void:
	if _donuk:
		hedef.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw_string(f: Font, p: Vector2, m: String, hiza := HORIZONTAL_ALIGNMENT_LEFT, gen := -1.0, boy := 16, renk := Color.WHITE) -> void:
	_dogrudan().draw_string(f, p, m, hiza, gen, boy, renk)
	_geri()


func draw_string_outline(f: Font, p: Vector2, m: String, hiza := HORIZONTAL_ALIGNMENT_LEFT, gen := -1.0, boy := 16, kenar := 1, renk := Color.WHITE) -> void:
	_dogrudan().draw_string_outline(f, p, m, hiza, gen, boy, kenar, renk)
	_geri()


func draw_texture_rect(t: Texture2D, k: Rect2, dose: bool, renk := Color.WHITE) -> void:
	_dogrudan().draw_texture_rect(t, k, dose, renk)
	_geri()


## Kalıcı ağ: değişmeyen şeyler bir kez kurulur, her karede yalnız çizilir.
func ag() -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = r
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## O karelik çizim (hareketli şeyler): tek komut.
func bas(c: CanvasItem) -> void:
	if not v.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), PackedInt32Array(), v, r)
		v = PackedVector2Array()
		r = PackedColorArray()
