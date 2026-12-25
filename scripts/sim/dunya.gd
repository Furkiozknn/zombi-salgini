extends RefCounted
## Oyunun bütün durumu ve kuralları. Görüntüden ve girdiden bağımsız: her kare oyuncu komutlarıyla ilerletilir,
## görüntü ve ses 'olaylar' listesini okur. (İleride çevrimiçi: ev sahibi bu nesneyi koşturur, komutları toplar.)

const S = preload("res://scripts/sim/sabit.gd")
const Harita = preload("res://scripts/sim/harita.gd")
const Komut = preload("res://scripts/sim/komut.gd")

class Oyuncu:
	var no := 1
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var yon := Vector2.RIGHT
	var can := 100.0
	var can_max := 100.0
	var dayan := 3.0
	var silahlar := [true, true, false, false, false]
	var silah := 1
	var biten := 0                 # mermisi bitince kendiliğinden bırakılan silah: mermi bulununca geri alınır
	var sarjor := [0, 12, 0, 0, 0]
	var yedek := {"tabanca": 18, "fisek": 0, "tufek": 0, "ok": 0}
	var karakter := "bekci"
	var bekleme := 0.0
	var doldurma := 0.0           # kalan doldurma süresi
	var sargi_n := 1
	var parca := 0
	var tahta := 0
	var sargi_sure := 0.0
	var etk_hedef := ""
	var etk_sure := 0.0
	var dustu := false
	var kanama := 0.0
	var olu := false
	var bindi := false
	var bloom := 0.0
	var gelis := {}
	var adim_ses := 0.0
	var oldurme := 0
	var ates := 0
	var isabet := 0
	var mesafe := 0.0
	var hasar_yedi := 0.0
	var son_hasar := 99.0
	var isi := 100.0
	var saat_n := 1               # çalar saat
	var cep_soba := 0             # marketten: donmaya az kala yanan cep sobası
	var dondu := 0.0              # donarak kaybedilen can (istatistik)

	func ayakta() -> bool:
		return not dustu and not olu and not bindi

class Zombi:
	var id := 0
	var p := Vector2.ZERO
	var tur := 0
	var can := 5.0
	var r := 12.0
	var durum := 0                # 0 dolaşma, 1 ses peşinde, 2 kovalama
	var hedef := Vector2.ZERO
	var bekleme := 0.0
	var gez := Vector2.ZERO
	var gez_sure := 0.0
	var itme := Vector2.ZERO
	var parlama := 0.0
	var algi := 0.0
	var kayip := 0.0
	var hiz_carpan := 1.0
	var donuk := false            # buz tuttu: kıpırdamaz, levyeyle kırılır
	var coz := 0.0                # çözülme ilerlemesi (0-1)
	var don_sayac := 0.0          # donmasına ya da çözülmesine kalan
	var heykel := false           # koşu başından beri donmuş: tipi bitince çözülmez
	var oyalama := 0.0            # çalar saatin peşinde
	var adim := 0.0
	var ciglik := 0.0             # çığırtkan bağırmaya hazırlanıyor (kalan süre)
	var ciglik_bekle := 0.0
	var ofke := 0.0               # çığlık duydu: bir süre hızlı
	var bakis := 0.0              # yalnız görüntü: yumuşayan dönüş açısı
	var uzak := false             # ekrandan uzakta: seyrek hesaplanır
	var bek_dt := 0.0             # uzaktayken biriken süre

var harita: Harita
var tohum := 0
var oyuncular: Array = []
var zombiler: Array = []
var yerler: Array = []
var kaplar: Array = []
var barikatlar := {}             # hücre indisi -> can
var olaylar: Array = []
var akis := PackedInt32Array()
var faz := "yol"                 # yol, final, inis, bitti
var sonuc := ""                  # kurtuldu, oldu
var zaman := 0.0
var final_sure := 0.0
var final_toplam := 0.0
var binis := 0.0
var suru_sayac := 120.0
var suru_uyari_verildi := false
var suru_yon := Vector2.RIGHT
var suru_sayisi := 0
var pil := 0                     # ekip ortak: bulunan telsiz pilleri
var atesler: Array = []          # {p, tur, kalan}: kalan > 0 iken yanar
var saatler: Array = []          # {p, kalan}: çalan çalar saatler
var yagma_acildi := false        # yağmacının boşalttığı dolap açıldı mı
var _ates_ses := 4.0
var tipi := 0.0                  # kalan tipi süresi (0: yok)
var tipi_sayac := 150.0          # bir sonraki tipiye kalan
var tipi_uyari_verildi := false
var tezgah_acik := -1            # tezgâh menüsü açık olan oyuncu
var _akis_sayac := 0.0
var _nufus_sayac := 10.0
var _final_dalga := 0.0
var _rng := RandomNumberGenerator.new()
var _zid := 0
var _adim_no := 0
var _izgara := {}
var kartlar := {}                # ekibin seçtiği kartlar
var kart_hak := 0                # seçilmeyi bekleyen kart sayısı (telsiz pili başına bir)
var kart_secenek: Array = []
var son_nefes_bitti := false
var _krng := RandomNumberGenerator.new()
var cephane := {}                # marketten getirilenler {ürün: adet}

func _init(t: int, kisi: int = 1, karakterler: Array = [], getirilen := {}) -> void:
	tohum = t
	cephane = getirilen
	_rng.seed = t * 7919 + 13
	_krng.seed = t * 104729 + 7
	harita = Harita.new(t)
	for i in kisi:
		var o := Oyuncu.new()
		o.no = i + 1
		o.p = harita.baslangic + Vector2(i * 28.0, 0)
		_karakter_kur(o, karakterler[i] if i < karakterler.size() else "bekci")
		oyuncular.append(o)
	_cephane_kur()
	for z in harita.zombiler:
		var zz := _zombi_ekle(z["p"], z["tur"], 0)
		if z["tur"] < 2 and disarida(zz.p) and posmod(zz.id * 37 + t, 100) < S.HEYKEL_ORAN * 100.0:
			zz.donuk = true
			zz.heykel = true
		elif z["tur"] == 0:
			var zar := posmod(zz.id * 61 + t * 3, 100)
			var bolge: float = harita.bolge(zz.p)
			if zar < 4 and bolge > 0.3:
				_tur_degis(zz, S.CIGIRTKAN)
			elif zar >= 96 and bolge > 0.35:
				_tur_degis(zz, S.AYAZ)
	for y in harita.yerler:
		yerler.append(y.duplicate())
	for k in harita.kaplar:
		kaplar.append({"p": k["p"], "esya": k["esya"].duplicate(true), "acik": k["acik"]})
	_yay_koy()
	for a in harita.atesler:
		atesler.append({"p": a["p"], "tur": a["tur"], "kalan": S.VARIL_SURE * 0.8 if a["yanik"] else 0.0})
	suru_sayac = _rng.randf_range(S.SURU_ARALIK[0], S.SURU_ARALIK[1])
	tipi_sayac = S.TIPI_ILK
	akis.resize(S.W * S.H)
	_akis_hesapla()

func _karakter_kur(o: Oyuncu, id: String) -> void:
	o.karakter = id
	match id:
		"hemsire":
			o.sargi_n = 3
			o.yedek["tabanca"] = 12
		"marangoz":
			o.tahta = 3
			o.yedek["tabanca"] = 6
		"kurye":
			o.can_max = 80.0
			o.can = 80.0
	o.dayan = dayan_max(o)

func guc(id: String) -> int:
	return int(cephane.get(id, 0))

