extends CanvasLayer
## Telefon ve tablette ekran tuşları. Dokunuşu klavye tuşuna çevirir; oyunun kendi girdi kodu değişmez.
## `duzen` her karede çağrılır: gösterilecek düğmeler [{"ad", "tus"}] ya da gizlemek için [] döner.
## İlk düğme en büyüktür (sağ alt); ötekiler onun çevresine dizilir. İlk dokunuşa kadar hiçbir şey görünmez.

const IZ := &"ekran_tusu"        # ürettiğimiz tuş olaylarının işareti (cihaz no değişirse InputMap eşleşmez)
const R := 92.0                  # çubuğun yarıçapı
const YERLER := [Vector2(-118, -118), Vector2(-282, -92), Vector2(-256, -246), Vector2(-104, -290), Vector2(-424, -84), Vector2(-398, -222)]

## Android tarayıcısında tam ekran ve yatay kilit. Tarayıcı bunu yalnız gerçek dokunuş olayının içinde kabul eder,
## bu yüzden istek oyunun karesinden değil sayfanın `touchend` olayından yapılır. iPhone desteklemez: telefon elle çevrilir.
const TAM_EKRAN := """(()=>{if(window.foDik)return;window.foDik={acik:false};addEventListener('touchend',async()=>{if(!foDik.acik)return;
try{await document.documentElement.requestFullscreen();await screen.orientation.lock('landscape')}catch(e){}},{capture:true,passive:true})})()"""

var yerler := YERLER             # düğmelerin sağ alt köşeden uzaklığı; oyun kendine göre değiştirebilir
var cubuk_gizli := Callable()    # () -> bool: çubuğun yerinde bir liste açık, çubuk çizilmez ve dokunuş almaz
var duzen := Callable()          # () -> Array
var iki_cubuk := Callable()      # () -> bool: sağda 2. oyuncunun çubuğu (ok tuşları)
var cubuk := [KEY_A, KEY_D, KEY_W, KEY_S]   # sol, sağ, yukarı, aşağı (0: yok)
var kos_tusu := 0                # çubuk sonuna kadar itilince basılan tuş
var durak_yeri := Vector2(0.5, 0.0)         # duraklat düğmesi: ekran oranı (0: gösterme)
var durak_kay := Vector2(0, 50)
var fare_gecir := true           # tuşlara değmeyen dokunuş fare tıklaması sayılsın
var tiklanir := Callable()        # (Vector2) -> bool: burada arayüz düğmesi var, dokunuş çubuğa değil ona gitsin
var aktif := false               # tuşlar şu an ekranda

var _dokunuldu := false
var _yonlendir := true           # dik ekranda "yan çevir" uyarısı
var _dikti := false              # uyarı şu an açık
var _durdu := false              # uyarı açılınca oyunu biz durdurduk
var _yut := false                # uyarıyı kapatan parmak kalkana dek dokunuş oyuna geçmez
var _uyari_t := 0.0              # dokunuştan sonra ekran hâlâ dikse uyarıyı kaldırma süresi
var _dugmeler: Array = []        # [{ad, tus, p, r, parmak}]
var _imza: Array = []
var _cubuklar: Array = []        # [{tuslar, merkez, uc, parmak, taban}]
var _fare_parmak := -1
var _basili := {}
var _c: Control


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_ciz)
	add_child(_c)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(TAM_EKRAN, true)


func _boy() -> Vector2:
	return get_viewport().get_visible_rect().size


func _dik() -> bool:
	var b := DisplayServer.window_get_size()
	return _yonlendir and b.y > b.x and (_dokunuldu or DisplayServer.is_touchscreen_available()) and DisplayServer.get_name() != "headless"


func _process(dt: float) -> void:
	_uyari_guncelle(dt)
	var istenen: Array = duzen.call() if _dokunuldu and duzen.is_valid() and not _dik() else []
	var acik := not istenen.is_empty()
	if acik != aktif:
		aktif = acik
		_birak()
		Input.emulate_mouse_from_touch = not acik
	if acik:
		_yerlestir(istenen)
	var im := [aktif, _dik(), _boy(), cubuk_gizli.is_valid() and cubuk_gizli.call()]      # değişmeyen tuşlar yeniden çizilmez
	for c: Dictionary in _cubuklar:
		im.append_array([c["parmak"] >= 0, c["merkez"], c["uc"], c["taban"]])
	for d: Dictionary in _dugmeler:
		im.append_array([d["ad"], d["parmak"] >= 0, d["p"]])
	if im != _imza:
		_imza = im
		_c.queue_redraw()


## Uyarı açıkken oyun durur, kapanınca sürer. Tam ekran olmazsa uyarı kendiliğinden kalkar.
func _uyari_guncelle(dt: float) -> void:
	var dik := _dik()
	if dik and _uyari_t > 0.0:
		_uyari_t -= dt
		if _uyari_t <= 0.0:
			_yonlendir = false
			dik = false
	if dik == _dikti:
		return
	_dikti = dik
	_uyari_t = 0.0
	if OS.has_feature("web"):
		JavaScriptBridge.eval("foDik.acik=%s" % str(dik), true)
	if dik:
		_durdu = not get_tree().paused
		get_tree().paused = true
	elif _durdu:
		_durdu = false
		get_tree().paused = false


