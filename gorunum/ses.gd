extends Node
## Metal, halat ve motor sesleri gerçek kayıt (ses/KAYNAK.txt); arayüz tınıları kodla üretilir. Hepsi havuzdan çalınır.
## İki araba için döngülü motor sesi; perde hıza, ses gaza bağlı.

const ORAN := 22050
var acik := true
var _sesler: Dictionary = {}
var _havuz: Array = []
var _sira := 0
var _motor: Array = []
var _gicirti_t := 0.0
var muzik_acik := true
var _muzik: AudioStreamPlayer


func _ready() -> void:
	# müzik: Abstraction (CC0), bkz. muzik/KAYNAK.txt
	_muzik = AudioStreamPlayer.new()
	var ogg: AudioStreamOggVorbis = load("res://muzik/mesai.ogg")
	ogg.loop = true
	_muzik.stream = ogg
	_muzik.volume_db = -50.0
	add_child(_muzik)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_havuz.append(p)
	_sesler["tik"] = _uret(0.04, func(t: float) -> float: return sin(t * TAU * 900.0) * 0.25 * _zarf(t, 0.04))
	_sesler["civata"] = _uret(0.22, func(t: float) -> float:
		var f := 1320.0 if t < 0.07 else 1760.0
		return (sin(t * TAU * f) * 0.3 + sin(t * TAU * f * 2.0) * 0.08) * _zarf(t, 0.22))
	_sesler["mesai_bitti"] = _uret(0.7, func(t: float) -> float:
		return sin(t * TAU * (700.0 - t * 800.0)) * 0.28 * _zarf(t, 0.7) + (_gurultu() * 0.35 * _zarf(t - 0.55, 0.15) if t > 0.55 else 0.0))
	_sesler["kontrol"] = _uret(0.4, func(t: float) -> float:
		var f := 660.0 if t < 0.13 else 990.0
		return sin(t * TAU * f) * 0.3 * _zarf(fmod(t, 0.2), 0.2))
	_sesler["sarkti"] = _uret(0.25, func(t: float) -> float: return sin(t * TAU * (500.0 + t * 500.0)) * 0.22 * _zarf(t, 0.25))
	_sesler["bitti"] = _uret(1.3, func(t: float) -> float:
		var notalar := [523.0, 659.0, 784.0, 1046.0]
		var f: float = notalar[mini(3, int(t / 0.16))]
		return (sin(t * TAU * f) * 0.28 + _kare(t, f * 0.5) * 0.06) * _zarf(t, 1.3))
	_sesler["makas"] = _uret(0.3, func(t: float) -> float: return _kare(t, 1250.0) * 0.16 * _zarf(fmod(t, 0.15), 0.07) if fmod(t, 0.15) < 0.07 else 0.0)
	_sesler["kemir"] = _uret(0.12, func(t: float) -> float: return (_kare(t, 120.0) * 0.12 + _gurultu() * 0.14) * _zarf(t, 0.12))
	_sesler["dalga"] = _uret(0.5, func(t: float) -> float: return _kare(t, 294.0 if t < 0.2 else 392.0) * 0.14 * _zarf(fmod(t, 0.25), 0.25))
	# Gerçek kayıtlar (bkz. ses/KAYNAK.txt); çeşitlerden her seferinde biri çalar.
	_sesler["koptu"] = preload("res://ses/koptu.ogg")
	_sesler["dustu"] = preload("res://ses/dustu.ogg")
	_sesler["carpti"] = [preload("res://ses/carpti1.ogg"), preload("res://ses/carpti2.ogg"), preload("res://ses/carpti3.ogg")]
	_sesler["kol"] = preload("res://ses/kol.ogg")
	_sesler["plaka"] = preload("res://ses/plaka.ogg")
	_sesler["kapi"] = preload("res://ses/kapi_ac.ogg")
	_sesler["kapi_kapa"] = preload("res://ses/kapi_kapa.ogg")
	_sesler["dolgu"] = preload("res://ses/dolgu.ogg")
	_sesler["gicirti"] = [preload("res://ses/gicirti1.ogg"), preload("res://ses/gicirti2.ogg"), preload("res://ses/gicirti3.ogg")]
	_sesler["bicti"] = [preload("res://ses/robot_ezildi1.ogg"), preload("res://ses/robot_ezildi2.ogg")]
	_sesler["sarsildi"] = [preload("res://ses/robot1.ogg"), preload("res://ses/robot2.ogg")]
	_sesler["sondu"] = preload("res://ses/lamba_kirildi.ogg")
	# Motor: iki aracın kendi motor kaydı, perdesi hıza bağlı döngü.
	var motorlar: Array = [preload("res://ses/motor1.ogg"), preload("res://ses/motor2.ogg")]
	for k in 2:
		var m := AudioStreamPlayer.new()
		var kayit: AudioStreamOggVorbis = motorlar[k]
		kayit.loop = true
		m.stream = kayit
		m.volume_db = -60.0
		add_child(m)
		_motor.append(m)


