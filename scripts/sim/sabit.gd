extends RefCounted
## Oyun kuralları ve denge sabitleri (tek yer). Simülasyon görüntüden bağımsızdır.

const T := 32                    # karo boyu (piksel)
const W := 124                   # harita genişliği (karo)
const H := 80

# karo türleri
const ASFALT := 0
const KALDIRIM := 1
const IC := 2
const DUVAR := 3
const KAPI := 4
const ARABA := 5
const CIM := 6
const AGAC := 7
const PIST := 8                  # tahliye pisti

const OYUNCU_R := 11.0
const OYUNCU_HIZ := 150.0
const KOSU_HIZ := 235.0
const DAYANIKLILIK := 3.0        # koşu süresi (sn)
const CAN := 100.0
const SARGI_CAN := 35.0
const SARGI_SURE := 1.4
const DUSME_SURE := 25.0         # iki kişide yerde kanama süresi
const KALDIRMA_SURE := 2.4
const KALDIRMA_CAN := 35.0
const ARAMA_SURE := 0.75
const BARIKAT_SURE := 1.2
const BARIKAT_CAN := 30.0
const ETKILESIM_MESAFE := 46.0

# silahlar: 0 levye, 1 tabanca, 2 pompalı, 3 tüfek
const SILAHLAR := [
	{"ad": "Levye", "hasar": 2.6, "menzil": 48.0, "aci": 1.7, "bekleme": 0.42, "itme": 230.0, "gurultu": 70.0,
		"sarjor": 0, "doldurma": 0.0, "dagilim": 0.0, "sacma": 1, "otomatik": false, "tepme": 0.0, "mermi": ""},
	{"ad": "Tabanca", "hasar": 2.6, "menzil": 760.0, "aci": 0.0, "bekleme": 0.2, "itme": 70.0, "gurultu": 640.0,
		"sarjor": 12, "doldurma": 1.1, "dagilim": 0.035, "sacma": 1, "otomatik": false, "tepme": 0.05, "mermi": "tabanca"},
	{"ad": "Pompalı", "hasar": 1.35, "menzil": 430.0, "aci": 0.0, "bekleme": 0.78, "itme": 260.0, "gurultu": 900.0,
		"sarjor": 6, "doldurma": 0.45, "dagilim": 0.2, "sacma": 7, "otomatik": false, "tepme": 0.16, "mermi": "fisek"},
	{"ad": "Tüfek", "hasar": 2.6, "menzil": 920.0, "aci": 0.0, "bekleme": 0.1, "itme": 90.0, "gurultu": 760.0,
		"sarjor": 30, "doldurma": 1.8, "dagilim": 0.05, "sacma": 1, "otomatik": true, "tepme": 0.035, "mermi": "tufek"},
	{"ad": "Yay", "hasar": 6.5, "menzil": 640.0, "aci": 0.0, "bekleme": 0.3, "itme": 60.0, "gurultu": 45.0,
		"sarjor": 1, "doldurma": 0.85, "dagilim": 0.012, "sacma": 1, "otomatik": false, "tepme": 0.0, "mermi": "ok"},
]
const YAY := 4                   # sessiz; saplanan okların çoğu yerden geri alınır
const OK_GERI := 0.65
const TEK_TEK_DOLDUR := [false, false, true, false, false]   # pompalı fişek fişek dolar