func _yerlestir(istenen: Array) -> void:
	var b := _boy()
	var iki: bool = iki_cubuk.is_valid() and iki_cubuk.call()
	if _cubuklar.size() != (2 if iki else 1):
		_birak()
		_cubuklar = [_cubuk_yap(cubuk)]
		if iki:
			_cubuklar.append(_cubuk_yap([KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]))
	_cubuklar[0]["taban"] = Vector2(170, b.y - 160)
	if iki:
		_cubuklar[1]["taban"] = Vector2(b.x - 170, b.y - 160)
	var liste: Array = [] if iki else istenen.duplicate()
	var adlar := liste.map(func(d: Dictionary) -> String: return d["ad"])
	if durak_yeri != Vector2.ZERO:
		adlar.append("II")
	if adlar != _dugmeler.map(func(d: Dictionary) -> String: return d["ad"]):
		for d: Dictionary in _dugmeler:
			if d["parmak"] >= 0:
				_tus(d["tus"], false)
		_dugmeler = []
		for d: Dictionary in liste:
			_dugmeler.append({"ad": d["ad"], "tus": d["tus"], "p": Vector2.ZERO, "r": 0.0, "parmak": -1})
		if durak_yeri != Vector2.ZERO:
			_dugmeler.append({"ad": "II", "tus": KEY_ESCAPE, "p": Vector2.ZERO, "r": 0.0, "parmak": -1})
	for i in _dugmeler.size():
		var d: Dictionary = _dugmeler[i]
		if d["ad"] == "II":
			d["p"] = b * durak_yeri + durak_kay
			d["r"] = 34.0
		else:
			d["p"] = b + yerler[i]
			d["r"] = 78.0 if i == 0 else 58.0


func _cubuk_yap(tuslar: Array) -> Dictionary:
	return {"tuslar": tuslar, "merkez": Vector2.ZERO, "uc": Vector2.ZERO, "parmak": -1, "taban": Vector2.ZERO}


func _tus(kod: int, bas: bool) -> void:
	if kod == 0 or _basili.get(kod, false) == bas:
		return
	_basili[kod] = bas
	var e := InputEventKey.new()
	e.set_meta(IZ, true)
	e.keycode = kod as Key
	e.physical_keycode = kod as Key
	e.location = KEY_LOCATION_LEFT if kod in [KEY_SHIFT, KEY_CTRL, KEY_ALT] else KEY_LOCATION_UNSPECIFIED
	e.pressed = bas
	Input.parse_input_event(e)


## Çubuğun gösterdiği yön (tutulmuyorsa sıfır). i: 0 sol çubuk, 1 sağ çubuk.
func yon(i: int) -> Vector2:
	if not aktif or i >= _cubuklar.size() or _cubuklar[i]["parmak"] < 0:
		return Vector2.ZERO
	var v: Vector2 = _cubuklar[i]["uc"] - _cubuklar[i]["merkez"]
	return v.normalized() if v.length() > 20.0 else Vector2.ZERO


## Bütün parmakları ve tuşları bırakır.
func _birak() -> void:
	for k: int in _basili.keys():
		_tus(k, false)
	for d: Dictionary in _dugmeler:
		d["parmak"] = -1
	for c: Dictionary in _cubuklar:
		c["parmak"] = -1
	if _fare_parmak >= 0:
		_fare_parmak = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_birak()


## Gerçek bir klavye mi: telefonun geri ve ses tuşları da tuş olayı gönderir, onlar sayılmaz.
static func klavye(e: InputEventKey) -> bool:
	return (e.keycode > KEY_NONE and e.keycode < KEY_SPECIAL) or e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ENTER, KEY_TAB, KEY_SHIFT, KEY_CTRL]


func _input(e: InputEvent) -> void:
	if (_dikti or _yut) and (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse):
		get_viewport().set_input_as_handled()      # dokunuştan türeyen fare tıklaması da menüye geçmez
		if e is InputEventScreenTouch:
			_dokunuldu = true
			_yut = e.pressed
			if e.pressed and _uyari_t <= 0.0:
				_uyari_t = 1.5
		return
	if e is InputEventScreenTouch:
		_dokunuldu = true
		if aktif:
			get_viewport().set_input_as_handled()
			if e.pressed and not e.canceled:
				_bas(e.index, e.position)
			else:
				_kaldir(e.index, e.position)
	elif e is InputEventScreenDrag and aktif:
		get_viewport().set_input_as_handled()
		for c: Dictionary in _cubuklar:
			if c["parmak"] == e.index:
				_cubuk_oynat(c, e.position)
		if e.index == _fare_parmak:
			_fare(e.position, -1)
	elif e is InputEventKey and not e.has_meta(IZ) and e.pressed and aktif and klavye(e):
		_dokunuldu = false         # gerçek klavye kullanılıyor: ekran tuşları kalkar


