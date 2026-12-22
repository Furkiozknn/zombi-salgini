extends SceneTree
## Sekiz oyuncu profili (ve 2b harcama senaryosu) botlarla gerçek kurallarla oynatılır.
## godot --headless --script res://tests/profil.gd -- [--tohum=1,2] [--profil=acemi]

const S = preload("res://scripts/sim/sabit.gd")
const Dunya = preload("res://scripts/sim/dunya.gd")
const Bot = preload("res://scripts/bot.gd")

const DT := 1.0 / 30.0
const SINIR := 1200.0
var karakter := "bekci"
var _dosya: FileAccess

const PROFILLER := {
	"siradan": {"kisi": 1, "ayar": {}},
	"acemi": {"kisi": 1, "ayar": {"nisan_hata": 0.22, "tepki": 0.5, "sargi_esik": 0.3, "dikkat": 0.75, "kos": 0.25, "tezgah": false}},
	"hirsli": {"kisi": 1, "ayar": {"nisan_hata": 0.04, "tepki": 0.14, "yagma": 0.15, "kos": 0.95}},
	"hikaye": {"kisi": 1, "ayar": {"yagma": 0.75, "sessiz": 0.7, "kos": 0.3, "barikat": 0.6}},
	"kesifci": {"kisi": 1, "ayar": {"yagma": 1.0, "kos": 0.4}},
	"cok_harcayan": {"kisi": 1, "ayar": {}, "harca": "cok"},
	"ucretsiz": {"kisi": 1, "ayar": {}, "harca": "az"},
	"yayinci": {"kisi": 2, "ayar": {"nisan_hata": 0.1, "kos": 0.6}},
}

func _yaz(m: String) -> void:
	print(m)
	_dosya.store_line(m)
	_dosya.flush()

func _init() -> void:
	_dosya = FileAccess.open("res://araclar/profil_sonuc.txt", FileAccess.WRITE)
	var tohumlar := [11, 23, 37]
	var secili := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tohum="):
			tohumlar = []
			for t in a.substr(8).split(","):
				tohumlar.append(int(t))
		elif a.begins_with("--karakter="):
			karakter = a.substr(11)
		elif a.begins_with("--profil="):
			secili = a.substr(9)
	for ad in PROFILLER:
		if secili != "" and ad != secili:
			continue
		var top := {"kurtulus": 0, "sure": 0.0, "oldurme": 0, "isabet": 0.0, "bosluk": 0.0, "cephanesiz": 0.0, "en_az_mermi": 0.0, "dusme": 0, "kap": 0}
		var satirlar := []
		for t in tohumlar:
			var r := _kos(ad, PROFILLER[ad], t)
			_yaz("  .. %s tohum %d bitti: %s %s pil %d donma %.0f can, bitis fazi %s" % [ad, t, r["sonuc"], _sure(r["sure"]), r["pil"], r["dondu"], r["son_faz"]])
			satirlar.append(r)
			for k in top:
				top[k] += r[k]
		var n := float(tohumlar.size())
		_yaz("PROFIL %-13s kurtulus %d/%d  sure %s  oldurme %.0f  isabet %%%.0f  en uzun bos aralik %.0f sn  cephanesiz %.0f sn  en az mermi %.0f  dusme %.1f  kap %.0f" % [ad, top["kurtulus"], tohumlar.size(), _sure(top["sure"] / n), top["oldurme"] / n, top["isabet"] / n, top["bosluk"] / n, top["cephanesiz"] / n, top["en_az_mermi"] / n, top["dusme"] / n, top["kap"] / n])
		for r in satirlar:
			_yaz("   tohum %d: %s %s, oldurme %d, sonuc bolge %%%d, bos aralik en cok %.0f sn (%s)" % [r["tohum"], r["sonuc"], _sure(r["sure"]), r["oldurme"], r["bolge"], r["bosluk"], r["bosluk_yer"]])
	quit()

