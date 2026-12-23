extends RefCounted
## İnsan girdisi -> Komut. 1. oyuncu: WASD + fare (ya da 1. oyun kolu). 2. oyuncu: ok tuşları + sağ taraf
## tuşları (ya da oyun kolu). Eylemler çalışma anında InputMap'e eklenir.

const Komut = preload("res://scripts/sim/komut.gd")

const TUSLAR := {
	1: {"sol": [KEY_A], "sag": [KEY_D], "yukari": [KEY_W], "asagi": [KEY_S], "kos": [KEY_SHIFT], "doldur": [KEY_R],
		"etk": [KEY_E], "sargi": [KEY_Q], "s1": [KEY_1], "s2": [KEY_2], "s3": [KEY_3], "s4": [KEY_4], "s5": [KEY_5], "ates": [KEY_J], "sonraki": [KEY_TAB], "firlat": [KEY_G, KEY_F]},
	2: {"sol": [KEY_LEFT], "sag": [KEY_RIGHT], "yukari": [KEY_UP], "asagi": [KEY_DOWN], "kos": [KEY_KP_ENTER, KEY_SHIFT],
		"doldur": [KEY_KP_2, KEY_DELETE], "etk": [KEY_KP_1, KEY_ENTER], "sargi": [KEY_KP_3, KEY_PAGEDOWN],
		"s1": [], "s2": [], "s3": [], "s4": [], "s5": [], "ates": [KEY_KP_0, KEY_CTRL], "sonraki": [KEY_KP_5, KEY_END], "firlat": [KEY_KP_4, KEY_HOME]},
}
const KOL := {"ates": JOY_BUTTON_RIGHT_SHOULDER, "etk": JOY_BUTTON_A, "doldur": JOY_BUTTON_X, "sonraki": JOY_BUTTON_Y,
	"sargi": JOY_BUTTON_B, "kos": JOY_BUTTON_LEFT_SHOULDER, "firlat": JOY_BUTTON_DPAD_UP}

var no := 1
var tek := false                 # tek kişilik oyun: ok tuşları da yürütür
var kol := -1                    # kullanılan oyun kolu
var fare_dunya := Vector2.ZERO
var fare_var := false
var dokunmatik := false          # ekran tuşları: yakındaki zombiye her yönde nişan yardımı
var kay := 0                     # fare tekerleği
var _yon := Vector2.RIGHT
var _onceki := {}

static func eylemleri_kur() -> void:
	for n in [1, 2]:
		for ad in TUSLAR[n]:
			var e := "p%d_%s" % [n, ad]
			if InputMap.has_action(e):
				continue
			InputMap.add_action(e, 0.3)
			for kod in TUSLAR[n][ad]:
				var k := InputEventKey.new()
				k.physical_keycode = kod
				if kod == KEY_SHIFT or kod == KEY_CTRL:
					k.location = KEY_LOCATION_LEFT if n == 1 else KEY_LOCATION_RIGHT
				InputMap.action_add_event(e, k)
	var fe := InputEventMouseButton.new()
	fe.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("p1_ates", fe)
	var fs := InputEventMouseButton.new()
	fs.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("p1_firlat", fs)

func _init(n: int) -> void:
	no = n

func _b(ad: String) -> bool:
	return Input.is_action_pressed("p%d_%s" % [no, ad])

func _yeni(ad: String, simdi: bool) -> bool:
	var once: bool = _onceki.get(ad, false)
	_onceki[ad] = simdi
	return simdi and not once

func _kol_b(ad: String) -> bool:
	if kol < 0 or not KOL.has(ad):
		return false
	return Input.is_joy_button_pressed(kol, KOL[ad])

func komut(o, dunya) -> Komut:
	var k := Komut.new()
	var h := Input.get_vector("p%d_sol" % no, "p%d_sag" % no, "p%d_yukari" % no, "p%d_asagi" % no)
	if tek and h == Vector2.ZERO:
		h = Input.get_vector("p2_sol", "p2_sag", "p2_yukari", "p2_asagi")
	var nisan := Vector2.ZERO
	var ates := _b("ates")
	if kol >= 0:
		var sol := Vector2(Input.get_joy_axis(kol, JOY_AXIS_LEFT_X), Input.get_joy_axis(kol, JOY_AXIS_LEFT_Y))
		if sol.length() > 0.2:
			h = sol
		var sag := Vector2(Input.get_joy_axis(kol, JOY_AXIS_RIGHT_X), Input.get_joy_axis(kol, JOY_AXIS_RIGHT_Y))
		if sag.length() > 0.35:
			nisan = sag.normalized()
		ates = ates or _kol_b("ates") or Input.get_joy_axis(kol, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	k.hareket = h
	if nisan == Vector2.ZERO:
		if no == 1 and fare_var:
			nisan = (fare_dunya - o.p)
			if nisan.length() < 4.0:
				nisan = Vector2.ZERO
		else:
			if h.length() > 0.3:
				_yon = h.normalized()
			nisan = _yon
			if ates and dunya != null:
				nisan = _yardim(o, dunya, _yon)
	k.nisan = nisan.normalized() if nisan != Vector2.ZERO else Vector2.ZERO
	k.ates = ates
	k.ates_bas = _yeni("ates", ates)
	k.doldur = _yeni("doldur", _b("doldur") or _kol_b("doldur"))
	var e := _b("etk") or _kol_b("etk")
	k.etkilesim = e
	k.etkilesim_bas = _yeni("etk", e)
	k.kos = _b("kos") or _kol_b("kos")
	k.sargi = _yeni("sargi", _b("sargi") or _kol_b("sargi"))
	k.firlat = _yeni("firlat", _b("firlat") or _kol_b("firlat"))
	for i in 5:
		if _yeni("s%d" % (i + 1), _b("s%d" % (i + 1))) and no == 1:
			k.silah = i
	if _yeni("sonraki", _b("sonraki") or _kol_b("sonraki")):
		k.silah_kay = 1
	if kay != 0:
		k.silah_kay = kay
		kay = 0
	return k

## Klavyeyle nişan alan oyuncuya yardım: baktığı yöne yakın, görünen en yakın zombi.
func _yardim(o, dunya, yon: Vector2) -> Vector2:
	var en := yon
	var en_d := 520.0
	for z in dunya.zombiler:
		if z.donuk and o.silah != 0:
			continue
		var d: Vector2 = z.p - o.p
		var l := d.length()
		if l > en_d or (not dokunmatik and absf(yon.angle_to(d)) > 0.6):
			continue
		if not dunya.gorus(o.p, z.p):
			continue
		en_d = l
		en = d.normalized()
	return en
