extends Node
## Kodla üretilen efektler ve hazır müzik döngüsü (Abstraction, CC0; bkz. muzik/KAYNAK.txt). Aynı anda en çok 14 ses; uzak sesler kısık.

const HZ := 22050
const MUZIK := preload("res://muzik/gece.ogg")
var acik := true:
	set(v):
		acik = v
		if _muzik != null:
			_muzik.stream_paused = not v
var _muzik: AudioStreamPlayer
var muzik_db := -12.0            # hedef düzey (ana.gd duruma göre ayarlar)
var sesler := {}
var _oyn: Array = []
var _dongu: AudioStreamPlayer
var _kalp: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var dinleyici := Vector2.ZERO

func _ready() -> void:
	_rng.seed = 99
	sesler["tabanca"] = _patlama(0.22, 0.9, 140.0, 0.05)
	sesler["pompali"] = _patlama(0.42, 1.0, 85.0, 0.09)
	sesler["tufek"] = _patlama(0.14, 0.75, 180.0, 0.035)
	sesler["levye"] = _hisirti(0.16, 0.35, true)
	sesler["isabet"] = _vurus(0.09, 120.0, 0.7)
	sesler["oldu"] = _vurus(0.22, 70.0, 0.8)
	sesler["bos"] = _tik(1800.0, 0.03, 0.4)
	sesler["doldur"] = _cift_tik()
	sesler["aldi"] = _blip(660.0, 990.0, 0.12)
	sesler["silah"] = _tik(900.0, 0.05, 0.5)
	sesler["barikat"] = _vurus(0.08, 210.0, 0.8)
	sesler["kirildi"] = _hisirti(0.35, 0.7, false)
	sesler["hasar"] = _vurus(0.18, 95.0, 0.9)
	sesler["inilti"] = [preload("res://ses/inilti1.ogg"), preload("res://ses/inilti2.ogg")]    # hırıltı ve gerilim kayıtları: PhlegmLee (CC0), bkz. ses/KAYNAK.txt
	sesler["hirilti"] = preload("res://ses/hirilti.ogg")
	sesler["suru"] = preload("res://ses/suru.ogg")
	sesler["telsiz"] = _hisirti(0.8, 0.35, false)
	sesler["kurtuldu"] = _akor([392.0, 494.0, 587.0], 1.4)
	sesler["oldu_son"] = preload("res://ses/son.ogg")
	sesler["sargi"] = _hisirti(0.5, 0.18, false)
	sesler["tus"] = _tik(1200.0, 0.02, 0.3)
	sesler["saat"] = _zil(0.45)
	sesler["yay"] = _hisirti(0.12, 0.4, false)
	sesler["ciglik"] = _inilti(1.0, 430.0)
	sesler["buz"] = _hisirti(0.28, 0.6, false)
	sesler["patladi"] = _patlama(0.9, 1.0, 55.0, 0.18)
	var dongu_m: AudioStreamOggVorbis = MUZIK
	dongu_m.loop = true
	_muzik = AudioStreamPlayer.new()
	_muzik.stream = dongu_m
	_muzik.volume_db = -30.0
	add_child(_muzik)
	_muzik.play()
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_oyn.append(p)
	_dongu = AudioStreamPlayer.new()
	_dongu.stream = _pervane()
	_dongu.volume_db = -60.0
	add_child(_dongu)
	_kalp = AudioStreamPlayer.new()
	_kalp.stream = _kalp_dongu()
	_kalp.volume_db = -60.0
	add_child(_kalp)

func _process(delta: float) -> void:
	_muzik.volume_db = move_toward(_muzik.volume_db, muzik_db, delta * 8.0)

func cal(ad: String, db := 0.0, perde := 1.0, konum = null) -> void:
	if not acik or not sesler.has(ad):
		return
	if konum != null:
		var d: float = (konum as Vector2).distance_to(dinleyici)
		if d > 1400.0:
			return
		db -= d / 1400.0 * 18.0
	for p in _oyn:
		if not p.playing:
			var ses_: Variant = sesler[ad]
			p.stream = (ses_ as Array).pick_random() if ses_ is Array else ses_
			p.volume_db = db
			p.pitch_scale = perde
			p.play()
			return

## Helikopter pervanesi (0: yok, 1: tam) ve düşük can kalp atışı.
func dongu(pervane: float, kalp: float) -> void:
	_ayarla(_dongu, pervane, -6.0)
	_ayarla(_kalp, kalp, -8.0)

func _ayarla(p: AudioStreamPlayer, g: float, en: float) -> void:
	if not acik or g <= 0.01:
		if p.playing:
			p.stop()
		return
	if not p.playing:
		p.play()
	p.volume_db = lerpf(-40.0, en, clampf(g, 0.0, 1.0))

