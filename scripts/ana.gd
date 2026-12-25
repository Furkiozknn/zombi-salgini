extends Node2D
## Oyunun akışı: ana menü, koşu, duraklatma, tezgâh, sonuç. Simülasyonu sabit adımla ilerletir, olayları
## görüntüye, sese ve göstergeye dağıtır.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Dunya = preload("res://scripts/sim/dunya.gd")
const Komut = preload("res://scripts/sim/komut.gd")
const Sahne = preload("res://scripts/oyun/sahne.gd")
const Arayuz = preload("res://scripts/oyun/arayuz.gd")
const Girdi = preload("res://scripts/oyun/girdi.gd")
const Ses = preload("res://scripts/oyun/ses.gd")

const ADIM := 1.0 / 60.0
const KAYIT := "user://kayit.json"

var dunya
var sahne
var arayuz
var ses
var girdiler: Array = []
var durum := "menu"              # menu, oyun, duraklat, tezgah, kart, sonuc
var kisi := 1
var tohum := 0
var yazi: SystemFont
var kalin: SystemFont
var _nasil_acik := false
var kayit := {"surum": 1, "kurtulus": 0, "kosu": 0, "en_iyi": 0.0, "oldurme": 0, "ses": true, "sarsinti": true, "karakter": [0, 0], "market": {}, "ilk_pay": false}
var oto_mod := ""
var profil_mod := ""
var etiket := "x"
var bot_komutlari: Array = []    # profil/otomasyon doldurursa insan girdisinin yerine geçer
var _katman: CanvasLayer
var _ekran: Control
var _birikim := 0.0
var _fare := Vector2.ZERO
var _sonuc_bekle := 0.0
var _inilti := 2.0
var _fark_ses := 0.0
var _menu_kamera := Vector2.ZERO

var _karakter_anlat := 0         # menüde açıklaması görünen oyuncu

var dokun: CanvasLayer           # telefon tuşları
var ortak: CanvasLayer             # dil, ses seviyesi, paylaşma
var ara: CanvasLayer               # ara sahne bantları ve yazısı
var sahneler
var market: CanvasLayer            # menüdeki ve sonuç ekranındaki market
var _sahne_sira := ""              # bu adımda açılacak ara sahne

