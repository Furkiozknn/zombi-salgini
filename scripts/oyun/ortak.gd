extends CanvasLayer
## Oyunların ortak köşesi: dil (Türkçe/English), genel ses seviyesi ve oyun sonunda skor paylaşma.
## Web'de seçim tarayıcıda saklanır ve bütün oyunlarda geçerlidir; masaüstünde ve Android uygulamasında user://ortak.cfg.

const Dil := preload("dil.gd")
const Ceviri := preload("ceviri.gd")

var menude := Callable()         # () -> bool: dil ve ses düğmeleri görünsün
var alt_ekran := Callable()      # () -> bool: menünün alt ekranı; Android geri tuşu sayfadan çıkmaz, bir adım döner
var ana_menude := Callable()     # () -> bool: ana menü; Android uygulamasında geri tuşu yalnız burada oyundan çıkar, öteki yerlerde Esc sayılır
var ara_ver := Callable()        # () -> void: Android uygulaması arkaya atılınca oyunu durdurur
var paylas := Callable()         # () -> String: paylaşılacak skor cümlesi ("" ise düğme yok)
var adres := ""                  # paylaşılan bağlantı
var kaynak: PackedStringArray = []   # hazır varlıkların kaynakları; sürüm yazısına dokununca açılır
var _cerceve: bool = OS.has_feature("web") and bool(JavaScriptBridge.eval("window.self !== window.top"))
var _android: bool = OS.has_feature("android")   # mağaza uygulaması; Android tarayıcısı değil
var kose := Vector2(1, 0)        # düğmelerin köşesi (0-1)
var pay_yeri := Vector2(1, 1)  # paylaş düğmesinin yeri (0-1)
var ingilizce := false
var dokunma := false             # parmakla oynanıyor: yazılar ekran tuşlarını anlatır
var ses := 1.0
var taban := 1.0                # oyunun kendi ses kazancı: oyunlar birbirine yakın duyulsun
var dil := Dil.new()

var kalite := Callable()         # (kademe: int) -> void: oyunun kendi hafifletmesi (0 tam, 1 orta, 2 hafif)
var kademe := 0
var _goruntu := "oto"            # oto, net, hafif
var _surum: String = ProjectSettings.get_setting("application/config/version", "")
var _goruntu_d: Button
var _olc_t := -4.0               # hız ölçüm penceresi; açılışın ilk saniyeleri sayılmaz
var _olc_n := 0
var _olc_once := 0.0             # kademe düşürülmeden önceki kare hızı
var _olc_bitti := false
var _olc_dusuk := 0

var _yigin: VBoxContainer
var _kutu: HBoxContainer
var _dil_d: Button
var _ses_y: Label
var _pay_d: Button
var _pay_t := 0.0
var _oyunda := false
var _kaynak_d: Button
var _kaynak_p: PanelContainer
var _kaynak_t := 0.0             # kapanırken aynı dokunuş alttaki menüye geçmesin
var _kaynak_ilk := 0
var _geri_cb: JavaScriptObject   # başvuru tutulmazsa tarayıcı geri çağrısı silinir

## Çizim çözünürlüğü: Godot tuvali devicePixelRatio ile boyutlar. Yavaş aygıtta oran düşürülür, arayüz boyu değişmez.
const ORAN := """(()=>{if(window.foOran)return;const o=window.foOran={k:0};
const g=Object.getOwnPropertyDescriptor(window,'devicePixelRatio')?.get,a=()=>g?g.call(window):1;
Object.defineProperty(window,'devicePixelRatio',{configurable:true,get:()=>Math.min(a(),[2,1.15,0.8][o.k])})})()"""

## Google Play gizlilik metnini uygulamanın içinde de ister.
const GIZLILIK := ["Gizlilik\nOyun kişisel veri toplamaz; reklam, hesap ve izin yok.\nKayıtların yalnız bu cihazda ve açıksa kendi Google yedeğinde durur.\nUygulamayı kaldırınca silinir. Skorunu kime göndereceğini sen seçersin.\nSorular için Google Play sayfasındaki adrese yazabilirsin.",
	"Privacy\nThe game collects no personal data; no ads, no account, no permissions.\nYour save stays on this device and, if enabled, in your own Google backup.\nIt is deleted when you uninstall. You choose who receives a shared score.\nFor questions, write to the address on the Google Play page."]

## Android geri tuşu oyun sırasında sayfayı kapatmaz, oyunu durdurur. Menüde ve durdurulmuşken geri tuşu olağan çalışır.
const GERI := """(()=>{if(window.foGeri)return;let o=false;const it=()=>{if(o&&!(history.state&&history.state.fo))try{history.pushState({fo:1},'')}catch(e){}};
const g=window.foGeri={get oyun(){return o},set oyun(v){o=v;if(g.dok)it()},dok:false,cb:null};
addEventListener('touchend',()=>{g.dok=true;it()},{capture:true,passive:true});
const dur=()=>{if(g.oyun&&g.dok&&g.cb)g.cb()};addEventListener('popstate',dur);
document.addEventListener('fullscreenchange',()=>{if(!document.fullscreenElement)dur()})})()"""