# zombiler: 0 yürüyen, 1 koşucu, 2 iri
const ZOMBILER := [
	{"ad": "Yürüyen", "can": 5.0, "hiz": 62.0, "r": 12.0, "hasar": 6.0, "bekleme": 0.9, "itme_dir": 1.0, "barikat": 1.0},
	{"ad": "Koşucu", "can": 2.5, "hiz": 168.0, "r": 11.0, "hasar": 5.0, "bekleme": 0.7, "itme_dir": 1.2, "barikat": 0.6},
	{"ad": "İri", "can": 24.0, "hiz": 50.0, "r": 17.0, "hasar": 16.0, "bekleme": 1.2, "itme_dir": 0.25, "barikat": 4.0},
	{"ad": "Yağmacı", "can": 14.0, "hiz": 92.0, "r": 13.0, "hasar": 9.0, "bekleme": 0.8, "itme_dir": 0.6, "barikat": 1.5},
	{"ad": "Çığırtkan", "can": 4.0, "hiz": 78.0, "r": 11.0, "hasar": 4.0, "bekleme": 0.9, "itme_dir": 1.1, "barikat": 0.6},
	{"ad": "Ayaz", "can": 10.0, "hiz": 56.0, "r": 15.0, "hasar": 8.0, "bekleme": 1.0, "itme_dir": 0.5, "barikat": 1.5},
]
const KART_CAN := 25.0           # kart seçince toparlanma
const KART_ISI := 25.0
const KART_MERMI := 8
const CIGIRTKAN := 4             # seni görünce durup bağırır: çevredeki zombiler koşarak gelir. Bağırmadan indir.
const CIGLIK_HAZIR := 1.3
const CIGLIK_MESAFE := 340.0
const CIGLIK_R := 480.0
const CIGLIK_ARALIK := 10.0
const OFKE_SURE := 3.5           # çığlığı duyan zombinin hızlı kaldığı süre
const OFKE_HIZ := 1.25
const AYAZ := 5                  # ölünce soğuk patlar: yakındaki oyuncu üşür, zombiler donar
const AYAZ_R := 105.0
const AYAZ_ISI := 28.0
const YAGMACI := 3               # pili senden önce bulmuş, sırtında taşıyan zombi
const UZAK := 1000.0             # bundan uzaktaki zombi ekranda değildir: dört adımda bir hesaplanır
const KOKU := 150.0              # bu yakınlıkta zombi oyuncuyu görmeden fark eder
const GORUS := 430.0             # görüş hattı varsa fark etme mesafesi
const VURUS_MENZIL := 10.0       # zombi yarıçapı + oyuncu yarıçapı + bu

# sürü ve final
const SURU_ARALIK := [105.0, 140.0]
const SURU_UYARI := 6.0
const FINAL_SURE := 75.0         # şafakta çağrılırsa dayanma süresi
const SAFAK := 420.0             # pilot şafakta (koşunun 7. dakikası, oyun saati 05:00) hazır
const FINAL_EK := 0.5            # şafaktan önce çağırınca her erken saniye için ek dayanma
const FINAL_MAX := 240.0
const FINAL_SURU_ARALIK := 11.0
const BINIS_SURE := 2.5
const PIST_R := 70.0
const PIL_GEREK := 4            # telsiz için pil: üç işaretli dolap + yağmacının sırtındaki

# kış: vücut ısısı ve ateşler
const ISI_MAX := 100.0
const ISI_DIS := 0.85            # dışarıda saniyede kayıp
const ISI_IC := 0.22             # bina içinde
const ISI_ATES := 9.0            # yanan ateşin yanında kazanç
const ATES_R := 115.0
const ISI_SOGUK := 30.0          # altında yavaşlar, koşamaz
const DONMA_HASAR := 1.6         # ısı 0 iken saniyede can kaybı
const VARIL_SURE := 100.0
const SOBA_SURE := 170.0
const YAKMA_SURE := 1.0
const ATES_GURULTU := 220.0      # yanan ateş çevresine ses yayar (4 sn'de bir)
# tipi: dönemsel kar fırtınası; dışarısı çok soğur, zombiler yavaşlar ve az görür
const TIPI_ILK := 150.0
const TIPI_ARALIK := [170.0, 220.0]
const TIPI_UYARI := 12.0
const TIPI_SURE := 40.0
const ISI_TIPI_DIS := 3.2
const ISI_TIPI_IC := 0.55
const TIPI_ZOMBI_HIZ := 0.75
const TIPI_GORUS := 230.0