func _ready() -> void:
	RenderingServer.set_default_clear_color(P.GECE_0)
	yazi = SystemFont.new()
	yazi.font_names = PackedStringArray(["Segoe UI", "Arial", "Noto Sans"])
	yazi.font_weight = 600
	kalin = SystemFont.new()
	kalin.font_names = PackedStringArray(["Segoe UI", "Arial", "Noto Sans"])
	kalin.font_weight = 800
	Girdi.eylemleri_kur()
	_kayit_oku()
	ses = Ses.new()
	add_child(ses)
	ses.acik = kayit["ses"]
	sahne = Sahne.new()
	add_child(sahne)
	sahne.sarsinti_acik = kayit["sarsinti"]
	_katman = CanvasLayer.new()
	_katman.layer = 10
	add_child(_katman)
	arayuz = Arayuz.new()
	arayuz.yazi = yazi
	_katman.add_child(arayuz)
	arayuz.visible = false
	_ekran = Control.new()
	_ekran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ekran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_katman.add_child(_ekran)
	dokun = preload("res://scripts/oyun/dokunmatik.gd").new()
	dokun.duzen = _dokun_duzen
	dokun.durak_yeri = Vector2(0.3, 0.0)
	dokun.kos_tusu = KEY_SHIFT
	dokun.fare_gecir = false
	add_child(dokun)
	ortak = preload("res://scripts/oyun/ortak.gd").new()
	ortak.taban = 0.7
	ortak.adres = "https://furkiozknn.github.io/zombi-salgini/"
	ortak.kaynak = ["Abstraction · FREE Music Loop Bundle · tallbeard.itch.io · CC0", "PhlegmLee · Horror Sound Pack · phlegmlee.itch.io · CC0",
		"The Soundrack · Archery Sound Pack · thesoundrack.itch.io · CC BY 4.0", "Dillon Becker · Super Dialogue Audio Pack · dillonbecker.itch.io · CC BY 4.0",
		"rubberduck · 25 CC0 bang, 80 CC0 creature SFX · opengameart.org · CC0", "Ci · 400 Sounds Pack · ci.itch.io · CC0",
		"MickBoere, colorsCrimsonTears, Raining-0n-Satrn, lmbubec, InMotionAudio · Freesound · CC0"]
	ortak.menude = func() -> bool: return durum in ["menu", "duraklat"] and not market.acik
	ortak.ana_menude = func() -> bool: return durum == "menu" and not _nasil_acik and not market.acik
	ortak.alt_ekran = func() -> bool: return _nasil_acik
	ortak.ara_ver = func() -> void:
		if durum == "oyun":
			_duraklat()
	ortak.paylas = _paylas_metni
	ortak.kalite = sahne.kalite
	ortak.kose = Vector2(1, 1)
	add_child(ortak)
	_market_kur()
	ara = preload("res://scripts/oyun/ara_sahne.gd").new()
	add_child(ara)
	sahneler = preload("res://scripts/oyun/ara_sahneler.gd").new(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--oto="):
			oto_mod = a.substr(6)
		elif a.begins_with("--profil="):
			profil_mod = a.substr(9)
		elif a.begins_with("--etiket="):
			etiket = a.substr(9)
		elif a.begins_with("--tohum="):
			tohum = int(a.substr(8))
	_menu()
	if oto_mod != "":
		var o: Node = load("res://scripts/oto.gd").new()
		o.ana = self
		add_child(o)
	elif profil_mod != "":
		var pr: Node = load("res://scripts/profil.gd").new()
		pr.ana = self
		add_child(pr)

# ------------------------------------------------------------------ market

const MONTLAR := {"": P.KUM, "mont_kor": Color("#e2563f"), "mont_cam": Color("#7fb069"), "mont_pilot": P.PILOT}
# ürün -> atlastaki resim (hücre) ve döndürme
const MARKET_RESIM := {"sargi": "sargi", "mermi": "tabanca", "tahta": "tahta", "saat": "saat", "kemer": "tufek", "soba": "soba", "siren": "saat", "anten": "telsiz"}

func _market_kur() -> void:
	market = preload("res://scripts/oyun/market.gd").new()
	market.urunler = S.MARKET
	market.depo = kayit["market"]
	market.esikler = S.MARKET_ESIK
	market.puan = func() -> int: return kayit["oldurme"] + kayit["kurtulus"] * S.MARKET_KURTULUS
	market.basari = _basari
	market.para_yolu = "Koşuda topladığın parça depoya gelir: kurtulursan hepsi, düşersen yarısı."
	market.puan_yolu = "Her zombi 1 puan, her kurtuluş 80 puan. Seviye yükseldikçe yeni ürün açılır."
	market.kaydet = _kayit_yaz
	market.yazi = yazi
	market.ses = func(ad: String) -> void: ses.cal({"al": "aldi", "olmaz": "bos", "tus": "tus"}[ad], -6.0)
	market.simge = _market_resim
	market.kapaninca = func() -> void:
		_gorunus_tak()
		_ekran.visible = true
		if durum == "menu":
			_menu()
		else:
			for b in _ekran.get_children():
				if b is Button:
					b.grab_focus()
					break
	_gorunus_tak()
	add_child(market)

func _gorunus_tak() -> void:
	sahne.mont = MONTLAR[market.secili("mont")]
	sahne.fener = P.KUTUP if market.secili("fener") == "fener_kutup" else P.FENER

## Efsane ürünün başarısı tamam mı.
func _basari(id: String) -> bool:
	return kayit["kurtulus"] >= 1 if id == "mont_pilot" else kayit["oldurme"] >= S.EFSANE_ZOMBI

func _efsaneler() -> Array:
	return S.MARKET.filter(func(u: Dictionary) -> bool: return u.get("kd", "") == "e" and _basari(u["id"])).map(func(u: Dictionary) -> String: return u["ad"])

func _market_ac() -> void:
	_ekran.visible = false
	market.ac()

func _market_resim(c: Control, id: String, r: Rect2) -> void:
	var A = Sahne.Atlas
	var hucre := 0
	var renk := Color.WHITE
	if MARKET_RESIM.has(id):
		hucre = A.esya(MARKET_RESIM[id])
	else:
		hucre = {"kanca": A.SILAH, "pompali": A.SILAH + 2, "yay": A.SILAH + 4, "bot": A.IZ}.get(id, A.OYUNCU)
	if id.begins_with("mont"):
		c.draw_circle(r.get_center(), r.size.x * 0.42, MONTLAR[id].darkened(0.25))
		c.draw_circle(r.get_center(), r.size.x * 0.34, MONTLAR[id])
		c.draw_line(r.get_center() - Vector2(0, r.size.y * 0.33), r.get_center() + Vector2(0, r.size.y * 0.33), MONTLAR[id].darkened(0.5), 3.0)
		if id == "mont_pilot":
			for x: float in [-0.2, 0.2]:
				c.draw_line(r.get_center() + Vector2(r.size.x * x, -r.size.y * 0.27), r.get_center() + Vector2(r.size.x * x, r.size.y * 0.27), Color("#f4fbff"), 4.0)
		return
	if id == "fener_kutup":
		var o := r.position + r.size * Vector2(0.24, 0.5)
		var b := r.size.x
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(b * 0.12, -b * 0.08), o + Vector2(b * 0.7, -b * 0.36), o + Vector2(b * 0.7, b * 0.36), o + Vector2(b * 0.12, b * 0.08)]), Color(P.KUTUP, 0.55))
		c.draw_rect(Rect2(o - Vector2(b * 0.16, b * 0.07), Vector2(b * 0.22, b * 0.14)), Color("#8a94a3"))
		c.draw_rect(Rect2(o + Vector2(b * 0.05, -b * 0.11), Vector2(b * 0.09, b * 0.22)), Color("#c3ccd8"))
		return
	if id == "bot":
		renk = Color(3.0, 3.4, 4.0)
	var kes := Rect2(26, 26, 76, 76)                      # hücrenin boş kenarı kırpılır; silahlar hücrenin sağ yarısındadır
	if hucre >= A.SILAH and hucre < A.IZ:
		kes = Rect2(40, 22, 84, 84)
	c.draw_texture_rect_region(sahne.doku, r, Rect2(Vector2(hucre % A.SUT, hucre / A.SUT) * A.H + kes.position, kes.size), renk)