## Marketten alınanlar koşuya girer: tek seferlikler sırayla dağıtılır, kalıcılar bütün ekibindir.
func _cephane_kur() -> void:
	for id: String in ["sargi", "mermi", "tahta", "saat"]:
		for i in guc(id):
			var o: Oyuncu = oyuncular[i % oyuncular.size()]
			match id:
				"sargi": o.sargi_n += 1
				"mermi": o.yedek["tabanca"] += 12
				"tahta": o.tahta = mini(o.tahta + 2, 6)
				"saat": o.saat_n = mini(o.saat_n + 1, S.SAAT_EN_COK)
	if guc("pompali") > 0:
		var p: Oyuncu = oyuncular[0]
		p.silahlar[2] = true
		p.sarjor[2] = sarjor_boy(p, 2)
		p.yedek["fisek"] += 6
	for o: Oyuncu in oyuncular:
		o.yedek["tabanca"] += 6 * guc("kemer")
		o.cep_soba = guc("soba")
		if guc("yay") > 0:
			o.silahlar[S.YAY] = true
			o.sarjor[S.YAY] = 1
			o.yedek["ok"] += 5

## Koşu bitince depoya giden parça: kurtulan hepsini ve ödülünü, düşen yarısını götürür.
func depo_kazanci() -> int:
	var parca := 0
	var oldurme := 0
	for o: Oyuncu in oyuncular:
		parca += o.parca
		oldurme += o.oldurme
	if sonuc == "kurtuldu":
		parca += S.DEPO_KURTULUS
	else:
		parca = ceili(parca * 0.5)
	# oynanmış her koşu bir iki parça getirir; hemen ölüp yeniden başlamak getirmez
	var taban := 0
	if oldurme > 0:
		taban = int(zaman >= S.DEPO_TABAN_SURE) + int(zaman >= S.DEPO_TABAN_SURE * 4.0)
	return maxi(parca + oldurme / S.DEPO_ZOMBI, taban)

func _tur_degis(z: Zombi, tur: int) -> void:
	z.tur = tur
	z.can = S.ZOMBILER[tur]["can"]
	z.r = S.ZOMBILER[tur]["r"]

## Yay: yolun ilk yarısında, içinde silah ve pil olmayan bir dolapta. Birkaç dolaba da ok konur.
func _yay_koy() -> void:
	var aday := []
	for i in kaplar.size():
		if kaplar[i]["acik"] or i == harita.yagma_kap or kaplar[i]["esya"].any(func(e): return e["tur"] in ["silah", "pil"]):
			continue
		var b: float = harita.bolge(harita.merkez(kaplar[i]["p"]))
		if b > 0.06 and b < 0.45:
			aday.append(i)
		if _krng.randf() < 0.12:
			kaplar[i]["esya"].append({"tur": "ok", "n": 4})
	if not aday.is_empty():
		kaplar[aday[_krng.randi() % aday.size()]]["esya"].append_array([{"tur": "silah", "n": S.YAY}, {"tur": "ok", "n": 8}])

# ------------------------------------------------------------------ kartlar

func _kart_hazirla() -> void:
	kart_secenek.clear()
	var kalan := S.KARTLAR.filter(func(k): return not kartlar.has(k["id"]))
	while kart_secenek.size() < 3 and not kalan.is_empty():
		kart_secenek.append(kalan.pop_at(_krng.randi() % kalan.size()))
	if kart_secenek.is_empty():
		kart_hak = 0

func kart_sec(i: int) -> bool:
	if kart_hak <= 0 or i < 0 or i >= kart_secenek.size():
		return false
	var id: String = kart_secenek[i]["id"]
	kartlar[id] = true
	kart_hak -= 1
	# Mola: kart seçen ekip biraz toparlanır.
	for o: Oyuncu in oyuncular:
		if o.ayakta():
			o.can = minf(o.can_max, o.can + S.KART_CAN)
			o.isi = minf(S.ISI_MAX, o.isi + S.KART_ISI)
			o.yedek["tabanca"] += S.KART_MERMI
	if id == "saatli_bomba":
		for o: Oyuncu in oyuncular:
			o.saat_n = mini(o.saat_n + 1, S.SAAT_EN_COK)
	_olay({"t": "kart", "id": id})
	kart_secenek.clear()
	if kart_hak > 0:
		_kart_hazirla()
	return true

# ------------------------------------------------------------------ yardımcılar

func dayan_max(o: Oyuncu) -> float:
	return S.DAYANIKLILIK * (1.5 if o.gelis.has("sessiz") else 1.0) * (1.4 if o.karakter == "kurye" else 1.0)

func hucre(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / S.T)), int(floor(p.y / S.T)))

func kati_hucre(x: int, y: int) -> bool:
	var tt := harita.t(x, y)
	if S.kati(tt):
		return true
	return tt == S.KAPI and barikatlar.has(y * S.W + x)

func disarida(p: Vector2) -> bool:
	var c := hucre(p)
	return not S.ic_mi(harita.t(c.x, c.y))

func kati_nokta(p: Vector2) -> bool:
	var c := hucre(p)
	return kati_hucre(c.x, c.y)

func gorus(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 10.0)
	for i in range(1, n):
		if kati_nokta(a + d * (float(i) / n)):
			return false
	return true

func _coz(p: Vector2, r: float) -> Vector2:
	for it in 2:
		var once := p
		var x0 := int(floor((p.x - r) / S.T))
		var x1 := int(floor((p.x + r) / S.T))
		var y0 := int(floor((p.y - r) / S.T))
		var y1 := int(floor((p.y + r) / S.T))
		for yy in range(y0, y1 + 1):
			for xx in range(x0, x1 + 1):
				if not kati_hucre(xx, yy):
					continue
				var en := Vector2(clampf(p.x, xx * S.T, (xx + 1) * S.T), clampf(p.y, yy * S.T, (yy + 1) * S.T))
				var d := p - en
				var l := d.length()
				if l < r:
					if l > 0.001:
						p += d / l * (r - l)
					else:
						p.y -= r
		if p == once:
			break                    # duvara değmedi: ikinci tur aynı sonucu verir
	return p

func ayakta_oyuncular() -> Array:
	var a := []
	for o: Oyuncu in oyuncular:
		if o.ayakta():
			a.append(o)
	return a

func merkez() -> Vector2:
	var m := Vector2.ZERO
	var n := 0
	for o: Oyuncu in oyuncular:
		if not o.olu and not o.bindi:
			m += o.p
			n += 1
	if n > 0:
		return m / n
	# herkes öldüyse kamera ve sonuç ekranı son yerde kalsın (helikoptere binenler pistte)
	for o: Oyuncu in oyuncular:
		m += harita.tahliye if o.bindi else o.p
	return m / oyuncular.size()

func sarjor_boy(o: Oyuncu, i: int) -> int:
	var b: int = S.SILAHLAR[i]["sarjor"]
	return int(ceil(b * 1.5)) if o.gelis.has("sarjor") else b

func _olay(d: Dictionary) -> void:
	olaylar.append(d)

func _zombi_ekle(p: Vector2, tur: int, durum: int) -> Zombi:
	var z := Zombi.new()
	_zid += 1
	z.id = _zid
	z.p = p
	z.tur = tur
	z.can = S.ZOMBILER[tur]["can"]
	z.r = S.ZOMBILER[tur]["r"]
	z.durum = durum
	z.hiz_carpan = _rng.randf_range(0.85, 1.15)
	z.algi = _rng.randf() * 0.25
	z.gez = Vector2.from_angle(_rng.randf() * TAU)
	zombiler.append(z)
	return z

# ------------------------------------------------------------------ ana adım

func adim(dt: float, komutlar: Array) -> void:
	if faz == "bitti":
		return
	zaman += dt
	for i in oyuncular.size():
		var k: Komut = komutlar[i] if i < komutlar.size() and komutlar[i] != null else Komut.new()
		_oyuncu_adim(oyuncular[i], k, dt)
	_akis_sayac -= dt
	if _akis_sayac <= 0.0:
		_akis_sayac = 0.3
		_akis_hesapla()
	_izgara_kur()
	_adim_no += 1
	for z: Zombi in zombiler.duplicate():
		z.bek_dt += dt
		if z.uzak and (_adim_no + z.id) % 4 != 0 and z.bek_dt < 0.1:
			continue                 # uzaktaki zombi dört adımda bir, birikmiş süreyle yürür
		_zombi_adim(z, z.bek_dt)
		z.bek_dt = 0.0
	_esya_topla()
	_atesler_adim(dt)
	_saatler_adim(dt)
	_tipi_adim(dt)
	_suru(dt)
	_nufus(dt)
	_faz_adim(dt)

