extends Translation
## İngilizce çeviri. Kodda Türkçe metin anahtardır; tablo (ceviri.gd) biçim kalıbıyla eşler:
## `#` bir sayı (12, 3.5, 1:07), `{}` herhangi bir metin. Yakalanan metin de ayrıca çevrilir.
## Yalnız İngilizce seçiliyken TranslationServer'a eklenir; Label/Button kendiliğinden, çizilen yazılar tr() ile çevrilir.

var _tam := {}
var _yuzde := RegEx.create_from_string("%([0-9][0-9.,]*)")
var _kalip: Array = []           # [RegEx, hedef, uzunluk, genel]
var _bellek := {}
var eksik := {}                  # çevrilemeyen metinler (denetim için)


func kur(tablo: Array) -> void:
	locale = "en"
	var ozel := RegEx.create_from_string("[.*+?^${}()|\\[\\]\\\\/]")
	for c: Array in tablo:
		var tr_metin: String = c[0]
		if not ("#" in tr_metin or "{}" in tr_metin):
			_tam[tr_metin] = c[1]
			continue
		var r := ""
		for parca in tr_metin.replace("{}", "\u0001").split(""):
			if parca == "#":
				r += "([-+]?[0-9][0-9.,:]*)"
			elif parca == "\u0001":
				r += "(.+?)"
			else:
				r += ozel.sub(parca, "\\$0")
		_kalip.append([RegEx.create_from_string("^" + r + "$"), c[1], tr_metin.length(), tr_metin.to_lower() == tr_metin.to_upper()])
	_kalip.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])


func _get_message(kaynak: StringName, _baglam: StringName) -> StringName:
	return StringName(cevir(String(kaynak)))


func cevir(s: String) -> String:
	if _tam.has(s):
		return _tam[s]
	if _bellek.has(s):
		return _bellek[s]
	if _bellek.size() > 3000:
		_bellek.clear()
	var y := _coz(s)
	_bellek[s] = y
	return y


func _coz(s: String) -> String:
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
		var hedef: String = k[1]
		var i := 0
		var cikti := ""
		for ch in hedef.replace("{}", "\u0001").split(""):
			if ch == "#" or ch == "\u0001":
				i += 1
				cikti += cevir(m.get_string(i)) if i <= m.get_group_count() else ""
			else:
				cikti += ch
		return cikti
	return ""