## Koşuya götürülenler: tek seferlikler çantadan çıkar. Otomatik turlar kayda dokunmaz.
func _cephane() -> Dictionary:
	var c := {}
	if not _insan():
		return c
	for u: Dictionary in S.MARKET:
		var n: int = market.kullan(u["id"]) if u.get("tek", false) else market.adet(u["id"])
		if n > 0:
			c[u["id"]] = n
	return c

# ------------------------------------------------------------------ kayıt

func _kayit_oku() -> void:
	if not FileAccess.file_exists(KAYIT):
		return
	var f := FileAccess.open(KAYIT, FileAccess.READ)
	if f == null:
		return
	var v = JSON.parse_string(f.get_as_text())
	if typeof(v) != TYPE_DICTIONARY:
		return
	for k in kayit:
		if v.has(k) and typeof(v[k]) == typeof(kayit[k]):
			kayit[k] = v[k]
		elif v.has(k) and typeof(kayit[k]) == TYPE_INT and typeof(v[k]) == TYPE_FLOAT:
			kayit[k] = int(v[k])

func _kayit_yaz() -> void:
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(kayit))

# ------------------------------------------------------------------ ekranlar

func _temizle() -> void:
	for c in _ekran.get_children():
		c.queue_free()

func _stil(kenar: Color, zemin: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = zemin
	s.border_color = kenar
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s

func _dugme(metin: String, r: Rect2, f: Callable, boy := 22) -> Button:
	var b := Button.new()
	b.text = metin
	b.position = r.position
	b.size = r.size
	b.add_theme_font_override("font", yazi)
	b.add_theme_font_size_override("font_size", boy)
	b.add_theme_color_override("font_color", P.KUM)
	b.add_theme_color_override("font_hover_color", P.FENER)
	b.add_theme_color_override("font_focus_color", P.FENER)
	b.add_theme_color_override("font_pressed_color", P.FENER)
	b.add_theme_color_override("font_disabled_color", Color(P.SOLUK, 0.4))
	b.add_theme_stylebox_override("normal", _stil(Color(P.GECE_4, 0.8), Color(P.GECE_1, 0.92)))
	b.add_theme_stylebox_override("hover", _stil(P.FENER, Color(P.GECE_2, 0.96)))
	b.add_theme_stylebox_override("focus", _stil(P.FENER, Color(P.GECE_2, 0.96)))
	b.add_theme_stylebox_override("pressed", _stil(P.FENER, P.GECE_0))
	b.add_theme_stylebox_override("disabled", _stil(Color(P.GECE_4, 0.3), Color(P.GECE_1, 0.6)))
	b.pressed.connect(func():
		ses.cal("tus", -6.0)
		f.call())
	_ekran.add_child(b)
	return b

func _etiket(metin: String, r: Rect2, boy: int, renk: Color, font: Font = null, hiza := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = metin
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = hiza
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font if font else yazi)
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 6)
	_ekran.add_child(l)
	return l

func _panel(r: Rect2) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	var s := _stil(Color(P.GECE_4, 0.9), Color(0.035, 0.05, 0.07, 0.93))
	s.set_corner_radius_all(10)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	_ekran.add_child(p)
	return p

func _ekran_boyu() -> Vector2:
	return get_viewport_rect().size