# ------------------------------------------------------------------ oyuncu

func _oyuncu_adim(o: Oyuncu, k: Komut, dt: float) -> void:
	o.son_hasar += dt
	if o.olu or o.bindi:
		return
	if o.dustu:
		o.kanama -= dt
		o.v = Vector2.ZERO
		if o.kanama <= 0.0:
			o.olu = true
			o.dustu = false
			_olay({"t": "olu", "o": o.no, "p": o.p})
		return
	o.bekleme = maxf(o.bekleme - dt, 0.0)
	o.bloom = maxf(o.bloom - dt * 0.9, 0.0)
	if k.nisan.length() > 0.1:
		o.yon = k.nisan.normalized()
	# silah seçimi
	if k.silah >= 0 and k.silah < S.SILAHLAR.size() and o.silahlar[k.silah] and k.silah != o.silah:
		_silah_sec(o, k.silah)
	elif k.silah_kay != 0:
		var s := o.silah
		for i in S.SILAHLAR.size():
			s = posmod(s + k.silah_kay, S.SILAHLAR.size())
			if o.silahlar[s]:
				break
		if s != o.silah:
			_silah_sec(o, s)
	# hareket
	var h := k.hareket.limit_length(1.0)
	var hiz := S.OYUNCU_HIZ
	var usuyor := o.isi < S.ISI_SOGUK and guc("bot") == 0
	var kosuyor := k.kos and h.length() > 0.2 and o.dayan > 0.0 and o.sargi_sure <= 0.0 and not usuyor
	if kosuyor:
		hiz = S.KOSU_HIZ
		o.dayan = maxf(o.dayan - dt, 0.0)
		o.adim_ses -= dt
		if o.adim_ses <= 0.0 and not o.gelis.has("sessiz"):
			o.adim_ses = 0.45
			_gurultu(o.p, 150.0)
	else:
		o.dayan = minf(o.dayan + dt * (0.55 if h.length() > 0.2 else 0.9), dayan_max(o))
	if o.sargi_sure > 0.0:
		hiz *= 0.5
	if usuyor:
		hiz *= 0.85
	if o.karakter == "kurye":
		hiz *= 1.1
	o.v = o.v.lerp(h * hiz, minf(dt * 14.0, 1.0))
	var once := o.p
	o.p = _coz(o.p + o.v * dt, S.OYUNCU_R)
	o.mesafe += once.distance_to(o.p)
	# oyuncular birbirinin içinden geçmesin
	for b: Oyuncu in oyuncular:
		if b != o and b.ayakta():
			var d: Vector2 = o.p - b.p
			if d.length() < S.OYUNCU_R * 2.0 and d.length() > 0.01:
				o.p = _coz(o.p + d.normalized() * (S.OYUNCU_R * 2.0 - d.length()) * 0.5, S.OYUNCU_R)
	_isi_adim(o, dt)
	if not o.ayakta():
		return
	# sargı
	if o.sargi_sure > 0.0:
		o.sargi_sure -= dt
		if o.sargi_sure <= 0.0:
			o.can = minf(o.can + S.SARGI_CAN + (20.0 if o.karakter == "hemsire" else 0.0), o.can_max)
			_olay({"t": "sargi_bitti", "o": o.no, "p": o.p})
	elif k.sargi and o.sargi_n > 0 and o.can < o.can_max:
		o.sargi_n -= 1
		o.sargi_sure = S.SARGI_SURE
		_olay({"t": "sargi", "o": o.no, "p": o.p})
	if k.firlat and o.saat_n > 0:
		_saat_at(o)
	# doldurma
	var sil: Dictionary = S.SILAHLAR[o.silah]
	if o.doldurma > 0.0:
		o.doldurma -= dt
		if o.doldurma <= 0.0:
			_doldurma_bitti(o)
	elif k.doldur:
		_doldur_basla(o)
	# ateş
	var istek := k.ates if sil["otomatik"] else k.ates_bas
	if istek and o.sargi_sure <= 0.0:
		if S.TEK_TEK_DOLDUR[o.silah] and o.doldurma > 0.0 and o.sarjor[o.silah] > 0:
			o.doldurma = 0.0
		if o.bekleme <= 0.0 and o.doldurma <= 0.0:
			if o.silah == 0:
				_vur(o)
			elif o.sarjor[o.silah] > 0:
				_ates(o)
			else:
				o.bekleme = 0.25
				_olay({"t": "bos", "o": o.no, "p": o.p})
				if o.yedek[sil["mermi"]] > 0:
					_doldur_basla(o)
				else:
					_mermi_bitti(o)
	# etkileşim
	_etkilesim(o, k, dt)

## Vücut ısısı: dışarıda hızlı, içeride yavaş düşer; yanan ateşin yanında ısınılır. Kalın mont kaybı azaltır.
func _isi_adim(o: Oyuncu, dt: float) -> void:
	if yanan_ates_yakin(o.p):
		o.isi = minf(S.ISI_MAX, o.isi + S.ISI_ATES * dt)
		return
	var c := hucre(o.p)
	var ic := S.ic_mi(harita.t(c.x, c.y))
	var kayip := S.ISI_IC if ic else S.ISI_DIS
	if tipi > 0.0:
		kayip = S.ISI_TIPI_IC if ic else S.ISI_TIPI_DIS
	if o.gelis.has("can"):
		kayip *= 0.6
	if kartlar.has("kar_derisi"):
		kayip *= 0.5
	o.isi = maxf(0.0, o.isi - kayip * dt)
	if o.isi < S.SOBA_ESIK and o.cep_soba > 0:
		o.cep_soba -= 1
		o.isi += S.SOBA_ISI
		_olay({"t": "cep_soba", "o": o.no, "p": o.p})
	if o.isi <= 0.0:
		o.can -= S.DONMA_HASAR * dt
		o.dondu += S.DONMA_HASAR * dt
		if o.can <= 0.0:
			o.can = 0.5
			hasar_al(o, 1.0, o.p + Vector2(0, 1))

func yanan_ates_yakin(p: Vector2) -> bool:
	for a in atesler:
		if float(a["kalan"]) > 0.0 and (a["p"] as Vector2).distance_to(p) < S.ATES_R:
			return true
	return false

## En yakın ateş (yanan=true ise yalnız yananlar); yoksa Vector2(-1,-1).
func en_yakin_ates(p: Vector2, yanan: bool) -> Vector2:
	var en := Vector2(-1, -1)
	var ed := INF
	for a in atesler:
		if a.has("patladi") or (yanan and float(a["kalan"]) <= 0.0):
			continue
		var d := (a["p"] as Vector2).distance_to(p)
		if d < ed:
			ed = d
			en = a["p"]
	return en

## Telsiz şimdi açılırsa helikoptere kaç saniye dayanmak gerekir (şafaktan önce daha uzun).
func final_tahmini() -> float:
	return minf(S.FINAL_MAX, S.FINAL_SURE + maxf(0.0, S.SAFAK - zaman) * S.FINAL_EK) * (0.8 if guc("anten") > 0 else 1.0)

## Oyun saati metni: 00:00'da başlar, şafak 05:00.
func saat_metni() -> String:
	var dk := int(zaman / S.SAFAK * 300.0)
	return "%02d:%02d" % [(dk / 60) % 24, dk % 60]

func yagmaci() -> Zombi:
	for z: Zombi in zombiler:
		if z.tur == S.YAGMACI:
			return z
	return null

func _tipi_adim(dt: float) -> void:
	if tipi > 0.0:
		tipi -= dt
		if tipi <= 0.0:
			tipi = 0.0
			tipi_sayac = _rng.randf_range(S.TIPI_ARALIK[0], S.TIPI_ARALIK[1])
			_olay({"t": "tipi_bitti"})
		return
	if faz != "yol":
		return
	tipi_sayac -= dt
	if not tipi_uyari_verildi and tipi_sayac <= S.TIPI_UYARI:
		tipi_uyari_verildi = true
		_olay({"t": "tipi_uyari"})
	if tipi_sayac <= 0.0:
		tipi = S.TIPI_SURE
		tipi_uyari_verildi = false
		_olay({"t": "tipi"})

