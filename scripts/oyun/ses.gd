extends Node
## Silah, zombi ve çevre sesleri gerçek kayıt (ses/KAYNAK.txt), birkaç tını kodla üretilir; müzik muzik/KAYNAK.txt. Aynı anda en çok 14 ses; uzak sesler kısık.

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
	sesler["tabanca"] = preload("res://ses/tabanca.ogg")
	sesler["pompali"] = preload("res://ses/pompali.ogg")
	sesler["tufek"] = preload("res://ses/tufek.ogg")
	sesler["levye"] = preload("res://ses/levye.ogg")
	sesler["isabet"] = [preload("res://ses/isabet1.ogg"), preload("res://ses/isabet2.ogg")]
	sesler["oldu"] = [preload("res://ses/oldu1.ogg"), preload("res://ses/oldu2.ogg")]
	sesler["bos"] = preload("res://ses/bos.ogg")
	sesler["doldur"] = preload("res://ses/doldur.ogg")
	sesler["aldi"] = _blip(660.0, 990.0, 0.12)
	sesler["silah"] = preload("res://ses/silah.ogg")
	sesler["barikat"] = [preload("res://ses/barikat1.ogg"), preload("res://ses/barikat2.ogg")]
	sesler["kirildi"] = preload("res://ses/kirildi.ogg")
	sesler["hasar"] = [preload("res://ses/aci1.ogg"), preload("res://ses/aci2.ogg"), preload("res://ses/aci3.ogg"), preload("res://ses/aci4.ogg")]
	sesler["inilti"] = [preload("res://ses/inilti1.ogg"), preload("res://ses/inilti2.ogg")]    # hırıltı ve gerilim kayıtları: PhlegmLee (CC0), bkz. ses/KAYNAK.txt
	sesler["hirilti"] = preload("res://ses/hirilti.ogg")
	sesler["suru"] = preload("res://ses/suru.ogg")
	sesler["telsiz"] = preload("res://ses/telsiz.ogg")
	sesler["kurtuldu"] = _akor([392.0, 494.0, 587.0], 1.4)
	sesler["oldu_son"] = preload("res://ses/son.ogg")
	sesler["sargi"] = preload("res://ses/sargi.ogg")
	sesler["tus"] = _tik(1200.0, 0.02, 0.3)
	sesler["saat"] = _zil(0.45)
	sesler["yay"] = preload("res://ses/yay.ogg")
	sesler["ciglik"] = preload("res://ses/ciglik.ogg")
	sesler["buz"] = [preload("res://ses/buz1.ogg"), preload("res://ses/buz2.ogg")]
	sesler["patladi"] = preload("res://ses/patladi.ogg")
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
	var nabiz: AudioStreamOggVorbis = preload("res://ses/kalp.ogg")
	nabiz.loop = true
	_kalp.stream = nabiz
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

func _tik(frek: float, sure: float, guc: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		o[i] = sin(TAU * frek * t) * exp(-t / (sure * 0.3)) * guc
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