func _sure(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

func _kos(ad: String, pr: Dictionary, t: int) -> Dictionary:
	var d = Dunya.new(t, pr["kisi"], [karakter, karakter])
	var botlar := []
	for i in pr["kisi"]:
		var ayar: Dictionary = pr["ayar"].duplicate()
		if ad == "yayinci" and i == 1:
			ayar = {"nisan_hata": 0.16, "tepki": 0.35}
		botlar.append(Bot.new(i + 1, t, ayar))
	# 2b: "harcama varmış gibi" — çok harcayan başlangıçta bütün geliştirmeleri ve tüfeği satın almış sayılır,
	# az harcayan yalnız +6 parça almış sayılır. Oyunda mağaza yok; bu yalnız test tarafı.
	if pr.get("harca", "") == "cok":
		for o in d.oyuncular:
			for g in S.GELISTIRMELER:
				o.gelis[g["id"]] = true
			o.silahlar[3] = true
			o.sarjor[3] = 30
			o.yedek["tufek"] = 60
			o.can_max += 25.0
			o.can = o.can_max
	elif pr.get("harca", "") == "az":
		for o in d.oyuncular:
			o.parca += 6
	var son_yenilik := 0.0
	var bosluk := 0.0
	var bosluk_yer := "-"
	var esik := 0
	var cephanesiz := 0.0
	var en_az := 999
	var dusme := 0
	var kap := 0
	var tur_goruldu := {}
	var en_bolge := 0.0
	var son_faz := ""
	while d.faz != "bitti" and d.zaman < SINIR:
		var ks := []
		for b in botlar:
			ks.append(b.komut(d, DT))
		var faz_once: String = d.faz + ("/tipi" if d.tipi > 0.0 else "")
		d.adim(DT, ks)
		if d.faz == "bitti" and son_faz == "":
			son_faz = faz_once
		var yeni := ""
		for e in d.olaylar:
			match e["t"]:
				"suru_uyari", "final", "inis", "gelisti", "dustu", "barikat_kirildi", "yakti", "yagma_bos", "yagmaci_oldu", "tipi_uyari", "tipi_bitti":
					yeni = e["t"]
				"aldi":
					if e["tur"] == "silah":
						yeni = "silah"
				"arandi":
					kap += 1
				"fark":
					var z = e.get("tur")
					if z != null and not tur_goruldu.has(z):
						tur_goruldu[z] = true
						yeni = "yeni_tur"
			if e["t"] == "dustu":
				dusme += 1
		d.olaylar.clear()
		while d.kart_hak > 0 and d.kart_sec(0):
			pass
		if d.tezgah_acik >= 0:
			var o = d.oyuncular[d.tezgah_acik - 1]
			for g in S.GELISTIRMELER:
				d.gelistir(o.no, g["id"])
			d.tezgah_acik = -1
		if d.ayakta_oyuncular().size() > 0:
			en_bolge = maxf(en_bolge, d.harita.bolge(d.merkez()))
		var b2 := int(en_bolge * 10.0)
		if b2 > esik:
			esik = b2
			yeni = "bolge%d" % b2
		if yeni != "":
			if d.zaman - son_yenilik > bosluk:
				bosluk = d.zaman - son_yenilik
				bosluk_yer = "%s'den %s'e kadar" % [_sure(son_yenilik), _sure(d.zaman)]
			son_yenilik = d.zaman
		# cephane
		var o0 = d.oyuncular[0]
		var toplam := 0
		for s in [1, 2, 3, 4]:
			if o0.silahlar[s]:
				toplam += o0.sarjor[s] + o0.yedek[S.SILAHLAR[s]["mermi"]]
		en_az = mini(en_az, toplam)
		if toplam == 0:
			cephanesiz += DT
	if d.zaman - son_yenilik > bosluk:
		bosluk = d.zaman - son_yenilik
		bosluk_yer = "%s'den sona kadar" % _sure(son_yenilik)
	var dondu := 0.0
	for o in d.oyuncular:
		dondu += o.dondu
	var oldurme := 0
	var ates := 0
	var isabet := 0
	for o in d.oyuncular:
		oldurme += o.oldurme
		ates += o.ates
		isabet += o.isabet
	return {"tohum": t, "sonuc": d.sonuc if d.sonuc != "" else "sure_doldu", "kurtulus": 1 if d.sonuc == "kurtuldu" else 0,
		"sure": d.zaman, "oldurme": oldurme, "isabet": 100.0 * isabet / maxf(ates, 1.0), "bosluk": bosluk, "bosluk_yer": bosluk_yer,
		"cephanesiz": cephanesiz, "en_az_mermi": float(en_az), "dusme": dusme, "kap": kap, "bolge": int(en_bolge * 100.0), "pil": d.pil, "dondu": dondu, "son_faz": son_faz}