func _bas(parmak: int, p: Vector2) -> void:
	for d: Dictionary in _dugmeler:
		if d["parmak"] < 0 and p.distance_to(d["p"]) < d["r"] + 14.0:
			d["parmak"] = parmak
			_tus(d["tus"], true)
			return
	if fare_gecir and _fare_parmak < 0 and tiklanir.is_valid() and tiklanir.call(p):
		_fare_parmak = parmak
		_fare(p, 1)
		return
	var b := _boy()
	for i in (0 if cubuk_gizli.is_valid() and cubuk_gizli.call() else _cubuklar.size()):
		var c: Dictionary = _cubuklar[i]
		var bolge := Rect2(0 if i == 0 else b.x * 0.55, b.y * 0.4, b.x * 0.45, b.y * 0.6)
		if c["parmak"] < 0 and bolge.has_point(p):
			c["parmak"] = parmak
			c["merkez"] = p
			_cubuk_oynat(c, p)
			return
	if fare_gecir and _fare_parmak < 0:
		_fare_parmak = parmak
		_fare(p, 1)


func _kaldir(parmak: int, p: Vector2) -> void:
	for d: Dictionary in _dugmeler:
		if d["parmak"] == parmak:
			d["parmak"] = -1
			_tus(d["tus"], false)
	for c: Dictionary in _cubuklar:
		if c["parmak"] == parmak:
			c["parmak"] = -1
			for k: int in c["tuslar"]:
				_tus(k, false)
			_tus(kos_tusu, false)
	if parmak == _fare_parmak:
		_fare_parmak = -1
		_fare(p, 0)


func _cubuk_oynat(c: Dictionary, p: Vector2) -> void:
	var v: Vector2 = p - c["merkez"]
	if v.length() > R * 1.25:      # parmak uzaklaşınca çubuk peşinden gelir
		c["merkez"] = p - v.normalized() * R * 1.25
		v = p - c["merkez"]
	c["uc"] = p
	var n := v.normalized() if v.length() > 20.0 else Vector2.ZERO
	var t: Array = c["tuslar"]
	_tus(t[0], n.x < -0.38)
	_tus(t[1], n.x > 0.38)
	_tus(t[2], n.y < -0.38)
	_tus(t[3], n.y > 0.38)
	_tus(kos_tusu, v.length() > R * 0.95)


## bas: 1 bastı, 0 bıraktı, -1 yalnız hareket.
func _fare(p: Vector2, bas: int) -> void:
	var ekran := get_viewport().get_final_transform() * p
	var m := InputEventMouseMotion.new()
	m.position = ekran
	m.global_position = ekran
	Input.parse_input_event(m)
	if bas >= 0:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = ekran
		e.global_position = ekran
		e.pressed = bas == 1
		Input.parse_input_event(e)


func _ciz() -> void:
	var f := ThemeDB.fallback_font
	if _dik():
		var b := _boy()
		_c.draw_rect(Rect2(Vector2.ZERO, b), Color(0.05, 0.05, 0.08, 0.93))
		var y := b.y * 0.5
		_c.draw_rect(Rect2(b.x * 0.5 - 150, y - 330, 300, 160), Color(1, 1, 1, 0.9), false, 10.0)
		_c.draw_string(f, Vector2(0, y), tr("Telefonu yan çevir"), HORIZONTAL_ALIGNMENT_CENTER, b.x, 92, Color.WHITE)
		_c.draw_string(f, Vector2(0, y + 90), tr("ya da dokun: tam ekran"), HORIZONTAL_ALIGNMENT_CENTER, b.x, 56, Color(1, 1, 1, 0.65))
		return
	if not aktif:
		return
	for c: Dictionary in ([] if cubuk_gizli.is_valid() and cubuk_gizli.call() else _cubuklar):
		var tut: bool = c["parmak"] >= 0
		var m: Vector2 = c["merkez"] if tut else c["taban"]
		var uc: Vector2 = m + ((c["uc"] as Vector2) - m).limit_length(R) if tut else m
		_c.draw_circle(m, R, Color(0, 0, 0, 0.22))
		_c.draw_arc(m, R, 0, TAU, 48, Color(1, 1, 1, 0.55 if tut else 0.32), 3.0, true)
		_c.draw_circle(uc, 40.0, Color(1, 1, 1, 0.55 if tut else 0.28))
	for d: Dictionary in _dugmeler:
		var b2: bool = d["parmak"] >= 0
		var r: float = d["r"]
		_c.draw_circle(d["p"], r, Color(1, 1, 1, 0.45) if b2 else Color(0, 0, 0, 0.38))
		_c.draw_arc(d["p"], r, 0, TAU, 40, Color(1, 1, 1, 0.6), 3.0, true)
		var boy := 30 if r > 70.0 else 23
		_c.draw_string_outline(f, d["p"] + Vector2(-r, boy * 0.36), tr(d["ad"]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, boy, 6, Color(0, 0, 0, 0.6))
		_c.draw_string(f, d["p"] + Vector2(-r, boy * 0.36), tr(d["ad"]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, boy, Color.WHITE)