func _wav(o: PackedFloat32Array, dongu_mu := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	var b := PackedByteArray()
	b.resize(o.size() * 2)
	for i in o.size():
		b.encode_s16(i * 2, int(clampf(o[i], -1.0, 1.0) * 32000.0))
	w.data = b
	if dongu_mu:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = o.size()
	return w

func _patlama(sure: float, guc: float, govde: float, keskin: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / HZ
		var zarf := exp(-t / (sure * 0.28))
		var gur := _rng.randf_range(-1, 1)
		lp += (gur - lp) * 0.35
		var ust := gur * exp(-t / keskin)
		o[i] = (lp * 0.7 * zarf + ust * 0.6 + sin(TAU * govde * t * (1.0 - t * 2.0)) * zarf * 0.8) * guc
	return _wav(o)

func _hisirti(sure: float, guc: float, yukselen: bool) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		var zarf := sin(PI * t) if yukselen else exp(-t * 4.0)
		lp += (_rng.randf_range(-1, 1) - lp) * (0.15 + 0.5 * t if yukselen else 0.25)
		o[i] = lp * zarf * guc
	return _wav(o)

func _vurus(sure: float, frek: float, guc: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var zarf := exp(-t / (sure * 0.3))
		o[i] = (sin(TAU * frek * t * (1.0 - t * 1.5)) * 0.8 + _rng.randf_range(-1, 1) * 0.3 * exp(-t * 60.0)) * zarf * guc
	return _wav(o)

func _tik(frek: float, sure: float, guc: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		o[i] = sin(TAU * frek * t) * exp(-t / (sure * 0.3)) * guc
	return _wav(o)

func _cift_tik() -> AudioStreamWAV:
	var n := int(0.22 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var a := sin(TAU * 1400.0 * t) * exp(-t / 0.008)
		var t2 := t - 0.14
		var b := sin(TAU * 900.0 * t2) * exp(-t2 / 0.012) if t2 > 0.0 else 0.0
		o[i] = (a + b) * 0.45
	return _wav(o)

func _zil(sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var vur := exp(-fmod(t, 0.045) * 45.0)      # çekicin iki çana hızlı vuruşu
		o[i] = (sin(TAU * 2100.0 * t) + 0.6 * sin(TAU * 3170.0 * t)) * vur * 0.25 * minf((sure - t) * 20.0, 1.0)
	return _wav(o)

func _blip(f0: float, f1: float, sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	for i in n:
		var t := float(i) / n
		faz += TAU * lerpf(f0, f1, t) / HZ
		o[i] = sin(faz) * sin(PI * t) * 0.3
	return _wav(o)

func _inilti(sure: float, frek: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		var f := frek * (1.0 + 0.25 * sin(t * PI) - 0.2 * t) + sin(t * 40.0) * 6.0
		faz += TAU * f / HZ
		lp += (_rng.randf_range(-1, 1) - lp) * 0.1
		var ses := sin(faz) + 0.5 * sin(faz * 2.01) + 0.3 * sin(faz * 3.03)
		o[i] = (ses * 0.25 + lp * 0.5) * sin(PI * t) * (0.6 + 0.4 * sin(faz * 0.013))
	return _wav(o)

func _siren(sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	for i in n:
		var t := float(i) / n
		faz += TAU * (260.0 + 140.0 * sin(t * PI)) / HZ
		o[i] = (sin(faz) * 0.5 + sin(faz * 1.5) * 0.2) * sin(PI * t) * 0.45
	return _wav(o)

func _akor(frekler: Array, sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var v := 0.0
		for k in frekler.size():
			var tt := t - k * 0.12
			if tt > 0.0:
				v += sin(TAU * frekler[k] * tt) * exp(-tt * 1.6)
		o[i] = v * 0.22
	return _wav(o)

func _pervane() -> AudioStreamWAV:
	var n := int(0.5 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / HZ
		lp += (_rng.randf_range(-1, 1) - lp) * 0.08
		o[i] = lp * (0.4 + 0.6 * absf(sin(TAU * 8.0 * t))) * 0.9
	return _wav(o, true)

func _kalp_dongu() -> AudioStreamWAV:
	var n := int(0.9 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var a := sin(TAU * 55.0 * t) * exp(-t / 0.05)
		var t2 := t - 0.22
		var b := sin(TAU * 50.0 * t2) * exp(-t2 / 0.06) * 0.7 if t2 > 0.0 else 0.0
		o[i] = (a + b) * 0.8
	return _wav(o, true)