func _kare(t: float, f: float) -> float:
	return 1.0 if fmod(t * f, 1.0) < 0.5 else -1.0


func _gurultu() -> float:
	return randf_range(-1.0, 1.0)


func _zarf(t: float, sure: float) -> float:
	return clampf(minf(t / 0.01, 1.0) * (1.0 - t / sure), 0.0, 1.0)


func _uret(sure: float, f: Callable) -> AudioStreamWAV:
	var n := int(sure * ORAN)
	var veri := PackedByteArray()
	veri.resize(n * 2)
	for i in n:
		veri.encode_s16(i * 2, int(clampf(f.call(float(i) / ORAN), -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = ORAN
	s.data = veri
	return s


func cal(ad: String, perde: float = 1.0) -> void:
	if not acik or not _sesler.has(ad):
		return
	var p: AudioStreamPlayer = _havuz[_sira]
	_sira = (_sira + 1) % _havuz.size()
	var ses_: Variant = _sesler[ad]
	p.stream = (ses_ as Array).pick_random() if ses_ is Array else ses_
	p.pitch_scale = perde * randf_range(0.95, 1.05)
	p.play()


## Müzik: bölümde kısık, Gece Mesaisi'nde yüksek.
func muzik(calsin: bool, mesaide: bool, dt: float) -> void:
	if not muzik_acik or not acik:
		if _muzik.playing:
			_muzik.stop()
		return
	if not _muzik.playing:
		_muzik.play()
	var hedef := -11.0 if calsin and mesaide else (-16.0 if calsin else -19.0)
	_muzik.volume_db = move_toward(_muzik.volume_db, hedef, dt * (60.0 if _muzik.volume_db < -24.0 else 6.0))


## Her kare: motor perdesi ve sesi, halat gıcırtısı.
func surekli(d: Dunya, dt: float, calsin: bool) -> void:
	for k in 2:
		var m: AudioStreamPlayer = _motor[k]
		if not acik or not calsin or d == null:
			if m.playing:
				m.stop()
			continue
		if not m.playing:
			m.play()
		var a: Dictionary = d.arabalar[k]
		var hiz := (a["v"] as Vector2).length() / Veri.AZAMI_HIZ
		m.pitch_scale = lerpf(m.pitch_scale, 0.7 + hiz * 1.1 + (0.1 if k == 1 else 0.0), 1.0 - exp(-8.0 * dt))
		var hedef_db := -26.0 + absf(float(a.get("gaz", 0.0))) * 8.0 + hiz * 4.0
		m.volume_db = lerpf(m.volume_db, hedef_db, 1.0 - exp(-8.0 * dt))
	_gicirti_t -= dt
	if calsin and d != null and d.gerilim > 0.45 and _gicirti_t <= 0.0:
		_gicirti_t = lerpf(0.35, 0.12, d.gerilim)
		cal("gicirti", 0.8 + d.gerilim * 0.6)
