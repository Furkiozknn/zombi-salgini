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
const FENER := Color("#ffd89a")    # sıcak ışık
const ALARM := Color("#e5484d")    # tek vurgu: tehlike, kan, sürü, düşük can

const IC_ZEMIN := Color("#2a2621")
const IC_CIZGI := Color("#211e1a")
const CIM := Color("#15211b")
const AGAC := Color("#0c1611")
const AGAC_IC := Color("#18271e")
const ARABA := Color("#26313f")
const ARABA_CAM := Color("#3f5366")
const PIST := Color("#1f2a24")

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
const ORTAM := Color(0.43, 0.48, 0.62)
const LAMBA := Color("#9fb4c6")
const GUVENLI_LAMBA := Color("#ffcf8a")
const CIGIRTKAN := Color("#c79ad0")
