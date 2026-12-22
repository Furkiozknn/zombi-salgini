extends RefCounted
## Bir oyuncunun bir karelik niyeti. Girdi (klavye, fare, oyun kolu, bot, ileride ağ) bunu üretir;
## simülasyon yalnız bunu okur.

var hareket := Vector2.ZERO      # uzunluğu en çok 1
var nisan := Vector2.ZERO        # dünya yönü (birim); sıfırsa yön korunur
var ates := false                # basılı
var ates_bas := false            # bu karede basıldı
var doldur := false
var etkilesim := false           # basılı (ara, barikat, kaldır, telsiz)
var etkilesim_bas := false
var silah := -1                  # 0-3 doğrudan seçim
var silah_kay := 0               # +1 / -1
var kos := false
var sargi := false
var firlat := false              # çalar saat at

func sozluk() -> Dictionary:
	return {"h": [hareket.x, hareket.y], "n": [nisan.x, nisan.y], "a": ates, "ab": ates_bas, "d": doldur,
		"e": etkilesim, "eb": etkilesim_bas, "s": silah, "sk": silah_kay, "k": kos, "sg": sargi, "f": firlat}