func _atesler_adim(dt: float) -> void:
	_ates_ses -= dt
	var ses := _ates_ses <= 0.0
	if ses:
		_ates_ses = 4.0
	for a in atesler:
		if float(a["kalan"]) <= 0.0:
			continue
		a["kalan"] = float(a["kalan"]) - dt
		if float(a["kalan"]) <= 0.0:
			_olay({"t": "sondu", "p": a["p"]})
		elif ses:
			_gurultu(a["p"], S.ATES_GURULTU)

## Çalar saat: baktığın yöne atılır, duvarda durur, çalarken çevredeki zombileri kendine çeker.
func _saat_at(o: Oyuncu) -> void:
	o.saat_n -= 1
	var p := o.p
	var n := int(S.SAAT_MENZIL / 8.0)
	for i in range(1, n + 1):
		var q := o.p + o.yon * (i * 8.0)
		if kati_nokta(q):
			break
		p = q
	saatler.append({"p": p, "kalan": S.SAAT_SURE + (4.0 if guc("siren") > 0 else 0.0), "ses": 0.0})
	_olay({"t": "saat_atildi", "o": o.no, "a": o.p, "p": p})

func _saatler_adim(dt: float) -> void:
	for i in range(saatler.size() - 1, -1, -1):
		var s: Dictionary = saatler[i]
		s["kalan"] = float(s["kalan"]) - dt
		s["ses"] = float(s["ses"]) - dt
		if float(s["ses"]) <= 0.0:
			s["ses"] = 0.5
			_olay({"t": "saat", "p": s["p"]})
			for z: Zombi in zombiler:
				if z.donuk or z.tur == S.YAGMACI or z.p.distance_to(s["p"]) > S.SAAT_R * (1.25 if guc("siren") > 0 else 1.0):
					continue
				var o := _en_yakin_oyuncu(z.p)
				if o != null and o.p.distance_to(z.p) < S.SAAT_YAKIN:
					continue
				z.durum = 1
				z.oyalama = 1.0
				z.hedef = (s["p"] as Vector2) + Vector2.from_angle(z.id * 2.4) * 20.0
		if float(s["kalan"]) <= 0.0:
			saatler.remove_at(i)
			if kartlar.has("saatli_bomba"):
				_bomba(s["p"])

## Saatli bomba kartı: çalar saat susarken yalnız zombilere zarar verir.
func _bomba(p: Vector2) -> void:
	_olay({"t": "patladi", "p": p, "saat": true})
	for z: Zombi in zombiler.duplicate():
		var d := z.p.distance_to(p)
		if d < S.BOMBA_R + z.r:
			_zombi_vur(z, S.BOMBA_HASAR * lerpf(1.0, 0.4, clampf(d / S.BOMBA_R, 0.0, 1.0)), (z.p - p).normalized() * 260.0, null)

## Yanan varil patlar: çevresindeki zombilere ve oyunculara mesafeyle azalan hasar; varil bir daha yanmaz.
func _varil_patla(ai: int, o: Oyuncu) -> void:
	var a: Dictionary = atesler[ai]
	a["kalan"] = 0.0
	a["patladi"] = true
	var p: Vector2 = a["p"]
	_olay({"t": "patladi", "p": p})
	for z: Zombi in zombiler.duplicate():
		var d := z.p.distance_to(p)
		if d < S.PATLAMA_R + z.r:
			_zombi_vur(z, S.PATLAMA_HASAR * lerpf(1.0, 0.35, clampf(d / S.PATLAMA_R, 0.0, 1.0)), (z.p - p).normalized() * 320.0, o)
	for b: Oyuncu in oyuncular:
		var d2 := b.p.distance_to(p)
		if d2 < S.PATLAMA_R:
			hasar_al(b, S.PATLAMA_OYUNCU * lerpf(1.0, 0.3, d2 / S.PATLAMA_R), p)
	_gurultu(p, 1000.0)

## Donma ve çözülme. Donuk kaldıysa true (zombi bu adımda kıpırdamaz).
func _buz_adim(z: Zombi, dt: float) -> bool:
	if not z.donuk:
		if tipi <= 0.0 or z.tur >= 2:
			z.don_sayac = 0.0
			return false
		if not disarida(z.p) or yanan_ates_yakin(z.p):
			return false
		if z.don_sayac <= 0.0:
			z.don_sayac = _rng.randf_range(S.DONMA_SURE[0], S.DONMA_SURE[1])
		z.don_sayac -= dt
		if z.don_sayac <= 0.0:
			z.donuk = true
			z.coz = 0.0
			z.don_sayac = _rng.randf_range(S.COZULME_SURE[0], S.COZULME_SURE[1])
			_olay({"t": "buz_tuttu", "p": z.p})
		return z.donuk
	var hizi := 0.0
	if yanan_ates_yakin(z.p):
		hizi = 1.0 / S.COZ_ATES
	else:
		var o := _en_yakin_oyuncu(z.p)
		if o != null and o.p.distance_to(z.p) < S.NEFES_R:
			hizi = 1.0 / S.COZ_NEFES
	if hizi > 0.0:
		z.coz += hizi * dt
	elif tipi <= 0.0 and not z.heykel:
		z.don_sayac -= dt
		if z.don_sayac <= 0.0:
			z.coz = 1.0
	if z.coz >= 1.0:
		_coz_buz(z)
	return z.donuk

func _dondur(z: Zombi, sure: float) -> void:
	z.donuk = true
	z.coz = 0.0
	z.don_sayac = sure
	_olay({"t": "buz_tuttu", "p": z.p})

func _coz_buz(z: Zombi) -> void:
	z.donuk = false
	z.heykel = false
	z.coz = 0.0
	z.don_sayac = 0.0
	_olay({"t": "buz_cozuldu", "p": z.p})

func _silah_sec(o: Oyuncu, s: int) -> void:
	o.silah = s
	o.biten = 0
	o.doldurma = 0.0
	o.bekleme = maxf(o.bekleme, 0.25)
	_olay({"t": "silah", "o": o.no, "s": s, "p": o.p})

## Mermisi hiç kalmayan silahla ateşe basınca dolu olan bir başkasına, yoksa levyeye geçer.
func _mermi_bitti(o: Oyuncu) -> void:
	var eski := o.silah
	var yeni := 0
	for s: int in [3, 2, S.YAY, 1]:
		if o.silahlar[s] and o.sarjor[s] + o.yedek[S.SILAHLAR[s]["mermi"]] > 0:
			yeni = s
			break
	_silah_sec(o, yeni)
	o.biten = eski if yeni == 0 else 0
	_olay({"t": "mermi_bitti", "o": o.no, "s": yeni, "p": o.p})

func _doldur_basla(o: Oyuncu) -> void:
	if o.silah == 0:
		return
	var sil: Dictionary = S.SILAHLAR[o.silah]
	if o.sarjor[o.silah] >= sarjor_boy(o, o.silah) or o.yedek[sil["mermi"]] <= 0:
		return
	o.doldurma = sil["doldurma"] * (0.65 if o.gelis.has("doldurma") else 1.0)
	_olay({"t": "doldur", "o": o.no, "s": o.silah, "p": o.p})

func _doldurma_bitti(o: Oyuncu) -> void:
	var sil: Dictionary = S.SILAHLAR[o.silah]
	var m: String = sil["mermi"]
	var eksik: int = sarjor_boy(o, o.silah) - int(o.sarjor[o.silah])
	var al: int = mini(1 if S.TEK_TEK_DOLDUR[o.silah] else eksik, int(o.yedek[m]))
	o.sarjor[o.silah] += al
	o.yedek[m] -= al
	_olay({"t": "doldu", "o": o.no, "s": o.silah, "p": o.p})
	if S.TEK_TEK_DOLDUR[o.silah]:
		_doldur_basla(o)

