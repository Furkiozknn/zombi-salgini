extends Translation
## İngilizce çeviri. Kodda Türkçe metin anahtardır; tablo (ceviri.gd) biçim kalıbıyla eşler:
## `#` bir sayı (12, 3.5, 1:07), `{}` herhangi bir metin. Yakalanan metin de ayrıca çevrilir.
## Parmakla oynanırken DOKUNMA tablosu klavye anlatımının yerine geçer (iki dilde de).
## İngilizce ya da dokunmatik açıkken TranslationServer'a eklenir; Label/Button kendiliğinden, çizilen yazılar tr() ile çevrilir.

var en := true
var dokunma := false
var _d_tam := {}                 # Türkçe -> [tr, en]
var _d_kalip: Array = []         # [RegEx, tr, en]
var _tus_eki := RegEx.create_from_string("\\s*\\((Enter|Esc|R|P|M|N|F|H|S|Boşluk|Space)\\)$")
var _tam := {}
var _yuzde := RegEx.create_from_string("%([0-9][0-9.,]*)")
var _kalip: Array = []           # [RegEx, hedef, uzunluk, genel]
var _bellek := {}
var eksik := {}                  # çevrilemeyen metinler (denetim için)


func kur(tablo: Array, dok: Array = []) -> void:
	locale = "en"
	for c: Array in dok:
		if "#" in c[0] or "{}" in c[0]:
			_d_kalip.append([_desen(c[0]), c[1], c[2]])
		else:
			_d_tam[c[0]] = [c[1], c[2]]
	for c: Array in tablo:
		var tr_metin: String = c[0]
		if not ("#" in tr_metin or "{}" in tr_metin):
			_tam[tr_metin] = c[1]
			continue
		_kalip.append([_desen(tr_metin), c[1], tr_metin.length(), tr_metin.to_lower() == tr_metin.to_upper()])
	_kalip.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])


func _desen(kalip: String) -> RegEx:
	var ozel := RegEx.create_from_string("[.*+?^${}()|\\[\\]\\\\/]")
	var r := ""
	for parca in kalip.replace("{}", "\u0001").split(""):
		if parca == "#":
			r += "([-+]?[0-9][0-9.,:]*)"
		elif parca == "\u0001":
			r += "(.+?)"
		else:
			r += ozel.sub(parca, "\\$0")
	return RegEx.create_from_string("^" + r + "$")


func sec(ingilizce: bool, dok: bool) -> void:
	en = ingilizce
	dokunma = dok
	locale = "en" if en else "tr"
	_bellek.clear()


func _get_message(kaynak: StringName, _baglam: StringName) -> StringName:
	return StringName(cevir(String(kaynak)))


func cevir(s: String) -> String:
	if en and not dokunma and _tam.has(s):
		return _tam[s]
	if _bellek.has(s):
		return _bellek[s]
	if _bellek.size() > 3000:
		_bellek.clear()
	var y := _coz(s)
	_bellek[s] = y
	return y


func _coz(s: String) -> String:
	if dokunma:
		if _d_tam.has(s):
			return _d_tam[s][1 if en else 0]
		for k: Array in _d_kalip:
			var m: RegExMatch = k[0].search(s)
			if m != null:
				return _doldur(k[2 if en else 1], m)
		if en and _tam.has(s):
			return _tus_eki.sub(_tam[s], "")
		s = _tus_eki.sub(s, "")
	if not en:
		for ayrac: String in ["\n", "  ·  ", " · ", "    "]:
			if ayrac in s:
				return ayrac.join(Array(s.split(ayrac)).map(cevir))
		return s
	if _tam.has(s):
		return _tam[s]
	if s.to_lower() == s.to_upper():
		return _yuzde.sub(s, "$1%", true)   # harf yok; %40 -> 40%
	if "\n" in s:
		return "\n".join(Array(s.split("\n")).map(cevir))
	var c := s.strip_edges()
	if c != s:
		return s.replace(c, cevir(c))
	var y := _kalipla(s, false)
	if y != "":
		return y
	for ayrac: String in ["  ·  ", " · ", "    ", "   ", "  "]:
		if ayrac in s:
			return ayrac.join(Array(s.split(ayrac)).map(cevir))
	y = _kalipla(s, true)          # "{}: {}" gibi harfsiz kalıplar en son
	if y == "" and eksik.size() < 400:
		eksik[s] = true
	return y if y != "" else s


func _kalipla(s: String, genel: bool) -> String:
	for k: Array in _kalip:
		if k[3] != genel:
			continue
		var m: RegExMatch = k[0].search(s)
		if m == null:
			continue
		return _doldur(k[1], m)
	return ""


func _doldur(hedef: String, m: RegExMatch) -> String:
	var i := 0
	var cikti := ""
	for ch in hedef.replace("{}", "\u0001").split(""):
		if ch == "#" or ch == "\u0001":
			i += 1
			cikti += cevir(m.get_string(i)) if i <= m.get_group_count() else ""
		else:
			cikti += ch
	return cikti