func _menu() -> void:
	durum = "menu"
	_nasil_acik = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	arayuz.visible = false
	ses.dongu(0.0, 0.0)
	# arka planda yaşayan bir şehir
	dunya = Dunya.new(tohum if tohum != 0 else 4242, 1)
	dunya.oyuncular[0].olu = true
	ses.muzik_db = -9.0
	sahne.serbest = true
	sahne.kur(dunya)
	_menu_kamera = dunya.harita.baslangic
	_temizle()
	var e := _ekran_boyu()
	var cx := e.x * 0.5
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.35)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ekran.add_child(perde)
	_etiket("ZOMBİ SALGINI", Rect2(0, 70, e.x, 90), 72, P.KUM, kalin)
	var cizgi := ColorRect.new()
	cizgi.color = P.ALARM
	cizgi.position = Vector2(cx - 120, 166)
	cizgi.size = Vector2(240, 4)
	_ekran.add_child(cizgi)
	_etiket("Gece şehirde kaç, savaş, tahliye pistine ulaş.", Rect2(0, 182, e.x, 34), 22, P.SOLUK)
	var y := 250.0
	var ilk := _dugme("Tek kişi", Rect2(cx - 170, y, 340, 54), _tek_kisi)
	y += 64
	var kisiler := 1 if OS.has_feature("android") else 2      # iki kişi klavye ister
	if kisiler == 2:
		_dugme("İki kişi (aynı ekran)", Rect2(cx - 170, y, 340, 54), func(): basla(2))
		y += 64
	for i in kisiler:
		var kr: Dictionary = S.KARAKTERLER[_karakter(i)]
		_dugme("%d. oyuncu: %s" % [i + 1, kr["ad"]], Rect2(cx - 170 + i * 174, y, 166 if kisiler == 2 else 340, 44), func():
			kayit["karakter"][i] = (_karakter(i) + 1) % S.KARAKTERLER.size()
			_kayit_yaz()
			_karakter_anlat = i
			_menu(), 16)
	var ka := S.KARAKTERLER[_karakter(_karakter_anlat)] as Dictionary
	_etiket("%s: %s" % [ka["ad"], ka["acik"]], Rect2(cx - 400, y + 48, 800, 24), 15, P.FENER)
	y += 78
	var md := _dugme("Market  ·  %d parça" % market.para(), Rect2(cx - 170, y, 340, 48), _market_ac, 20)
	if market.alinir_var():
		md.add_theme_color_override("font_color", P.FENER)
	y += 56
	_dugme("Nasıl oynanır", Rect2(cx - 170, y, 166, 48), _nasil, 18)
	_dugme("Hikâye", Rect2(cx + 4, y, 166, 48), func(): sahneler.giris(_menu), 18)
	y += 58
	_dugme("Ses: %s" % ("Açık" if kayit["ses"] else "Kapalı"), Rect2(cx - 170, y, 166, 44), func():
		kayit["ses"] = not kayit["ses"]
		ses.acik = kayit["ses"]
		_kayit_yaz()
		_menu(), 18)
	_dugme("Sarsıntı: %s" % ("Açık" if kayit["sarsinti"] else "Kapalı"), Rect2(cx + 4, y, 166, 44), func():
		kayit["sarsinti"] = not kayit["sarsinti"]
		sahne.sarsinti_acik = kayit["sarsinti"]
		_kayit_yaz()
		_menu(), 18)
	y += 54
	if not OS.has_feature("web") and not OS.has_feature("android"):
		_dugme("Çıkış", Rect2(cx - 170, y, 340, 44), func(): get_tree().quit(), 18)
	var ist := "Koşu %d  ·  Kurtuluş %d  ·  Toplam zombi %d" % [kayit["kosu"], kayit["kurtulus"], kayit["oldurme"]]
	if kayit["en_iyi"] > 0.0:
		ist += "  ·  En hızlı kurtuluş %s" % _sure(kayit["en_iyi"])
	_etiket(ist, Rect2(0, e.y - 50, e.x, 30), 16, P.SOLUK)
	ilk.grab_focus()

func _karakter(i: int) -> int:
	return clampi(int(kayit["karakter"][i]) if i < kayit["karakter"].size() else 0, 0, S.KARAKTERLER.size() - 1)

func _nasil() -> void:
	_nasil_acik = true
	_temizle()
	var e := _ekran_boyu()
	_panel(Rect2(e.x * 0.5 - 540, 30, 1080, e.y - 100))
	_etiket("Nasıl oynanır", Rect2(0, 44, e.x, 44), 34, P.KUM, kalin)
	var m := "Amaç: dört telsiz pilini topla (üçü yanıp sönen sarı ışıklı dolaplarda; birini senden önce çantalı bir yağmacı kapmış, onu bul ve indir), şehrin öbür ucundaki tahliye pistine git, telsizle helikopter çağır, gelene kadar dayan ve piste bin. Pilot şafakta (05:00) kalkar: daha erken çağırırsan pistte daha uzun dayanman gerekir, beklersen yağmaya ve ısınmaya vaktin olur. Silah sesi zombileri çeker; levye sessizdir ama yakından vurur. Binaları ara: mermi, sargı, tahta ve parça çıkar. Tahtayla kapılara barikat kur. Sıcak ışıklı güvenli evlerdeki tezgâhta parçalarla geliştirme al. Kış gecesi: dışarıda vücut ısın düşer, binada daha yavaş. Isı çubuğu biterse donarsın. Ara sıra tipi çıkar: uyarı gelince bir binaya ya da ateşin yanına sığın. Tipide dışarıda kalan zombiler buz tutar: levyeyle tek vuruşta kırılır, ama yanında durursan nefesin buzunu çözer. Çalar saat at: zombiler seni bırakıp sese gider. Yanan varile uzaktan ateş edersen patlar. Varil ve sobaları 1 tahtayla yak, yanında ısın; ama ateşin sesi zombileri çeker. Sürü gelmeden önce uyarılırsın.\n\nHer telsiz pilinde üç karttan birini seç: etkisi koşu boyunca sürer. Yay sessizdir, okları yerden geri alınır. Çığırtkan bağırırsa çevredeki zombiler koşar; mavi dikenli Ayaz ölünce seni üşütür.\n\n1. oyuncu: WASD (tek kişide oklar da) yürü · fare nişan · sol tık ateş · Shift koş · R doldur · E etkileşim (basılı tut) · Q sargı · G ya da sağ tık çalar saat · 1-5 ya da tekerlek silah\n\n2. oyuncu: oklar yürü (baktığın yöne nişan, yakındaki zombiye yardım) · Sağ Ctrl ya da Num 0 ateş · Sağ Shift ya da Num Enter koş · Enter ya da Num 1 etkileşim · Delete ya da Num 2 doldur · Page Down ya da Num 3 sargı · End ya da Num 5 silah · Home ya da Num 4 çalar saat. Oyun kolu da olur.\n\nİki kişide düşen arkadaşını 25 saniye içinde yanına gidip etkileşimi basılı tutarak kaldır. Esc: duraklat."
	var yz := _etiket(m, Rect2(e.x * 0.5 - 510, 94, 1020, e.y - 230), 15, P.KUM, null, HORIZONTAL_ALIGNMENT_LEFT)
	yz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yz.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	yz.size = Vector2(1020, e.y - 230)
	_dugme("Geri", Rect2(e.x * 0.5 - 100, e.y - 128, 200, 44), _menu).grab_focus()

