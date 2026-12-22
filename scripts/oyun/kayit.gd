extends RefCounted
## Çizim kaydı: draw_* çağrılarını tek üçgen listesinde toplar. Her daire ve çokgen tek tek çizilince ekran kartına
## her karede yüzlerce küçük iş gidiyor ve web'de kare hızı düşüyordu; kayıt tek çizimdir.
## Köşeler hazır birim şekillerden tek dönüşümle üretilir: GDScript döngüsü web'de pahalıdır.

static var _birim := {}          # köşe sayısı -> birim dairenin üçgenleri
const KARE := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
static var _kare := PackedVector2Array(KARE)

var v := PackedVector2Array()
var r := PackedColorArray()
var _d := Transform2D.IDENTITY
var _donuk := false              # çizim dönüşümü birimden farklı


func draw_set_transform(p: Vector2, aci: float = 0.0, olcek: Vector2 = Vector2.ONE) -> void:
	_d = Transform2D(aci, olcek, 0.0, p)
	_donuk = _d != Transform2D.IDENTITY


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


func draw_rect(k: Rect2, renk: Color, dolu := true, kalin := 1.0) -> void:
	if dolu:
		_koy(Transform2D(Vector2(k.size.x, 0), Vector2(0, k.size.y), k.get_center()) * _kare, renk)
		return
	var h := maxf(kalin, 1.0) * 0.5
	draw_rect(Rect2(k.position - Vector2(h, h), Vector2(k.size.x + h * 2.0, h * 2.0)), renk)
	draw_rect(Rect2(Vector2(k.position.x - h, k.end.y - h), Vector2(k.size.x + h * 2.0, h * 2.0)), renk)
	draw_rect(Rect2(k.position + Vector2(-h, h), Vector2(h * 2.0, k.size.y - h * 2.0)), renk)
	draw_rect(Rect2(Vector2(k.end.x - h, k.position.y + h), Vector2(h * 2.0, k.size.y - h * 2.0)), renk)


func draw_line(a: Vector2, b: Vector2, renk: Color, kalin: float = 1.0, _yumusak := false) -> void:
	var d := b - a
	_koy(Transform2D(d, d.normalized().orthogonal() * maxf(kalin, 1.0), (a + b) * 0.5) * _kare, renk)


func draw_polyline(pts: PackedVector2Array, renk: Color, kalin: float = 1.0, _yumusak := false) -> void:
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
		ust = us
		alt = al
	_koy(u, renk)


func draw_arc(p: Vector2, yc: float, a0: float, a1: float, n: int, renk: Color, kalin: float = 1.0, _yumusak := false) -> void:
	var u := PackedVector2Array()
	var ic := (yc - maxf(kalin, 1.0) * 0.5) / yc
	var dis := (yc + maxf(kalin, 1.0) * 0.5) / yc
	var o := Vector2.from_angle(a0) * yc
	for i in range(1, n):
		var w := Vector2.from_angle(lerpf(a0, a1, float(i) / (n - 1))) * yc
		u.append_array([p + o * dis, p + w * dis, p + w * ic, p + o * dis, p + w * ic, p + o * ic])
		o = w
	_koy(u, renk)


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