func _ates(o: Oyuncu) -> void:
	var sil: Dictionary = S.SILAHLAR[o.silah]
	o.sarjor[o.silah] -= 1
	o.bekleme = sil["bekleme"]
	o.ates += 1
	var agiz := o.p + o.yon * 18.0
	var izler := []
	var vurdu := false
	for i in int(sil["sacma"]):
		var sap: float = (sil["dagilim"] + o.bloom) * _rng.randf_range(-1.0, 1.0)
		if sil["sacma"] > 1:
			sap = sil["dagilim"] * (float(i) / (sil["sacma"] - 1) * 2.0 - 1.0) + _rng.randf_range(-0.04, 0.04)
		if kartlar.has("keskin"):
			sap *= 0.5
		var y := o.yon.rotated(sap)
		var r := _isin(agiz, y, sil["menzil"])
		izler.append(r["son"])
		if int(r["varil"]) >= 0:
			_varil_patla(int(r["varil"]), o)
		elif r["z"] != null:
			vurdu = true
			var hasar: float = sil["hasar"] * (1.2 if kartlar.has("keskin") else 1.0)
			var ilk: Zombi = r["z"]
			if o.silah == S.YAY and _rng.randf() < S.OK_GERI:
				yerler.append({"p": ilk.p, "tur": "ok", "n": 1})
			_zombi_vur(ilk, hasar, y * sil["itme"], o)
			if kartlar.has("delici"):
				var r2 := _isin(r["son"], y, 260.0, ilk)
				if r2["z"] != null:
					_zombi_vur(r2["z"], hasar * 0.7, y * sil["itme"], o)
					izler[-1] = r2["son"]
		elif o.silah == S.YAY and _rng.randf() < S.OK_GERI:
			yerler.append({"p": (r["son"] as Vector2) - y * 14.0, "tur": "ok", "n": 1})
	if vurdu:
		o.isabet += 1
	o.bloom = minf(o.bloom + sil["tepme"], 0.22)
	_gurultu(o.p, sil["gurultu"])
	_olay({"t": "ates", "o": o.no, "s": o.silah, "p": agiz, "yon": o.yon, "izler": izler})
	if o.silah == S.YAY:
		_doldur_basla(o)

func _vur(o: Oyuncu) -> void:
	var sil: Dictionary = S.SILAHLAR[0]
	o.bekleme = sil["bekleme"]
	var vurdu := false
	var menzil: float = sil["menzil"] * (1.33 if guc("kanca") > 0 else 1.0)
	for z: Zombi in zombiler.duplicate():
		var d: Vector2 = z.p - o.p
		if d.length() > menzil + z.r:
			continue
		if absf(o.yon.angle_to(d)) > sil["aci"] * 0.5 and d.length() > z.r + S.OYUNCU_R:
			continue
		vurdu = true
		if z.donuk:                      # buz tutmuş zombi levyeyle tek vuruşta kırılır
			_olay({"t": "buz_kirildi", "p": z.p})
			if _rng.randf() < 0.25:
				yerler.append({"p": z.p, "tur": "parca", "n": 1})
			_zombi_vur(z, 999.0, d.normalized() * 40.0, o)
			continue
		_zombi_vur(z, sil["hasar"] * (1.6 if o.karakter == "marangoz" else 1.0), d.normalized() * sil["itme"], o)
		if kartlar.has("ayaz_levye") and z.tur < 2 and z.can > 0.0 and _rng.randf() < 0.45:
			_dondur(z, 5.0)
	_gurultu(o.p, sil["gurultu"])
	_olay({"t": "vur", "o": o.no, "p": o.p, "yon": o.yon, "isabet": vurdu})

## Işın: duvara ya da ilk zombiye kadar. Dönen {son: Vector2, z: Zombi|null, varil: yanan varil indisi ya da -1}
func _isin(a: Vector2, y: Vector2, menzil: float, haric: Zombi = null) -> Dictionary:
	var duvar := menzil
	var n := int(menzil / 8.0)
	for i in range(1, n + 1):
		var q := a + y * (i * 8.0)
		var c := hucre(q)
		var tt := harita.t(c.x, c.y)
		if tt == S.DUVAR or tt == S.AGAC or (tt == S.KAPI and barikatlar.has(c.y * S.W + c.x)):
			duvar = i * 8.0 - 4.0
			break
	var en: Zombi = null
	var en_t := duvar
	for z: Zombi in zombiler:
		if z == haric:
			continue
		var d: Vector2 = z.p - a
		var tt2 := d.dot(y)
		if tt2 < 0.0 or tt2 > en_t:
			continue
		var dik := absf(d.cross(y))
		if dik < z.r + 2.0:
			en = z
			en_t = tt2
	var varil := -1
	for ai in atesler.size():
		var at: Dictionary = atesler[ai]
		if at["tur"] != "varil" or float(at["kalan"]) <= 0.0:
			continue
		var dv: Vector2 = (at["p"] as Vector2) - a
		var tv := dv.dot(y)
		if tv > S.PATLAMA_GUVENLI and tv < en_t and absf(dv.cross(y)) < 11.0:
			varil = ai
			en_t = tv
			en = null
	return {"son": a + y * en_t, "z": en, "varil": varil}

func _zombi_vur(z: Zombi, hasar: float, itme: Vector2, o: Oyuncu) -> void:
	z.can -= hasar
	z.itme += itme * S.ZOMBILER[z.tur]["itme_dir"]
	z.parlama = 0.12
	if z.donuk and z.can > 0.0:
		_coz_buz(z)
	if z.durum != 2:
		z.durum = 2
	_olay({"t": "isabet", "p": z.p, "yon": itme.normalized(), "tur": z.tur})
	if z.can <= 0.0:
		zombiler.erase(z)
		if o != null:
			o.oldurme += 1
			if kartlar.has("sicak_kan"):
				o.isi = minf(S.ISI_MAX, o.isi + 5.0)
			if kartlar.has("av_soluk"):
				o.dayan = minf(dayan_max(o), o.dayan + 1.0)
		_olay({"t": "zombi_oldu", "p": z.p, "yon": itme.normalized(), "tur": z.tur})
		if z.tur == S.AYAZ:
			_olay({"t": "ayaz_patladi", "p": z.p})
			for b: Oyuncu in oyuncular:
				if b.ayakta() and b.p.distance_to(z.p) < S.AYAZ_R:
					b.isi = maxf(0.0, b.isi - S.AYAZ_ISI)
			for y: Zombi in zombiler:
				if y.tur < 2 and not y.donuk and y.p.distance_to(z.p) < S.AYAZ_R:
					_dondur(y, 6.0)
		if z.tur == S.YAGMACI:
			yerler.append({"p": z.p, "tur": "pil", "n": 1})
			yerler.append({"p": z.p + Vector2(16, 8), "tur": "tahta", "n": 2})
			yerler.append({"p": z.p + Vector2(-14, 10), "tur": "sargi", "n": 1})
			_olay({"t": "yagmaci_oldu", "p": z.p})

func _gurultu(p: Vector2, r: float) -> void:
	if r <= 0.0:
		return
	_olay({"t": "gurultu", "p": p, "r": r})
	for z: Zombi in zombiler:
		if z.durum != 2 and not z.donuk and z.p.distance_to(p) < r:
			z.durum = 1
			z.hedef = p + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-40, 40))