# donmuş zombiler: tipide dışarıda kalan yürüyen ve koşucular buz tutar; levye tek vuruşta kırar
const DONMA_SURE := [7.0, 18.0]  # tipi başladıktan sonra donma anı
const COZULME_SURE := [6.0, 16.0] # tipi bitince çözülme anı
const COZ_ATES := 3.0            # ateş yanında çözülme süresi
const COZ_NEFES := 3.5           # oyuncu bu kadar yanında durursa çözülür
const NEFES_R := 85.0
const HEYKEL_ORAN := 0.22        # başlangıçta sokakta donmuş zombi payı
# çalar saat: atılınca çalar, zombiler oyuncuyu bırakıp ona gider
const SAAT_MENZIL := 300.0
const SAAT_SURE := 7.0
const SAAT_R := 460.0
const SAAT_YAKIN := 75.0         # bu kadar yakındaki zombi saate kanmaz
const SAAT_EN_COK := 3
# yanan varile ateş edilince patlar
const PATLAMA_R := 135.0
const PATLAMA_HASAR := 16.0
const PATLAMA_OYUNCU := 34.0
const PATLAMA_GUVENLI := 60.0    # varilin dibinden atılan mermi üstünden geçer

# geliştirmeler (güvenli evdeki tezgâh)
const GELISTIRME_FIYAT := 3
const GELISTIRMELER := [
	{"id": "sarjor", "ad": "Geniş şarjör", "acik": "Şarjörler %50 büyür"},
	{"id": "doldurma", "ad": "Hızlı doldurma", "acik": "Doldurma %35 kısalır"},
	{"id": "can", "ad": "Kalın mont", "acik": "+25 en çok can, canı doldurur"},
	{"id": "sessiz", "ad": "Yumuşak taban", "acik": "Koşarken ses çıkmaz, dayanıklılık +%50"},
]

