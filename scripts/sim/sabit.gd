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
]
const TEK_TEK_DOLDUR := [false, false, true, false]   # pompalı fişek fişek dolar

# zombiler: 0 yürüyen, 1 koşucu, 2 iri
const ZOMBILER := [
	{"ad": "Yürüyen", "can": 5.0, "hiz": 62.0, "r": 12.0, "hasar": 6.0, "bekleme": 0.9, "itme_dir": 1.0, "barikat": 1.0},
	{"ad": "Koşucu", "can": 2.5, "hiz": 168.0, "r": 11.0, "hasar": 5.0, "bekleme": 0.7, "itme_dir": 1.2, "barikat": 0.6},
	{"ad": "İri", "can": 24.0, "hiz": 50.0, "r": 17.0, "hasar": 16.0, "bekleme": 1.2, "itme_dir": 0.25, "barikat": 4.0},
	{"ad": "Yağmacı", "can": 14.0, "hiz": 92.0, "r": 13.0, "hasar": 9.0, "bekleme": 0.8, "itme_dir": 0.6, "barikat": 1.5},
]
const YAGMACI := 3               # pili senden önce bulmuş, sırtında taşıyan zombi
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

static func kati(t: int) -> bool:
	return t == DUVAR or t == ARABA or t == AGAC

static func ic_mi(t: int) -> bool:
	return t == IC or t == KAPI