func _init() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	dil.kur(Ceviri.TABLO, Ceviri.DOKUNMA)
	if OS.has_feature("web"):
		dokunma = bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches"))
	elif _android:
		dokunma = true


func _ready() -> void:
	_yigin = VBoxContainer.new()
	_yigin.add_theme_constant_override("separation", 6)
	add_child(_yigin)
	_kutu = HBoxContainer.new()
	_kutu.add_theme_constant_override("separation", 6)
	_yigin.add_child(_kutu)
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", 10)
	alt.alignment = BoxContainer.ALIGNMENT_END
	_yigin.add_child(alt)
	var sv := Label.new()
	sv.text = "v" + _surum if _surum != "" else ""
	sv.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sv.add_theme_font_size_override("font_size", 15)
	sv.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	sv.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	sv.add_theme_constant_override("outline_size", 5)
	if kaynak.is_empty():
		alt.add_child(sv)
	else:
		_kaynak_d = _dugme("", func() -> void: _kaynak_ac(true), alt)
		_kaynak_d.flat = true
		_kaynak_d.add_theme_font_size_override("font_size", 15)
		_kaynak_d.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		_kaynak_d.add_theme_constant_override("outline_size", 5)
	if OS.has_feature("web") or _android:
		_goruntu_d = _dugme("", _goruntu_degis, alt)
	_dil_d = _dugme("", func() -> void: dil_sec(not ingilizce))
	_dugme("-", func() -> void: ses_sec(ses - 0.1))
	_ses_y = Label.new()
	_ses_y.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_ses_y.custom_minimum_size.x = 104
	_ses_y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ses_y.add_theme_font_size_override("font_size", 19)
	_ses_y.add_theme_color_override("font_color", Color.WHITE)
	_ses_y.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_ses_y.add_theme_constant_override("outline_size", 6)
	_kutu.add_child(_ses_y)
	_dugme("+", func() -> void: ses_sec(ses + 0.1))
	_pay_d = _dugme("", _paylas, self)
	_pay_d.visible = false
	_yigin.visible = false
	var varsayilan := "tr" if OS.get_locale_language() == "tr" else "en"
	dil_sec(_oku("dil", varsayilan) == "en" or "--dil=en" in OS.get_cmdline_user_args(), false)
	ses_sec(float(_oku("ses", "1")), false)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(ORAN, true)
	if OS.has_feature("web") or _android:
		_goruntu = _oku("goruntu", "oto")
		var son := _oku(_kademe_adi(), "0")
		_kademe_sec({"net": 0, "hafif": 2}.get(_goruntu, int(son)))
	if OS.has_feature("web"):
		JavaScriptBridge.eval(GERI, true)
		_geri_cb = JavaScriptBridge.create_callback(_geri)
		JavaScriptBridge.get_interface("foGeri").cb = _geri_cb


## Bulunan kademe oyuna ve sürüme özel saklanır: yeni sürüm hızlandıysa yeniden ölçülür.
func _kademe_adi() -> String:
	return "kademe_%d" % hash(str(ProjectSettings.get_setting("application/config/name", "")) + _surum)


func _kademe_sec(k: int) -> void:
	kademe = clampi(k, 0, 2)
	if _android:                    # hafifte 720 satır çizilip ekrana büyütülür
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if kademe > 0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	else:
		JavaScriptBridge.eval("foOran.k=%d" % kademe, true)
	if kalite.is_valid():
		kalite.call(kademe)
	_goruntu_yaz()


func _goruntu_degis() -> void:
	_goruntu = {"oto": "net", "net": "hafif", "hafif": "oto"}[_goruntu]
	_sakla("goruntu", _goruntu)
	_olc_t = -1.0
	_olc_n = 0
	_olc_once = 0.0
	_olc_bitti = false
	_olc_dusuk = 0
	_kademe_sec({"net": 0, "hafif": 2}.get(_goruntu, 0))


func _goruntu_yaz() -> void:
	if _goruntu_d != null:
		_goruntu_d.text = ("Graphics: " if ingilizce else "Görüntü: ") + ({"oto": "Auto", "net": "Sharp", "hafif": "Light"} if ingilizce else {"oto": "Otomatik", "net": "Net", "hafif": "Hafif"})[_goruntu]