# karakterler: hepsi baştan açık, oynayışı değiştirir
const KARAKTERLER := [
	{"id": "bekci", "ad": "Bekçi", "acik": "Dengeli: tabanca, 18 mermi, 1 sargı"},
	{"id": "hemsire", "ad": "Hemşire", "acik": "3 sargı, sargısı +55 can, arkadaşını iki kat hızlı kaldırır; mermisi az"},
	{"id": "marangoz", "ad": "Marangoz", "acik": "3 tahta, iki kat sağlam barikat, güçlü levye; mermisi çok az"},
	{"id": "kurye", "ad": "Kurye", "acik": "Daha hızlı ve uzun koşar; en çok 80 can"},
]
# kartlar: ekip her telsiz pilinde üç karttan birini seçer, etkisi koşu boyunca sürer
const KARTLAR := [
	{"id": "delici", "ad": "Delici mermi", "acik": "Mermi ve ok ilk zombiyi delip arkadakine de girer"},
	{"id": "sicak_kan", "ad": "Sıcak kan", "acik": "İndirdiğin her zombi seni biraz ısıtır"},
	{"id": "ayaz_levye", "ad": "Ayaz levye", "acik": "Levye vuruşu zombiyi dondurabilir; ikinci vuruş kırar"},
	{"id": "saatli_bomba", "ad": "Saatli bomba", "acik": "Çalar saatler susarken patlar; bir saat hemen verilir"},
	{"id": "derin_cep", "ad": "Derin cep", "acik": "Aradığın her dolaptan fazladan 5 tabanca mermisi çıkar"},
	{"id": "son_nefes", "ad": "Son nefes", "acik": "Bir kez, ölecekken 35 canla ayakta kalır ve çevreni itersin"},
	{"id": "eli_cabuk", "ad": "Eli çabuk", "acik": "Arama, barikat ve ateş yakma iki kat hızlı"},
	{"id": "kar_derisi", "ad": "Kar derisi", "acik": "Vücut ısın yarı hızda düşer"},
	{"id": "keskin", "ad": "Keskin göz", "acik": "Mermiler iki kat az dağılır, %20 fazla vurur"},
	{"id": "av_soluk", "ad": "Av soluğu", "acik": "Zombi indirince koşu gücün dolar"},
]
# market: koşuda toplanan parçayla alınır. "tek" olanlar bir sonraki koşuda harcanır, ötekiler kalıcıdır.
const MARKET := [
	{"id": "sargi", "ad": "Yedek sargı", "acik": "Koşuya bir sargı fazla ile başlarsın.", "fiyat": 2, "sev": 1, "sinir": 2, "tek": true},
	{"id": "mermi", "ad": "Mermi kutusu", "acik": "Koşuya 12 tabanca mermisi fazla ile başlarsın.", "fiyat": 2, "sev": 1, "sinir": 2, "tek": true},
	{"id": "tahta", "ad": "Tahta destesi", "acik": "İki tahta: bir kapıyı kapat ya da ateş yak.", "fiyat": 2, "sev": 1, "sinir": 2, "tek": true},
	{"id": "saat", "ad": "Kurulu saat", "acik": "Koşuya bir çalar saat fazla ile başlarsın.", "fiyat": 3, "sev": 2, "sinir": 2, "tek": true},
	{"id": "pompali", "ad": "Emanet pompalı", "acik": "Bir koşuluk: pompalı tüfek ve 12 fişek.", "fiyat": 7, "sev": 3, "sinir": 1, "tek": true},
	{"id": "kemer", "ad": "Mermi kemeri", "acik": "Kalıcı: her kademe koşu başında 6 mermi ekler.", "fiyat": [6, 11, 18], "sev": [2, 4, 6], "sinir": 3},
	{"id": "mont_kor", "ad": "Kor montu", "acik": "Görünüş: 1. oyuncu kızıl mont giyer.", "fiyat": 9, "sev": 2, "sinir": 1, "ozel": true, "kd": "n", "grup": "mont"},
	{"id": "soba", "ad": "Cep sobası", "acik": "Kalıcı: donmaya az kala cebinde yanar ve seni ısıtır. Her kademe koşuda bir kez.", "fiyat": [8, 16], "sev": [2, 5], "sinir": 2, "ozel": true, "kd": "n"},
	{"id": "kanca", "ad": "Kancalı levye", "acik": "Kalıcı: levye üçte bir daha uzağa yetişir.", "fiyat": 10, "sev": 3, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "mont_cam", "ad": "Çam montu", "acik": "Görünüş: 1. oyuncu yeşil mont giyer.", "fiyat": 9, "sev": 4, "sinir": 1, "ozel": true, "kd": "n", "grup": "mont"},
	{"id": "siren", "ad": "Sirenli saat", "acik": "Kalıcı: çalar saat 11 saniye çalar ve daha uzaktan duyulur.", "fiyat": 12, "sev": 4, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "bot", "ad": "Tüylü bot", "acik": "Kalıcı: üşürken yavaşlamazsın, koşmaya devam edersin.", "fiyat": 14, "sev": 5, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "anten", "ad": "Uzun anten", "acik": "Kalıcı: helikopter beşte bir daha erken gelir.", "fiyat": 18, "sev": 6, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "yay", "ad": "Avcı yayı", "acik": "Kalıcı: koşuya yay ve 6 ok ile başlarsın.", "fiyat": 24, "sev": 7, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "mont_pilot", "ad": "Pilot montu", "acik": "Görünüş: 1. oyuncu reflektörlü altın pilot montu giyer.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "mont", "kd": "e", "kosul": "Bir kez kurtul"},
	{"id": "fener_kutup", "ad": "Kutup feneri", "acik": "Görünüş: 1. oyuncunun feneri kutup ışığı renginde yanar.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "fener", "kd": "e", "kosul": "Toplam 500 zombi indir"},
]
const MARKET_ESIK := [30, 110, 240, 430, 700, 1050, 1500]   # 2-8. seviye için gereken puan
const EFSANE_ZOMBI := 500        # kutup fenerini açan toplam zombi
const MARKET_KURTULUS := 80      # bir kurtuluşun puanı; indirilen her zombi 1 puan
const DEPO_ZOMBI := 25           # her 25 zombiye bir parça
const DEPO_TABAN_SURE := 30.0   # bu süreyi geçen koşu en az 1, dört katını geçen 2 parça getirir
const ILK_PAY := 2               # ilk koşudan sonra depoda en az bu kadar parça olur (en ucuz ürün)
const ILK_PAY_SURE := 10.0
const DEPO_KURTULUS := 6
const SOBA_ESIK := 18.0          # cep sobası bu ısıda yanar
const SOBA_ISI := 50.0

const SON_NEFES_CAN := 35.0
const BOMBA_R := 110.0
const BOMBA_HASAR := 13.0

static func kati(t: int) -> bool:
	return t == DUVAR or t == ARABA or t == AGAC

static func ic_mi(t: int) -> bool:
	return t == IC or t == KAPI