## Tek kişilik koşu; ilk kez oynayana önce hikâye.
func _tek_kisi() -> void:
	if _insan() and ara.ilk("giris"):
		sahneler.giris(basla.bind(1))
	else:
		basla(1)

func _insan() -> bool:
	return oto_mod == "" and profil_mod == ""

func basla(n: int) -> void:
	kisi = n
	var t := tohum if tohum != 0 else randi() % 1000000 + 1
	dunya = Dunya.new(t, n, range(n).map(func(i): return S.KARAKTERLER[_karakter(i)]["id"]), _cephane())
	sahne.serbest = false
	sahne.kur(dunya)
	girdiler = [Girdi.new(1)]
	girdiler[0].tek = n == 1
	var kollar := Input.get_connected_joypads()
	if n == 2:
		girdiler.append(Girdi.new(2))
		if kollar.size() > 0:
			girdiler[1].kol = kollar[0]
	elif kollar.size() > 0:
		girdiler[0].kol = kollar[0]
	arayuz.dunya = dunya
	arayuz.sahne = sahne
	arayuz.kisi = n
	arayuz.visible = true
	_temizle()
	durum = "oyun"
	_birikim = 0.0
	_sonuc_bekle = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if oto_mod == "" and profil_mod == "" else Input.MOUSE_MODE_VISIBLE
	kayit["kosu"] += 1
	_kayit_yaz()
	arayuz.bildir("Işıklı dolaplardan telsiz pillerini topla. Soğuk: ateşlerin yanında ısın.", P.KUM, 7.0)

func _duraklat() -> void:
	durum = "duraklat"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_temizle()
	var e := _ekran_boyu()
	_panel(Rect2(e.x * 0.5 - 200, e.y * 0.5 - 150, 400, 300))
	_etiket("Duraklatıldı", Rect2(0, e.y * 0.5 - 130, e.x, 44), 32, P.KUM, kalin)
	_dugme("Devam", Rect2(e.x * 0.5 - 150, e.y * 0.5 - 60, 300, 50), _devam).grab_focus()
	_dugme("Yeni şehir", Rect2(e.x * 0.5 - 150, e.y * 0.5 + 0, 300, 50), func():
		_kazanci_yaz()
		basla(kisi))
	_dugme("Ana menü", Rect2(e.x * 0.5 - 150, e.y * 0.5 + 60, 300, 50), func():
		_kazanci_yaz()
		_menu())
	_etiket("Bırakırsan koşu biter, depoya %d parça gider." % _depo_payi(), Rect2(e.x * 0.5 - 195, e.y * 0.5 + 116, 390, 26), 14, P.KUM)
	if not dunya.kartlar.is_empty():
		_etiket(_kart_adlari(), Rect2(e.x * 0.5 - 400, e.y * 0.5 + 162, 800, 30), 16, P.FENER)

func _devam() -> void:
	_temizle()
	durum = "oyun"
	dunya.tezgah_acik = -1
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if oto_mod == "" and profil_mod == "" else Input.MOUSE_MODE_VISIBLE

## Telsiz pili bulununca: ekip üç karttan birini seçer, seçilene kadar oyun durur.
func _kart() -> void:
	durum = "kart"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_temizle()
	var e := _ekran_boyu()
	var n: int = dunya.kart_secenek.size()
	_panel(Rect2(e.x * 0.5 - 450, e.y * 0.5 - 170, 900, 330))
	_etiket("Bir kart seç", Rect2(0, e.y * 0.5 - 150, e.x, 44), 32, P.FENER, kalin)
	_etiket("Etkisi bu koşu boyunca sürer. Seçince can, ısı ve 8 mermi de kazanırsın.", Rect2(0, e.y * 0.5 - 106, e.x, 26), 17, P.SOLUK)
	for i in n:
		var k: Dictionary = dunya.kart_secenek[i]
		var r := Rect2(e.x * 0.5 - 425 + i * 290, e.y * 0.5 - 66, 270, 196)
		var b := _dugme("", r, func():
			dunya.kart_sec(i)
			_devam())
		for par: Array in [["%d" % (i + 1), 14.0, 16, P.SOLUK], [k["ad"], 38.0, 24, P.KUM], [k["acik"], 86.0, 17, P.SOLUK]]:
			var l := _etiket(par[0], Rect2(r.position + Vector2(16, par[1]), Vector2(238, 90)), par[2], par[3])
			l.size = Vector2(238, 90) # sarma açıldıktan sonra genişlik yeniden verilir
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == 0:
			b.grab_focus()