## Otomatik: üç saniyelik ortalama iki kez 48 karenin altındaysa çözünürlük bir kademe iner; inmek hız kazandırmadıysa geri alınır.
func _hiz_olc(dt: float) -> void:
	if _goruntu != "oto" or _olc_bitti:
		return
	if dt > 0.7:                    # sekme arkadaydı ya da yükleme takıldı
		_olc_t = -1.0
		_olc_n = 0
		return
	_olc_t += dt
	if _olc_t < 0.0:
		return
	_olc_n += 1
	if _olc_t < 3.0:
		return
	var hiz := _olc_n / _olc_t
	_olc_t = -0.7
	_olc_n = 0
	if _olc_once > 0.0 and hiz < _olc_once * 1.07:
		_olc_bitti = true
		_kademe_sec(kademe - 1)
		_sakla(_kademe_adi(), str(kademe))
		return
	_olc_once = 0.0
	_olc_dusuk = _olc_dusuk + 1 if hiz < 48.0 else 0
	if _olc_dusuk >= 2 and kademe < 2:      # tek yavaş pencere açılış takılması olabilir
		_olc_dusuk = 1
		_olc_once = hiz
		_kademe_sec(kademe + 1)
		_sakla(_kademe_adi(), str(kademe))


func _geri(_a: Array) -> void:
	for bas in [true, false]:
		var e := InputEventKey.new()
		e.set_meta(&"ekran_tusu", true)
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = bas
		Input.parse_input_event(e)


func _notification(ne: int) -> void:
	if not _android:
		return
	if ne == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _kaynak_p != null:
			_kaynak_ac(false)
		elif ana_menude.is_valid() and ana_menude.call():
			get_tree().quit()
		else:
			_geri([])
	elif ne == NOTIFICATION_APPLICATION_PAUSED and ara_ver.is_valid():
		ara_ver.call()


## `-- --dil=en` ile açılırsa kapanırken çevrilmemiş metinleri yazar (çeviri denetimi).
func _exit_tree() -> void:
	if "--dil=en" in OS.get_cmdline_user_args():
		for s: String in dil.eksik:
			print("EKSIK ", JSON.stringify(s))
	TranslationServer.remove_translation(dil)


func _dugme(metin: String, is_: Callable, ana: Node = null) -> Button:
	var b := Button.new()
	b.text = metin
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(46, 42)
	b.add_theme_font_size_override("font_size", 19)
	for d in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.09, 0.1, 0.14, 0.82) if d == "normal" else Color(0.25, 0.28, 0.36, 0.95)
		s.border_color = Color(1, 1, 1, 0.45)
		s.set_border_width_all(2)
		s.set_corner_radius_all(8)
		s.content_margin_left = 14
		s.content_margin_right = 14
		b.add_theme_stylebox_override(d, s)
	for r in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(r, Color.WHITE)
	b.pressed.connect(is_)
	(ana if ana != null else _kutu).add_child(b)
	return b


func _process(dt: float) -> void:
	if _kaynak_t > 0.0:
		_kaynak_t -= dt
		if _kaynak_t <= 0.0:
			_kaynak_ac(false)
	var b := get_viewport().get_visible_rect().size
	# itch.io çerçevesinde sağ alt köşeyi tam ekran düğmesi kaplar: oradaki düğmeler sola kayar.
	var bos := Vector2(b.x * 0.058, 0) if _cerceve else Vector2.ZERO
	if OS.has_feature("web") or _android:
		_hiz_olc(dt)
	_yigin.visible = menude.is_valid() and menude.call()
	var geri_oyunda: bool = not _yigin.visible or (alt_ekran.is_valid() and alt_ekran.call())
	if _oyunda != geri_oyunda:
		_oyunda = geri_oyunda
		if OS.has_feature("web"):
			JavaScriptBridge.eval("foGeri.oyun=%s" % str(_oyunda), true)
	if _yigin.visible:
		_yigin.size = Vector2.ZERO
		_yigin.position = (b - _yigin.size) * kose + Vector2(14, 14) * (Vector2.ONE - kose * 2.0) - bos * floorf(kose.x * kose.y)
	var metin: String = paylas.call() if paylas.is_valid() else ""
	_pay_d.visible = metin != ""
	_pay_t = maxf(0.0, _pay_t - dt)
	if _pay_d.visible:
		_pay_d.text = ("Copied" if ingilizce else "Kopyalandı") if _pay_t > 0.0 else ("Share score" if ingilizce else "Skoru paylaş")
		_pay_d.size = Vector2.ZERO
		_pay_d.position = (b - _pay_d.size) * pay_yeri + Vector2(14, 14) * (Vector2.ONE - pay_yeri * 2.0) - bos * floorf(pay_yeri.x * pay_yeri.y)