func hasar_al(o: Oyuncu, h: float, kaynak: Vector2) -> void:
	if not o.ayakta():
		return
	o.can -= h
	o.hasar_yedi += h
	o.son_hasar = 0.0
	o.etk_sure = 0.0
	o.sargi_sure = 0.0 if o.sargi_sure > 0.0 else o.sargi_sure
	o.v += (o.p - kaynak).normalized() * 120.0
	_olay({"t": "hasar", "o": o.no, "p": o.p, "h": h, "k": kaynak})
	if o.can <= 0.0 and kartlar.has("son_nefes") and not son_nefes_bitti:
		son_nefes_bitti = true
		o.can = S.SON_NEFES_CAN
		for z: Zombi in zombiler:
			if z.p.distance_to(o.p) < 170.0:
				z.itme += (z.p - o.p).normalized() * 520.0
				z.bekleme = maxf(z.bekleme, 1.2)
		_olay({"t": "son_nefes", "o": o.no, "p": o.p})
		return
	if o.can <= 0.0:
		o.can = 0.0
		var baska := false
		for b: Oyuncu in oyuncular:
			if b != o and b.ayakta():
				baska = true
		if baska:
			o.dustu = true
			o.kanama = S.DUSME_SURE
			_olay({"t": "dustu", "o": o.no, "p": o.p})
		else:
			o.olu = true
			_olay({"t": "olu", "o": o.no, "p": o.p})

# ------------------------------------------------------------------ etkileşim

## Oyuncunun yakınındaki etkileşim hedefi: {tur, ad, sure, ...} ya da boş sözlük.
func etkilesim_hedefi(o: Oyuncu) -> Dictionary:
	var h := _hedef_bul(o)
	if not h.is_empty() and ((h["tur"] in ["ara", "barikat", "yak"] and kartlar.has("eli_cabuk")) or (h["tur"] == "kaldir" and o.karakter == "hemsire")):
		h["sure"] = float(h["sure"]) * 0.5
	return h

func _hedef_bul(o: Oyuncu) -> Dictionary:
	for b: Oyuncu in oyuncular:
		if b != o and b.dustu and b.p.distance_to(o.p) < S.ETKILESIM_MESAFE:
			return {"tur": "kaldir", "anahtar": "k%d" % b.no, "sure": S.KALDIRMA_SURE, "hedef": b, "p": b.p}
	if faz == "yol" and o.p.distance_to(harita.telsiz) < 56.0:
		if pil < S.PIL_GEREK:
			return {"tur": "telsiz_eksik", "anahtar": "telsiz", "sure": 1e9, "p": harita.telsiz}
		return {"tur": "telsiz", "anahtar": "telsiz", "sure": 1.0, "p": harita.telsiz}
	for bi in harita.binalar.size():
		var b: Dictionary = harita.binalar[bi]
		if b["guvenli"] and b["tezgah"] != Vector2i(-1, -1):
			var tp := harita.merkez(b["tezgah"])
			if tp.distance_to(o.p) < S.ETKILESIM_MESAFE:
				return {"tur": "tezgah", "anahtar": "tz%d" % bi, "sure": 0.0, "p": tp}
	var en := {}
	var en_d := S.ETKILESIM_MESAFE
	for i in kaplar.size():
		var k: Dictionary = kaplar[i]
		if k["acik"]:
			continue
		var kp := harita.merkez(k["p"])
		var d := kp.distance_to(o.p)
		if d < en_d:
			en_d = d
			en = {"tur": "ara", "anahtar": "a%d" % i, "sure": S.ARAMA_SURE, "i": i, "p": kp}
	if not en.is_empty():
		return en
	if o.tahta > 0:
		for ai in atesler.size():
			var a: Dictionary = atesler[ai]
			if not a.has("patladi") and float(a["kalan"]) < 25.0 and (a["p"] as Vector2).distance_to(o.p) < S.ETKILESIM_MESAFE + 10.0:
				return {"tur": "yak", "anahtar": "y%d" % ai, "sure": S.YAKMA_SURE, "i": ai, "p": a["p"]}
	if o.tahta > 0:
		var c := hucre(o.p)
		for yy in range(c.y - 2, c.y + 3):
			for xx in range(c.x - 2, c.x + 3):
				if harita.t(xx, yy) != S.KAPI or barikatlar.has(yy * S.W + xx):
					continue
				var kp2 := harita.merkez(Vector2i(xx, yy))
				var d2 := kp2.distance_to(o.p)
				if d2 < en_d and d2 > S.T * 0.5 + S.OYUNCU_R - 4.0:
					en_d = d2
					en = {"tur": "barikat", "anahtar": "b%d" % (yy * S.W + xx), "sure": S.BARIKAT_SURE, "c": Vector2i(xx, yy), "p": kp2}
	return en

func _etkilesim(o: Oyuncu, k: Komut, dt: float) -> void:
	if not k.etkilesim:
		o.etk_sure = 0.0
		o.etk_hedef = ""
		return
	var h := etkilesim_hedefi(o)
	if h.is_empty():
		o.etk_sure = 0.0
		o.etk_hedef = ""
		return
	if h["anahtar"] != o.etk_hedef:
		o.etk_hedef = h["anahtar"]
		o.etk_sure = 0.0
	if h["tur"] == "tezgah":
		if k.etkilesim_bas:
			tezgah_acik = o.no
			_olay({"t": "tezgah", "o": o.no})
		return
	o.etk_sure += dt
	if o.etk_sure < h["sure"]:
		return
	o.etk_sure = 0.0
	o.etk_hedef = ""
	match h["tur"]:
		"kaldir":
			var b: Oyuncu = h["hedef"]
			b.dustu = false
			b.can = S.KALDIRMA_CAN
			_olay({"t": "kalkti", "o": b.no, "p": b.p})
		"telsiz":
			faz = "final"
			final_sure = final_tahmini()
			final_toplam = final_sure
			_final_dalga = 3.0
			_gurultu(harita.telsiz, 1400.0)
			_olay({"t": "final", "p": harita.telsiz})
		"ara":
			var kap: Dictionary = kaplar[h["i"]]
			kap["acik"] = true
			var kp: Vector2 = h["p"]
			var es: Array = kap["esya"]
			for j in es.size():
				var y := kp + (o.p - kp).normalized() * 18.0 + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-10, 10))
				yerler.append({"p": y, "tur": es[j]["tur"], "n": es[j]["n"]})
			if kartlar.has("derin_cep"):
				yerler.append({"p": kp + (o.p - kp).normalized() * 20.0, "tur": "tabanca", "n": 5})
			_olay({"t": "arandi", "p": kp, "bos": es.is_empty()})
			if h["i"] == harita.yagma_kap:
				yagma_acildi = true
				_olay({"t": "yagma_bos", "p": kp})
		"yak":
			var a: Dictionary = atesler[h["i"]]
			o.tahta -= 1
			a["kalan"] = S.SOBA_SURE if a["tur"] == "soba" else S.VARIL_SURE
			_olay({"t": "yakti", "o": o.no, "p": a["p"]})
		"barikat":
			var c: Vector2i = h["c"]
			o.tahta -= 1
			barikatlar[c.y * S.W + c.x] = S.BARIKAT_CAN * (2.0 if o.karakter == "marangoz" else 1.0)
			_akis_hesapla()
			_olay({"t": "barikat", "p": h["p"]})

func gelistir(no: int, id: String) -> bool:
	var o: Oyuncu = oyuncular[no - 1]
	if o.gelis.has(id) or o.parca < S.GELISTIRME_FIYAT:
		return false
	o.parca -= S.GELISTIRME_FIYAT
	o.gelis[id] = true
	if id == "can":
		o.can_max += 25.0
		o.can = o.can_max
	_olay({"t": "gelisti", "o": no, "id": id})
	return true

# ------------------------------------------------------------------ eşya

const SINIR := {"tabanca": 72, "fisek": 36, "tufek": 120, "ok": 20}

func _esya_topla() -> void:
	var i := 0
	while i < yerler.size():
		var y: Dictionary = yerler[i]
		var alan: Oyuncu = null
		for o: Oyuncu in oyuncular:
			if o.ayakta() and o.p.distance_to(y["p"]) < 24.0 and _alabilir(o, y):
				alan = o
				break
		if alan == null:
			i += 1
			continue
		_al(alan, y)
		yerler.remove_at(i)