func _kart_adlari() -> String:
	return ", ".join(S.KARTLAR.filter(func(k): return dunya.kartlar.has(k["id"])).map(func(k): return tr(k["ad"])))

func _tezgah() -> void:
	durum = "tezgah"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_temizle()
	var no: int = dunya.tezgah_acik
	var o = dunya.oyuncular[no - 1]
	var e := _ekran_boyu()
	_panel(Rect2(e.x * 0.5 - 300, e.y * 0.5 - 220, 600, 440))
	_etiket("Tezgâh", Rect2(0, e.y * 0.5 - 200, e.x, 44), 32, P.KUM, kalin)
	_etiket("Parça: %d  ·  her geliştirme %d parça" % [o.parca, S.GELISTIRME_FIYAT], Rect2(0, e.y * 0.5 - 156, e.x, 28), 18, P.SOLUK)
	var ilk: Button = null
	for i in S.GELISTIRMELER.size():
		var g: Dictionary = S.GELISTIRMELER[i]
		var alindi: bool = o.gelis.has(g["id"])
		var m := "%d  %s: %s" % [i + 1, g["ad"], g["acik"]] + ("  (alındı)" if alindi else "")
		var b := _dugme(m, Rect2(e.x * 0.5 - 270, e.y * 0.5 - 116 + i * 62, 540, 52), func():
			dunya.gelistir(no, g["id"])
			_tezgah(), 17)
		b.disabled = alindi or o.parca < S.GELISTIRME_FIYAT
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if ilk == null and not b.disabled:
			ilk = b
	var k := _dugme("Kapat (Esc)", Rect2(e.x * 0.5 - 100, e.y * 0.5 + 150, 200, 46), _devam, 18)
	(ilk if ilk else k).grab_focus()

## Koşunun depoya götüreceği parça. Oynanmış ilk koşu en ucuz ürüne yeter.
func _depo_payi() -> int:
	var parca: int = dunya.depo_kazanci()
	if not kayit["ilk_pay"] and dunya.zaman >= S.ILK_PAY_SURE:
		parca = maxi(parca, S.ILK_PAY - market.para())
	return parca

## Koşunun parçasını ve öldürülen zombileri kayda geçirir. Yarıda bırakılan koşu düşmüş sayılır.
func _kazanci_yaz() -> int:
	var parca := _depo_payi()
	if oto_mod != "" or profil_mod != "":
		return parca
	kayit["ilk_pay"] = kayit["ilk_pay"] or dunya.zaman >= S.ILK_PAY_SURE
	for o in dunya.oyuncular:
		kayit["oldurme"] += o.oldurme
	if dunya.sonuc == "kurtuldu":
		kayit["kurtulus"] += 1
		if kayit["en_iyi"] <= 0.0 or dunya.zaman < kayit["en_iyi"]:
			kayit["en_iyi"] = dunya.zaman
	market.para_ekle(parca)
	_kayit_yaz()
	return parca

func _sonuc() -> void:
	durum = "sonuc"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ses.dongu(0.0, 0.0)
	var kurtuldu: bool = dunya.sonuc == "kurtuldu"
	var oldurme := 0
	var ates := 0
	var isabet := 0
	var mesafe := 0.0
	for o in dunya.oyuncular:
		oldurme += o.oldurme
		ates += o.ates
		isabet += o.isabet
		mesafe += o.mesafe
	var eski_puan: int = market.puan.call()
	var eski_efsane := _efsaneler()
	var parca := _kazanci_yaz()
	_temizle()
	var e := _ekran_boyu()
	_panel(Rect2(e.x * 0.5 - 300, e.y * 0.5 - 210, 600, 476))
	_etiket("KURTULDUN" if kurtuldu else "SALGIN SENİ YUTTU", Rect2(0, e.y * 0.5 - 190, e.x, 60), 44, P.FENER if kurtuldu else P.ALARM, kalin)
	var bolge := int(dunya.harita.bolge(dunya.merkez()) * 100.0)
	var m := "Süre: %s\nÖldürülen zombi: %d\nİsabet: %%%d\nYol: %d m\n" % [_sure(dunya.zaman), oldurme, int(100.0 * isabet / maxf(ates, 1.0)), int(mesafe / S.T * 2.0)]
	if not kurtuldu:
		m += "Yolun %%%d kadarı geçildi  ·  telsiz pili %d / %d" % [bolge, dunya.pil, S.PIL_GEREK]
	else:
		m += "Atlatılan sürü: %d" % dunya.suru_sayisi
	_etiket(m, Rect2(0, e.y * 0.5 - 116, e.x, 200), 21, P.KUM)
	if not dunya.kartlar.is_empty():
		_etiket(_kart_adlari(), Rect2(e.x * 0.5 - 280, e.y * 0.5 + 62, 560, 50), 15, P.FENER)
	var yeni_puan: int = market.puan.call()
	_etiket("Depoya %d parça  ·  Seviye %d" % [parca, market.sev()], Rect2(e.x * 0.5 - 290, e.y * 0.5 + 100, 580, 28), 19, P.KUM)
	var acilan: Array = (_efsaneler().filter(func(a: String) -> bool: return a not in eski_efsane) + market.acilanlar(eski_puan, yeni_puan)).slice(0, 3)
	if not acilan.is_empty():
		_etiket("Markette yeni: %s" % ", ".join(acilan.map(func(a): return tr(a))), Rect2(e.x * 0.5 - 290, e.y * 0.5 + 126, 580, 26), 16, P.FENER)
	_dugme("Yeni şehir", Rect2(e.x * 0.5 - 280, e.y * 0.5 + 176, 180, 54), func(): basla(kisi)).grab_focus()
	_dugme("Market", Rect2(e.x * 0.5 - 90, e.y * 0.5 + 176, 180, 54), _market_ac)
	_dugme("Ana menü", Rect2(e.x * 0.5 + 100, e.y * 0.5 + 176, 180, 54), _menu)