## Kaynak penceresi: her tuş ve dokunuş kapatır.
func _kaynak_ac(ac: bool) -> void:
	if _kaynak_p != null:
		_kaynak_p.queue_free()
		_kaynak_p = null
	if not ac:
		return
	_kaynak_p = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.1, 0.14, 0.97)
	s.border_color = Color(1, 1, 1, 0.45)
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(24)
	_kaynak_p.add_theme_stylebox_override("panel", s)
	var y := Label.new()
	y.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	y.text = ("Credits" if ingilizce else "Kaynaklar") + "\n\n" + "\n".join(kaynak) + "\nGodot Engine · godotengine.org/license · MIT" + ("\n\n" + GIZLILIK[int(ingilizce)] if _android else "")
	y.add_theme_font_size_override("font_size", 21)
	y.add_theme_color_override("font_color", Color.WHITE)
	_kaynak_p.add_child(y)
	add_child(_kaynak_p)
	_kaynak_ilk = Time.get_ticks_msec()
	_kaynak_p.position = (get_viewport().get_visible_rect().size - _kaynak_p.get_combined_minimum_size()) / 2.0


## Gerçek bir klavye mi: telefonun geri ve ses tuşları da tuş olayı gönderir, onlar sayılmaz.
static func klavye(e: InputEventKey) -> bool:
	return (e.keycode > KEY_NONE and e.keycode < KEY_SPECIAL) or e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ENTER, KEY_TAB, KEY_SHIFT, KEY_CTRL]


func _input(e: InputEvent) -> void:
	if _kaynak_p != null and not e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		# Açan dokunuşun kendi bırakma olayı pencereyi hemen kapatmasın.
		if not e.is_pressed() and _kaynak_t <= 0.0 and Time.get_ticks_msec() - _kaynak_ilk > 250 and (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey):
			_kaynak_t = 0.15
		return
	var d := dokunma
	if e is InputEventScreenTouch:
		d = true
	elif e is InputEventKey and e.pressed and not e.has_meta(&"ekran_tusu") and klavye(e):
		d = false
	if d != dokunma:
		dokunma = d
		dil_sec(ingilizce, false)


func dil_sec(en: bool, yaz := true) -> void:
	ingilizce = en
	TranslationServer.remove_translation(dil)
	dil.sec(en, dokunma)
	if en or dokunma:
		TranslationServer.add_translation(dil)
	TranslationServer.set_locale("en" if en else "tr")
	get_tree().root.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
	_dil_d.text = "Türkçe" if en else "English"
	if _kaynak_d != null:
		_kaynak_d.text = "v" + _surum + ((" · credits" if en else " · kaynaklar") if not _android else (" · credits, privacy" if en else " · kaynaklar, gizlilik"))
	_goruntu_yaz()
	_ses_yaz()
	if yaz:
		_sakla("dil", "en" if en else "tr")


func ses_sec(v: float, yaz := true) -> void:
	ses = clampf(snappedf(v, 0.1), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(ses * ses * taban, 0.00001)))
	_ses_yaz()
	if yaz:
		_sakla("ses", str(ses))


func _ses_yaz() -> void:
	_ses_y.text = ("Volume %d" if ingilizce else "Ses %d") % roundi(ses * 10.0)


func _oku(ad: String, yoksa: String) -> String:
	if OS.has_feature("web"):
		var v: Variant = JavaScriptBridge.eval("(()=>{try{return localStorage.getItem('fo_%s')||''}catch(e){return ''}})()" % ad, true)
		return str(v) if v is String and v != "" else yoksa
	var c := ConfigFile.new()
	return str(c.get_value("ortak", ad, yoksa)) if c.load("user://ortak.cfg") == OK else yoksa


func _sakla(ad: String, deger: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('fo_%s','%s')}catch(e){}" % [ad, deger], true)
		return
	var c := ConfigFile.new()
	c.load("user://ortak.cfg")
	c.set_value("ortak", ad, deger)
	c.save("user://ortak.cfg")


## Telefonda paylaşma menüsü, bilgisayarda panoya kopyalama.
func _paylas() -> void:
	var metin := tr(paylas.call())
	if _android:
		var etkinlik: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
		var niyet: Variant = JavaClassWrapper.wrap("android.content.Intent")
		var n: Variant = niyet.Intent("android.intent.action.SEND")
		n.setType("text/plain")
		n.putExtra("android.intent.extra.TEXT", metin + " " + adres)
		etkinlik.startActivity(niyet.createChooser(n, "Share score" if ingilizce else "Skoru paylaş"))
		return
	_pay_t = 2.0
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(metin + " " + adres)
		return
	JavaScriptBridge.eval("""(async()=>{const t=%s,u=%s,s=t+' '+u;
if(navigator.share&&matchMedia('(pointer: coarse)').matches){try{await navigator.share({text:t,url:u});return}catch(e){if(e.name==='AbortError')return}}
try{await navigator.clipboard.writeText(s)}catch(e){const a=document.createElement('textarea');a.value=s;document.body.appendChild(a);a.select();document.execCommand('copy');a.remove()}})()""" % [JSON.stringify(metin), JSON.stringify(adres)], true)