func _alabilir(o: Oyuncu, y: Dictionary) -> bool:
	match y["tur"]:
		"tabanca", "fisek", "tufek", "ok":
			return o.yedek[y["tur"]] < SINIR[y["tur"]]
		"sargi":
			return o.sargi_n < 5
		"tahta":
			return o.tahta < 6
		"saat":
			return o.saat_n < S.SAAT_EN_COK
		"silah":
			return not o.silahlar[y["n"]] or o.yedek[S.SILAHLAR[y["n"]]["mermi"]] < SINIR[S.SILAHLAR[y["n"]]["mermi"]]
	return true

func _al(o: Oyuncu, y: Dictionary) -> void:
	var n: int = y["n"]
	match y["tur"]:
		"tabanca", "fisek", "tufek", "ok":
			o.yedek[y["tur"]] = mini(o.yedek[y["tur"]] + n, SINIR[y["tur"]])
			if o.silah == 0 and o.biten > 0 and S.SILAHLAR[o.biten]["mermi"] == y["tur"]:
				_silah_sec(o, o.biten)
				_doldur_basla(o)
		"sargi":
			o.sargi_n += n
		"parca":
			o.parca += n
		"saat":
			o.saat_n = mini(o.saat_n + n, S.SAAT_EN_COK)
		"pil":
			pil += n
			kart_hak += n
			if kart_secenek.is_empty():
				_kart_hazirla()
		"tahta":
			o.tahta = mini(o.tahta + n, 6)
		"silah":
			if o.silahlar[n]:
				var m: String = S.SILAHLAR[n]["mermi"]
				o.yedek[m] = mini(o.yedek[m] + S.SILAHLAR[n]["sarjor"], SINIR[m])
			else:
				o.silahlar[n] = true
				o.sarjor[n] = sarjor_boy(o, n)
				_silah_sec(o, n)
	_olay({"t": "aldi", "o": o.no, "tur": y["tur"], "n": n, "p": y["p"]})

# ------------------------------------------------------------------ zombiler

func _izgara_kur() -> void:
	_izgara.clear()
	for z: Zombi in zombiler:
		var k := int(z.p.y / 48.0) * 4096 + int(z.p.x / 48.0)
		if _izgara.has(k):
			_izgara[k].append(z)
		else:
			_izgara[k] = [z]

func _akis_hesapla() -> void:
	akis.fill(-1)
	var kuyruk := PackedInt32Array()
	for o: Oyuncu in oyuncular:
		if o.olu or o.bindi:
			continue
		var c := hucre(o.p)
		if c.x < 0 or c.y < 0 or c.x >= S.W or c.y >= S.H:
			continue
		var i := c.y * S.W + c.x
		if akis[i] != 0:
			akis[i] = 0
			kuyruk.append(i)
	var bas := 0
	while bas < kuyruk.size():
		var i := kuyruk[bas]
		bas += 1
		var d := akis[i]
		if d >= 46:
			continue
		var x := i % S.W
		var y := i / S.W
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + n.x
			var ny: int = y + n.y
			if nx < 0 or ny < 0 or nx >= S.W or ny >= S.H:
				continue
			var j := ny * S.W + nx
			if akis[j] != -1 or S.kati(harita.tiles[j]):
				continue
			akis[j] = d + 1
			kuyruk.append(j)

func _akis_yon(z: Zombi) -> Vector2:
	var c := hucre(z.p)
	if c.x < 0 or c.y < 0 or c.x >= S.W or c.y >= S.H:
		return Vector2.ZERO
	var d0 := akis[c.y * S.W + c.x]
	if d0 <= 0:
		return Vector2.ZERO
	var en := d0
	var hedef := Vector2i(-1, -1)
	for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var nx: int = c.x + n.x
		var ny: int = c.y + n.y
		if nx < 0 or ny < 0 or nx >= S.W or ny >= S.H:
			continue
		var dn := akis[ny * S.W + nx]
		if dn < 0 or dn >= en:
			continue
		if n.x != 0 and n.y != 0 and (S.kati(harita.t(c.x + n.x, c.y)) or S.kati(harita.t(c.x, c.y + n.y))):
			continue
		en = dn
		hedef = Vector2i(nx, ny)
	if hedef.x < 0:
		return Vector2.ZERO
	return (harita.merkez(hedef) - z.p).normalized()

func _en_yakin_oyuncu(p: Vector2) -> Oyuncu:
	var en: Oyuncu = null
	var ed := INF
	for o: Oyuncu in oyuncular:
		if not o.ayakta():
			continue
		var d := o.p.distance_squared_to(p)
		if d < ed:
			ed = d
			en = o
	return en

func _zombi_adim(z: Zombi, dt: float) -> void:
	var bil: Dictionary = S.ZOMBILER[z.tur]
	z.bekleme = maxf(z.bekleme - dt, 0.0)
	z.parlama = maxf(z.parlama - dt, 0.0)
	z.oyalama = maxf(z.oyalama - dt, 0.0)
	z.ofke = maxf(z.ofke - dt, 0.0)
	z.ciglik_bekle = maxf(z.ciglik_bekle - dt, 0.0)
	if _buz_adim(z, dt):
		return
	var o := _en_yakin_oyuncu(z.p)
	z.uzak = o != null and o.p.distance_squared_to(z.p) > S.UZAK * S.UZAK
	# algı (seyrek)
	z.algi -= dt
	if z.algi <= 0.0:
		z.algi = 0.25
		if o != null:
			var d := o.p.distance_to(z.p)
			if z.oyalama > 0.0 and d > S.SAAT_YAKIN:
				pass                     # çalar saate gidiyor
			elif d < S.KOKU or (d < (S.TIPI_GORUS if tipi > 0.0 else S.GORUS) and gorus(z.p, o.p)):
				if z.durum != 2:
					_olay({"t": "fark", "p": z.p, "tur": z.tur})
				z.durum = 2
				z.kayip = 0.0
			elif z.durum == 2:
				z.kayip += 0.25
				if z.kayip > 6.0 or d > 1100.0:
					z.durum = 1
					z.hedef = o.p
		elif z.durum == 2:
			z.durum = 0
	var yon := Vector2.ZERO
	var hiz: float = bil["hiz"] * z.hiz_carpan * (S.TIPI_ZOMBI_HIZ if tipi > 0.0 else 1.0) * (S.OFKE_HIZ if z.ofke > 0.0 else 1.0)
	if z.ciglik > 0.0:
		z.ciglik -= dt
		hiz = 0.0
		if z.ciglik <= 0.0:
			_ciglik_at(z, o)
	elif z.tur == S.CIGIRTKAN and z.durum == 2 and o != null and (o.p - z.p).length() < S.CIGLIK_MESAFE and (z.ciglik_bekle > 0.0 or gorus(z.p, o.p)):
		if z.ciglik_bekle <= 0.0:
			z.ciglik = S.CIGLIK_HAZIR
			_olay({"t": "ciglik_hazir", "p": z.p})
		elif (o.p - z.p).length() < 200.0:
			yon = (z.p - o.p).normalized()     # bağırdıktan sonra uzak durur
	elif z.durum == 2 and o != null and z.tur == S.YAGMACI and (o.p - z.p).length() > 130.0:
		# yağmacı ganimetini bırakmaz: uzaktan görünce kaçar, köşeye sıkışınca döğüşür
		yon = (z.p - o.p).normalized()
		hiz *= 1.0 if z.can > 7.0 else 1.25
	elif z.durum == 2 and o != null:
		var d := o.p - z.p
		if d.length() < S.T * 3.0 and gorus(z.p, o.p):
			yon = d.normalized()
		else:
			yon = _akis_yon(z)
			if yon == Vector2.ZERO:
				yon = d.normalized()
		# saldırı
		var menzil: float = z.r + S.OYUNCU_R + S.VURUS_MENZIL
		if d.length() < menzil and z.bekleme <= 0.0:
			z.bekleme = bil["bekleme"]
			hasar_al(o, bil["hasar"], z.p)
	elif z.durum == 1:
		var d2 := z.hedef - z.p
		if d2.length() < 24.0:
			z.durum = 0
		else:
			yon = d2.normalized()
		hiz *= 0.9 if z.tur != 1 else 0.6
	else:
		z.gez_sure -= dt
		if z.gez_sure <= 0.0:
			z.gez_sure = _rng.randf_range(1.5, 4.0)
			z.gez = Vector2.from_angle(_rng.randf() * TAU) if _rng.randf() < 0.7 else Vector2.ZERO
		yon = z.gez
		hiz *= 0.3
	# barikat önünde: kır
	if yon != Vector2.ZERO:
		var on := z.p + yon * (z.r + 10.0)
		var c := hucre(on)
		var bi := c.y * S.W + c.x
		if barikatlar.has(bi):
			if z.bekleme <= 0.0:
				z.bekleme = bil["bekleme"]
				barikatlar[bi] -= bil["barikat"]
				_olay({"t": "barikat_vur", "p": harita.merkez(c)})
				if barikatlar[bi] <= 0.0:
					barikatlar.erase(bi)
					_olay({"t": "barikat_kirildi", "p": harita.merkez(c)})
	# ayrışma
	var ayr := Vector2.ZERO
	var k := int(z.p.y / 48.0) * 4096 + int(z.p.x / 48.0)
	for yy in 3:
		var sira := k + (yy - 1) * 4096
		for xx in 3:
			var anahtar := sira + xx - 1
			if not _izgara.has(anahtar):
				continue
			for b: Zombi in _izgara[anahtar]:
				if b == z:
					continue
				var dd: Vector2 = z.p - b.p
				var l := dd.length()
				var en: float = z.r + b.r
				if l < en and l > 0.01:
					ayr += dd / l * (en - l)
	z.itme = z.itme.lerp(Vector2.ZERO, minf(dt * 7.0, 1.0))
	var adim_v := yon * hiz + z.itme + ayr * 6.0
	z.p = _coz(z.p + adim_v * dt, z.r)
	# oyuncunun altına girip görünmez olmasın
	for q: Oyuncu in oyuncular:
		var ara: Vector2 = z.p - q.p
		var en_az: float = (z.r + S.OYUNCU_R) * 0.9
		if not q.olu and not q.bindi and ara.length_squared() < en_az * en_az:
			z.p = _coz(q.p + (ara.normalized() if ara.length_squared() > 0.01 else Vector2.RIGHT.rotated(z.p.x)) * en_az, z.r)
	z.adim += adim_v.length() * dt
	if z.p.x < 0 or z.p.y < 0 or z.p.x > S.W * S.T or z.p.y > S.H * S.T:
		if z.tur == S.YAGMACI:
			z.p = z.p.clamp(Vector2(S.T * 1.5, S.T * 1.5), Vector2((S.W - 1.5) * S.T, (S.H - 1.5) * S.T))
		else:
			zombiler.erase(z)