func _sure(sn: float) -> String:
	return "%d:%02d" % [int(sn) / 60, int(sn) % 60]

# ------------------------------------------------------------------ girdi

## Oyun sonunda paylaşılacak cümle.
func _paylas_metni() -> String:
	if durum != "sonuc" or oto_mod != "" or profil_mod != "" or market.acik:
		return ""
	var n := 0
	for o in dunya.oyuncular:
		n += o.oldurme
	if dunya.sonuc == "kurtuldu":
		return "Zombi Salgını'ndan %s sürede kurtuldum, %d zombi indirdim. Sen kaçabilir misin?" % [_sure(dunya.zaman), n]
	return "Zombi Salgını'nda %d zombi indirdim ama kaçamadım. Sen kaçabilir misin?" % n

## Telefonda ekranda görünecek tuşlar.
func _dokun_duzen() -> Array:
	if durum != "oyun" or oto_mod != "" or profil_mod != "":
		return []
	return [{"ad": "Ateş", "tus": KEY_J}, {"ad": "Kullan", "tus": KEY_E}, {"ad": "Doldur", "tus": KEY_R}, {"ad": "Silah", "tus": KEY_TAB}, {"ad": "Saat", "tus": KEY_G}, {"ad": "Sargı", "tus": KEY_Q}]

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_fare = e.position
	if e is InputEventMouseButton and e.pressed and durum == "oyun" and girdiler.size() > 0:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			girdiler[0].kay = -1
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			girdiler[0].kay = 1
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE or e.keycode == KEY_P:
			if durum == "oyun":
				_duraklat()
			elif durum == "duraklat" or durum == "tezgah":
				_devam()
			elif durum == "sonuc" or _nasil_acik:
				_menu()
			get_viewport().set_input_as_handled()
		elif durum == "kart" and e.keycode >= KEY_1 and e.keycode <= KEY_3 and dunya.kart_sec(e.keycode - KEY_1):
			for g: Girdi in girdiler:
				g._onceki["s%d" % (e.keycode - KEY_1 + 1)] = true   # aynı basış silahı da değiştirmesin
			_devam()
		elif durum == "tezgah" and e.keycode >= KEY_1 and e.keycode <= KEY_4:
			dunya.gelistir(dunya.tezgah_acik, S.GELISTIRMELER[e.keycode - KEY_1]["id"])
			_tezgah()
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START and durum == "oyun":
		_duraklat()

func fare_dunya() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * _fare

# ------------------------------------------------------------------ kare

func _process(delta: float) -> void:
	if durum == "menu":
		_menu_kamera += Vector2(26, -10) * delta
		sahne.serbest = true
		sahne.serbest_konum = _menu_kamera
		dunya._izgara_kur()
		for z in dunya.zombiler.duplicate():
			dunya._zombi_adim(z, delta)
		return
	if durum != "oyun":
		return
	var fd := fare_dunya()
	girdiler[0].fare_dunya = fd
	girdiler[0].fare_var = not dokun.aktif
	girdiler[0].dokunmatik = dokun.aktif
	sahne.kenar_payi()
	arayuz.dokunmatik = dokun.aktif
	_birikim = minf(_birikim + delta, ADIM * 4.0)
	arayuz.nisangah = _fare if kisi >= 1 and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and not dokun.aktif else Vector2(-1, -1)
	var adim_sayisi := 0
	while _birikim >= ADIM and adim_sayisi < 4:
		var sure := minf(_birikim, ADIM * 2.0)      # yavaş aygıtta iki kısa adım yerine bir uzun adım
		_birikim -= sure
		adim_sayisi += 1
		var ks := []
		for i in dunya.oyuncular.size():
			if i < bot_komutlari.size() and bot_komutlari[i] != null:
				ks.append(bot_komutlari[i])
			else:
				ks.append(girdiler[i].komut(dunya.oyuncular[i], dunya))
		dunya.adim(sure, ks)
		_olaylar()
		if _sahne_sira != "":
			var ad := _sahne_sira
			_sahne_sira = ""
			sahneler.call(ad, func(): pass)
			return
		if dunya.kart_hak > 0 and dunya.faz != "bitti" and profil_mod == "" and oto_mod == "":
			_kart()
			break
		if dunya.tezgah_acik >= 0 and profil_mod == "" and oto_mod == "":
			_tezgah()
			break
	ses.dinleyici = dunya.merkez()
	var dusuk := 0.0
	for o in dunya.oyuncular:
		if o.ayakta() and o.can < o.can_max * 0.3:
			dusuk = 1.0
	var pervane := 0.0
	if dunya.faz == "inis":
		pervane = 1.0
	elif dunya.faz == "final" and dunya.final_sure < 12.0:
		pervane = 1.0 - dunya.final_sure / 12.0
	ses.dongu(pervane, dusuk)
	ses.muzik_db = -7.0 if dunya.faz in ["final", "inis"] else (-10.0 if dunya.tipi > 0.0 else -14.0)
	_ortam_sesi(delta)
	if dunya.faz == "bitti":
		_sonuc_bekle += delta
		if _sonuc_bekle > 1.6 and durum == "oyun":
			if _insan() and dunya.sonuc == "kurtuldu":
				sahneler.kurtulus(_sonuc)
			elif _insan() and ara.ilk("yenilgi"):
				sahneler.yenilgi(_sonuc)
			else:
				_sonuc()

