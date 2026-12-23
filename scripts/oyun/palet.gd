extends RefCounted
## Sanat yönü: "Gece yarısı şehri: soğuk lacivert-petrol sınırlı palet, el fenerinin sıcak ışık konisi,
## zombiler koyu siluet, tek vurgu rengi alarm kırmızısı." Bütün renkler buradan okunur.

# gece tonları (koyudan açığa)
const GECE_0 := Color("#070a0e")   # çatı/duvar üstü
const GECE_1 := Color("#0e141b")   # duvar gövdesi
const GECE_2 := Color("#18222e")   # asfalt
const GECE_3 := Color("#222e3b")   # kaldırım
const GECE_4 := Color("#3a4a5b")   # kenar ışığı, çizgiler
const SOLUK := Color("#8fa3a8")    # ikincil yazı, ay ışığı
const KUM := Color("#ebdfc4")      # ana yazı, 1. oyuncu
const BUZ := Color("#a9d3e6")      # 2. oyuncu
const PILOT := Color("#ffb81f")    # efsane mont
const KUTUP := Color("#8dffd2")    # efsane fener
const FENER := Color("#ffd89a")    # sıcak ışık
const ALARM := Color("#e5484d")    # tek vurgu: tehlike, kan, sürü, düşük can

const IC_ZEMIN := Color("#56412f")
const CIM := Color("#2c4034")
const AGAC := Color("#12241d")
const AGAC_IC := Color("#2a4a3a")
const ASFALT := Color("#34414f")
const KALDIRIM := Color("#56677a")
const BORDUR := Color("#8496a6")
const SERIT := Color("#b9c4c4")
const DUVAR_UST := Color("#5c6b7b")
const DUVAR_ISIK := Color("#a9bccd")
const DUVAR_YUZ := Color("#5d4a48")   # tuğla ön yüz
const ARABALAR := [Color("#41607c"), Color("#7a3f3f"), Color("#4d6a58"), Color("#7d6a4a"), Color("#6c7680"), Color("#2f3a48")]
const PIST := Color("#48545c")

const ZOMBI := Color("#090b0d")
const ZOMBI_CILT := Color("#5f6d5c")
const IRI_CILT := Color("#6b6a58")
const KOSUCU_CILT := Color("#6d7a78")
const YAGMACI_CILT := Color("#7a6a55")
const ATES := Color("#ff9a3c")       # varil ve soba alevi
const AYAZ := Color("#cfe9ff")       # donma kenarı
const KAN := Color("#7d1f24")       # alarm kırmızısının koyusu (leke)

const PANEL := Color(0.055, 0.075, 0.1, 0.88)
const PANEL_KENAR := Color("#3a4a5b")

# ortam ışığı (CanvasModulate) ve ışıklar
const ORTAM := Color(0.52, 0.58, 0.72)
const LAMBA := Color("#ffd9a6")
const GUVENLI_LAMBA := Color("#ffcf8a")
const CIGIRTKAN := Color("#c79ad0")