func _ciglik_at(z: Zombi, o: Oyuncu) -> void:
	z.ciglik = 0.0
	z.ciglik_bekle = S.CIGLIK_ARALIK
	_olay({"t": "ciglik", "p": z.p})
	for b: Zombi in zombiler:
		if b == z or b.donuk or b.tur == S.YAGMACI or b.p.distance_to(z.p) > S.CIGLIK_R:
			continue
		b.ofke = S.OFKE_SURE
		if b.durum != 2:
			b.durum = 1
			b.hedef = o.p if o != null else z.p

# ------------------------------------------------------------------ sürü, nüfus, fazlar

func _bos_nokta(etraf: Vector2, yon: Vector2, uzak: float) -> Vector2:
	for deneme in 30:
		var a := yon.angle() + _rng.randf_range(-0.6, 0.6)
		var p := etraf + Vector2.from_angle(a) * (uzak + _rng.randf_range(-3, 3) * S.T)
		var c := hucre(p)
		if c.x < 1 or c.y < 1 or c.x >= S.W - 1 or c.y >= S.H - 1:
			continue
		if kati_hucre(c.x, c.y) or akis[c.y * S.W + c.x] < 0:
			continue
		return harita.merkez(c)
	return Vector2(-1, -1)

func _suru(dt: float) -> void:
	if faz != "yol":
		return
	suru_sayac -= dt
	if not suru_uyari_verildi and suru_sayac <= S.SURU_UYARI:
		suru_uyari_verildi = true
		# merkezden haritanın açık tarafına doğru bir yön
		var m := merkez()
		var hedef := Vector2(S.W * S.T * 0.5, S.H * S.T * 0.5)
		suru_yon = (hedef - m).normalized().rotated(_rng.randf_range(-1.2, 1.2))
		if suru_yon == Vector2.ZERO:
			suru_yon = Vector2.RIGHT
		_olay({"t": "suru_uyari", "yon": suru_yon})
	if suru_sayac <= 0.0:
		suru_sayisi += 1
		var z := harita.bolge(merkez())
		var adet := 6 + int(z * 7.0) + suru_sayisi
		_suru_dogur(merkez(), suru_yon, adet, 0.15 + z * 0.25)
		suru_sayac = _rng.randf_range(S.SURU_ARALIK[0], S.SURU_ARALIK[1])
		suru_uyari_verildi = false

func _suru_dogur(etraf: Vector2, yon: Vector2, adet: int, kosucu: float) -> void:
	var n := 0
	for i in adet:
		if zombiler.size() >= 110:
			break
		var p := _bos_nokta(etraf, yon, 22.0 * S.T)
		if p.x < 0:
			continue
		var tur := 1 if _rng.randf() < kosucu else 0
		if i == 0 and harita.bolge(etraf) > 0.45:
			tur = 2
		elif i == 1 and faz == "yol" and suru_sayisi > 1 and harita.bolge(etraf) > 0.45:
			tur = S.CIGIRTKAN
		elif i == 2 and faz == "yol" and suru_sayisi > 2 and harita.bolge(etraf) > 0.55:
			tur = S.AYAZ
		var zz := _zombi_ekle(p, tur, 1)
		zz.hedef = etraf
		n += 1
	_olay({"t": "suru", "yon": yon, "adet": n})

func _nufus(dt: float) -> void:
	_nufus_sayac -= dt
	if _nufus_sayac > 0.0:
		return
	_nufus_sayac = 20.0
	var hedef := 40 + int(harita.bolge(merkez()) * 28.0)
	if zombiler.size() >= hedef:
		return
	for i in 2:
		var p := _bos_nokta(merkez(), Vector2.from_angle(_rng.randf() * TAU), 20.0 * S.T)
		if p.x >= 0:
			_zombi_ekle(p, 1 if _rng.randf() < 0.2 else 0, 0)

func _faz_adim(dt: float) -> void:
	var ayakta := ayakta_oyuncular()
	if ayakta.is_empty():
		var binen := false
		for o: Oyuncu in oyuncular:
			if o.bindi:
				binen = true
		if binen:
			faz = "bitti"
			sonuc = "kurtuldu"
		else:
			var dusen := false
			for o: Oyuncu in oyuncular:
				if o.dustu:
					dusen = true
			if not dusen or true:
				faz = "bitti"
				sonuc = "oldu"
		_olay({"t": "bitti", "sonuc": sonuc})
		return
	if faz == "final":
		final_sure -= dt
		_final_dalga -= dt
		if _final_dalga <= 0.0:
			_final_dalga = S.FINAL_SURU_ARALIK
			var yon := Vector2.from_angle(_rng.randf() * TAU)
			_suru_dogur(harita.tahliye, yon, 7 + int(minf(final_toplam - final_sure, 75.0) / 12.0), 0.35)
		if final_sure <= 0.0:
			faz = "inis"
			_olay({"t": "inis", "p": harita.tahliye})
	elif faz == "inis":
		var hepsi := true
		for o: Oyuncu in ayakta:
			if o.p.distance_to(harita.tahliye) > S.PIST_R:
				hepsi = false
		if hepsi:
			binis += dt
			if binis >= S.BINIS_SURE:
				for o: Oyuncu in ayakta:
					o.bindi = true
				faz = "bitti"
				sonuc = "kurtuldu"
				_olay({"t": "bitti", "sonuc": sonuc})
		else:
			binis = 0.0