func _ortam_sesi(delta: float) -> void:
	_inilti -= delta
	_fark_ses -= delta
	if _inilti <= 0.0 and dunya.zombiler.size() > 0:
		_inilti = randf_range(1.5, 3.5)
		var z = dunya.zombiler[randi() % dunya.zombiler.size()]
		ses.cal("inilti", -10.0, randf_range(0.8, 1.2), z.p)

func _olaylar() -> void:
	for e in dunya.olaylar:
		if kisi == 1 and _insan() and e["t"] in ["tipi", "final"]:
			var ad: String = "tipi" if e["t"] == "tipi" else "telsiz"
			if ara.ilk(ad):
				_sahne_sira = ad
		sahne.olay(e)
		arayuz.olay(e)
		var p = e.get("p")
		match e["t"]:
			"ates":
				ses.cal(["", "tabanca", "pompali", "tufek", "yay"][e["s"]], -2.0, randf_range(0.95, 1.05), p)
			"vur":
				ses.cal("levye", -4.0, randf_range(0.9, 1.1), p)
			"isabet":
				ses.cal("isabet", -6.0, randf_range(0.85, 1.15), p)
			"zombi_oldu":
				ses.cal("oldu", -4.0, randf_range(0.8, 1.1), p)
			"bos":
				ses.cal("bos", -6.0)
			"doldur":
				ses.cal("doldur", -8.0)
			"silah", "doldu":
				ses.cal("silah", -12.0)
			"aldi", "arandi":
				ses.cal("aldi", -8.0)
			"barikat":
				ses.cal("barikat", -2.0)
			"barikat_vur":
				ses.cal("barikat", -10.0, 0.8, p)
			"barikat_kirildi":
				ses.cal("kirildi", -2.0, 1.0, p)
			"hasar":
				ses.cal("hasar", -2.0, randf_range(0.9, 1.1))
			"fark":
				if _fark_ses <= 0.0:
					_fark_ses = 0.6
					ses.cal("hirilti", -6.0, randf_range(0.85, 1.2), p)
			"suru_uyari":
				ses.cal("suru", -4.0)
			"final":
				ses.cal("telsiz", -4.0)
				ses.cal("suru", -2.0, 0.8)
			"yakti":
				ses.cal("barikat", -6.0, 1.4, p)
				ses.cal("doldur", -10.0, 0.6, p)
			"saat":
				ses.cal("saat", -4.0, 1.0, p)
			"saat_atildi":
				ses.cal("levye", -10.0, 1.4, p)
			"buz_kirildi":
				ses.cal("buz", 0.0, 1.8, p)
				ses.cal("bos", -4.0, 1.6, p)
			"buz_cozuldu":
				ses.cal("buz", -10.0, 2.2, p)
			"patladi":
				ses.cal("patladi", 0.0, 1.0, p)
			"tipi_uyari", "tipi":
				ses.cal("suru", -8.0 if e["t"] == "tipi_uyari" else -3.0, 0.55)
			"yagma_bos":
				ses.cal("hirilti", -4.0, 0.7, p)
			"yagmaci_oldu":
				ses.cal("aldi", -4.0, 0.8, p)
			"ciglik_hazir":
				ses.cal("hirilti", -2.0, 1.7, p)
			"ciglik":
				ses.cal("ciglik", 0.0, 1.0, p)
			"ayaz_patladi":
				ses.cal("buz", 0.0, 1.0, p)
			"son_nefes", "kart":
				ses.cal("aldi", -2.0, 0.7)
			"sargi":
				ses.cal("sargi", -8.0)
			"bitti":
				ses.cal("kurtuldu" if e["sonuc"] == "kurtuldu" else "oldu_son", -2.0)
	dunya.olaylar.clear()
