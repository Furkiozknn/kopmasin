extends RefCounted
## Kopmasın!'ın ara sahneleri: paydosta kalan iki çekici, buz tutan yarı, Gece Mesaisi ve son bayrak. Oyunun kendi çizimi; sahne ayrı bir
## Dunya'da oynar, oyuncunun bölümüne dokunmaz. Kamera `sahne.cekim`. Hepsi bölüm aralarında ve birer kez çıkar, giriş menüden yeniden izlenir.

const SES := {"sarkti": "sarkti", "bicildi": "bicti", "robot_sarsildi": "sarsildi", "kemirdi": "kemir", "lamba_sondu": "sondu", "koptu": "koptu"}

var ana
var hiz := 1.0          # ağır çekim
var motor := false      # motor ve halat sesi
var _w: Dunya
var _kopuk := false


func _init(a) -> void:
	ana = a


static func _y(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


## t anının a..b aralığındaki yumuşak 0..1 ilerleyişi.
static func _d(t: float, a: float, b: float) -> float:
	return _y(clampf((t - a) / (b - a), 0.0, 1.0))


static func _an(t: float, dt: float, n: float) -> bool:
	return t >= n and t - dt < n


## Kadraj: m çevresindeki en az gen x yuk'luk alan üst bantla yazının arasına sığar; aci hafif yana yatırır.
func _bak(m: Vector2, gen: float, yuk: float, aci := 0.0) -> void:
	ana.sahne.cekim = {"m": m, "gen": gen, "yuk": yuk, "aci": aci, "halatsiz": _kopuk}


func _ac(l: Array, bitti: Callable, koru := 0.35) -> void:
	var s = ana.sahne
	var eski: String = ana.mod
	var et: Array = s.etiketler
	ana.mod = "sahne"
	ana.arayuz.visible = false
	s.etiketler = ["", ""]
	ana.ara.oyna(l, func() -> void:
		var son := _w
		_w = null
		hiz = 1.0
		_kopuk = false
		s.cekim = {}
		s.etiketler = et
		ana.arayuz.visible = true
		ana.mod = eski
		if bitti.is_valid():
			bitti.call()
		if s.dunya == son:                    # yeni bölüm açılmadıysa oyuncunun kendi dünyası geri gelir
			s.kur(ana.dunya), koru)


## Sahnenin dünyası; arabalar [x, y, açı].
func _kur(b: Dictionary, a0: Array, a1: Array, no := 0) -> void:
	b = b.duplicate()
	b["baslangic"] = [a0, a1]
	_w = Dunya.new()
	_w.kur(b, no)
	_goster()


func _goster() -> void:
	hiz = 1.0
	motor = true
	_kopuk = false
	ana.sahne.kur(_w)


static func _avlu(ek := {}) -> Dictionary:
	var b := {"boyut": [1500, 900], "duvarlar": Bolumler._cerceve(1500, 900) + [[330, 20, 240, 130], [980, 760, 260, 120]], "bitis": [1380, 60, 80, 90],
		"kasalar": [[1010, 230], [1056, 238], [1030, 192], [430, 690]], "direkler": [[300, 760, 20], [1230, 300, 20]]}
	b.merge(ek, true)
	return b


func _ses(ad: String, perde := 1.0) -> void:
	ana.ses.cal(ad, perde)


## Oyunun kendi kurallarıyla bir adım. Halat koparsa arabalar başa dönmez, kaydıkları yerde kalır.
func _adim(dt: float, g: Array) -> void:
	var eski := _w.arabalar
	_w.adim(dt * hiz, g)
	for o: Dictionary in _w.olaylar:
		ana.sahne.olay(o)
		if SES.has(o["tur"]):
			_ses(SES[o["tur"]])
		if o["tur"] == "koptu" and not (_w is Mesai):
			_w.arabalar = eski
			_kopuk = true


## Kuralsız sürüş: i arabası verilen yere gider, hızı toz ve iz için hesaplanır.
func _koy(i: int, p: Vector2, aci: float, dt: float, kayma := 0.0) -> void:
	var a: Dictionary = _w.arabalar[i]
	a["v"] = ((p - (a["p"] as Vector2)) / maxf(dt * hiz, 0.004)).limit_length(420.0)
	a["p"] = p
	a["a"] = aci
	a["kayma"] = kayma
	a["gaz"] = clampf((a["v"] as Vector2).length() / 200.0, 0.0, 1.0)


static func _orta(d: Dunya) -> Vector2:
	return ((d.arabalar[0]["p"] as Vector2) + (d.arabalar[1]["p"] as Vector2)) * 0.5


const DUR := {"gaz": 0.0, "don": 0.0, "fren": true}


func giris(bitti: Callable) -> void:
	_ac([
		{"sure": 3.7, "yazi": "Paydos oldu. Şantiyede iki küçük çekici kaldı.", "gir": func() -> void:
			_kur(_avlu(), [330, 520, -0.2], [1170, 400, PI - 0.2])
			_kopuk = true
			_bak(Vector2(750, 460), 860, 360, 0.05),
		"kare": func(k: float, t: float, dt: float) -> void:                 # iki yandan gelip kuyruk kuyruğa kayarak dururlar
			var y := _d(t, 0.0, 2.3)
			var don := _d(t, 1.3, 2.4)
			_koy(0, Vector2(lerpf(330, 702, y), 520 - 72 * sin(y * PI * 0.5)), lerpf(-0.2, -PI, don), dt, 90.0 * sin(don * PI))
			_koy(1, Vector2(lerpf(1170, 798, y), 400 + 48 * sin(y * PI * 0.5)), lerpf(PI - 0.2, 0.0, don), dt, 90.0 * sin(don * PI))
			_bak(Vector2(750, 452), lerpf(860, 380, _y(k)), lerpf(360, 190, _y(k)), lerpf(0.05, -0.02, k))},
		{"sure": 3.5, "yazi": "Turuncu ile Turkuaz. Aralarında tek bir halat var.", "gir": func() -> void:
			_kur(_avlu(), [702, 448, PI], [798, 448, 0.0])
			_kopuk = true
			_bak(Vector2(750, 446), 330, 170, -0.03),
		"kare": func(k: float, t: float, dt: float) -> void:                 # yakın: halat bağlanır, gerilene kadar açılırlar
			if _an(t, dt, 0.7):
				_kopuk = false
				ana.sahne.olay({"tur": "baglandi", "p": Vector2(750, 446)})
				for i in 14:
					ana.sahne._parca_ekle(Vector2(750, 446), Vector2.from_angle(i * TAU / 14.0) * (90.0 + 50.0 * (i % 2)), 0.6, "kivilcim", Renk.IYI, 4.0)
				_ses("kontrol")
			var g := {"gaz": 0.42 if t > 1.1 else 0.0, "don": 0.0, "fren": t <= 1.1}
			if _kopuk:
				_koy(0, Vector2(702, 448), PI, dt)
				_koy(1, Vector2(798, 448), 0.0, dt)
			else:
				_adim(dt, [g, g])
			_bak(Vector2(750, 446), lerpf(330, 440, _d(t, 0.9, 3.2)), 170, lerpf(-0.03, 0.04, k))},
		{"sure": 4.2, "yazi": "Biri boşluğa sarkarsa öteki frene basıp onu tutar.", "gir": func() -> void:
			_kur(_avlu({"cukurlar": [[760, 20, 330, 860]], "kasalar": [[500, 250], [548, 262]], "duvarlar": Bolumler._cerceve(1500, 900)}), [600, 460, 0.0], [470, 460, 0.0])
			_bak(Vector2(640, 460), 560, 260, 0.04),
		"kare": func(k: float, t: float, dt: float) -> void:                 # önceki sarkar, arkadaki durur, sonra geri çeker
			var cek := t > 2.3
			_adim(dt, [{"gaz": -1.0 if cek else (0.75 if t < 1.3 else 0.25), "don": 0.0, "fren": false}, {"gaz": -1.0, "don": 0.0, "fren": false} if cek else ({"gaz": 0.8, "don": 0.0, "fren": false} if t < 0.75 else DUR)])
			_bak(_orta(_w) + Vector2(30, 0), lerpf(560, 400, _d(t, 0.2, 2.4)), lerpf(260, 200, k), lerpf(0.04, -0.05, k))},
		{"sure": 3.9, "yazi": "Ama çok çekerseniz halat kopar. Birlikte sürün!", "gir": func() -> void:
			_kur(_avlu(), [672, 450, PI], [828, 450, 0.0])
			_bak(Vector2(750, 450), 420, 190, -0.04),
		"kare": func(k: float, t: float, dt: float) -> void:                 # ters yöne tam gaz: halat kızarır, titrer, ağır çekimde kopar
			if _kopuk:
				hiz = lerpf(0.22, 1.0, _d(t, 2.1, 2.9))
				for i in 2:
					var a: Dictionary = _w.arabalar[i]
					var v: Vector2 = (a["v"] as Vector2) * exp(-2.2 * dt * hiz)
					a["v"] = v
					a["p"] = (a["p"] as Vector2) + v * dt * hiz
					a["a"] = float(a["a"]) + (0.9 if i == 0 else -0.7) * dt * hiz * clampf(v.length() / 120.0, 0.0, 1.0)
			else:
				hiz = 0.5 if _w.gerilim > 0.72 else 1.0
				var g := {"gaz": 0.8 if t < 1.0 else 1.0, "don": 0.0, "fren": false} if t > 0.5 else DUR
				_adim(dt, [g, g])
			_bak(Vector2(750, 450), lerpf(420, 300, _d(t, 0.0, 1.6)) + 190.0 * _d(t, 2.2, 3.8), 180, lerpf(-0.04, 0.05, k))},
	], bitti)


## İlk kez onuncu bölüme geçerken: buz ve kızıl ışın.
func buz(bitti: Callable) -> void:
	var c := Vector2(1175, 640)
	_ac([
		{"sure": 3.7, "yazi": "Dokuz bölüm geride. Şantiyenin bu yanı buz tutmuş.", "gir": func() -> void:
			_kur(Bolumler.liste()[9], [c.x, c.y, 0.0], [c.x + 172, c.y, PI / 2.0], 9)
			_w.civatalar = []
			_bak(c, 760, 400),
		"kare": func(k: float, t: float, dt: float) -> void:                 # biri çapa, öteki halatın ucunda buzda döner
			var o := -2.4 + 1.7 * t + 0.12 * t * t
			var u := Vector2.from_angle(o)
			_koy(0, c, o * 0.25, dt)
			_w.arabalar[0]["fren"] = true
			_koy(1, c + u * 178.0, o + PI / 2.0 - 0.5, dt, 80.0)
			_w.gerilim = 0.32 + 0.1 * sin(t * 6.0)
			_bak(c + u * 46.0, lerpf(780, 520, _y(k)), lerpf(420, 330, k), lerpf(-0.1, 0.12, _y(k)))},
		{"sure": 4.1, "yazi": "Kızıl ışın halatı keser. Sönmesini bekleyip birlikte geçin.", "gir": func() -> void:
			_kur(Bolumler.liste()[10], [600, 480, 0.0], [470, 440, 0.0], 10)
			_w.civatalar = []
			_w.t = 4.35                                                      # ışın yarım saniye sonra yanar, 1,9'da söner
			_bak(Vector2(700, 450), 620, 300, 0.03),
		"kare": func(k: float, t: float, dt: float) -> void:                 # ışının önünde dururlar, sönünce ikisi birden geçer
			_w.t += dt
			var x := lerpf(600, 742, _d(t, 0.0, 0.7)) + 250.0 * _d(t, 2.0, 3.7)
			var x1 := lerpf(470, 700, _d(t, 0.1, 1.1)) + 250.0 * _d(t, 2.05, 3.75)
			_koy(0, Vector2(x, 480), 0.0, dt)
			_koy(1, Vector2(x1, 408), 0.0, dt)
			for i in 2:
				_w.arabalar[i]["fren"] = t > 0.6 and t < 2.0
			_bak(Vector2(lerpf(700, 860, _d(t, 1.6, 3.9)), 446), lerpf(620, 480, _y(k)), 280, lerpf(0.03, -0.04, k))},
	], bitti)


func _gece(a0: Array, a1: Array) -> Mesai:
	var m := Mesai.new()
	m.basla(5)
	m._ara_t = 99.0
	for i in 2:
		var q: Array = [a0, a1][i]
		m.arabalar[i]["p"] = Vector2(q[0], q[1])
		m.arabalar[i]["a"] = q[2]
	_w = m
	_goster()
	return m


func _robot(m: Mesai, tur: String, p: Vector2) -> Dictionary:
	var r := m.dogur(tur, p)
	r["dogus"] = 0.0
	return r


## Gece Mesaisi ilk kez açılırken.
func mesai(bitti: Callable) -> void:
	_ac([
		{"sure": 3.8, "yazi": "Gece olunca kaçak robotlar lambaları kemirmeye gelir.", "gir": func() -> void:
			var m := _gece([900, 640, 0.0], [1010, 640, 0.0])
			for i in 7:
				_robot(m, "kova" if i == 3 else "kacak", Vector2(290, 260) + Vector2.from_angle(-0.5 + i * 0.93) * (118.0 + 21.0 * (i % 4)) * Vector2(1.15, 0.9))
			motor = false
			_bak(Vector2(290, 260), 620, 330, -0.05),
		"kare": func(k: float, _t: float, dt: float) -> void:                # robotlar ışığa toplanır, lamba titrer
			for r: Dictionary in (_w as Mesai).robotlar:
				r["kemir_t"] = float(r["kemir_t"]) + dt * 0.25
			_adim(dt, [DUR, DUR])
			_bak(Vector2(290, lerpf(276, 262, k)), lerpf(620, 330, _y(k)), lerpf(330, 200, _y(k)), lerpf(-0.05, 0.05, k))},
		{"sure": 4.0, "yazi": "Halatı gerip üstlerinden süpürün. Lambalar sönmesin!", "gir": func() -> void:
			var m := _gece([376, 690, -PI / 2.0], [534, 690, -PI / 2.0])
			for i in 9:
				_robot(m, "kacak" if i != 4 else "kova", Vector2(404 + (i % 3) * 50, 470 - (i / 3) * 78 + (i % 2) * 18))["hiz"] = 14.0
			_bak(Vector2(455, 600), 560, 300, 0.05),
		"kare": func(k: float, t: float, dt: float) -> void:                 # yan yana hızlanır, aralarındaki halat sırayı biçer
			var a: Array = _w.arabalar
			var yol := 1.0 if (a[0]["p"] as Vector2).y > 215.0 else 0.0
			hiz = lerpf(1.0, 0.45, _d(t, 0.9, 1.2)) + 0.55 * _d(t, 2.3, 2.9)
			var g: Array = []
			for i in 2:
				var hx: float = [370.0, 540.0][i]
				g.append({"gaz": yol, "don": clampf(((hx - (a[i]["p"] as Vector2).x) * 0.006 - (float(a[i]["a"]) + PI / 2.0)) * 3.0, -1.0, 1.0), "fren": yol == 0.0})
			_adim(dt, g)
			_bak(Vector2(455, _orta(_w).y - 50.0), lerpf(560, 430, _d(t, 0.2, 1.8)), 270, lerpf(0.05, -0.04, k))},
	], bitti)


## Son bölüm ilk kez bitince: sonuç kaydedildikten sonra, panelden önce.
func son(bitti: Callable) -> void:
	_ac([
		{"sure": 3.7, "yazi": "On beşinci bayrak da geçildi. Şantiye sizin.", "gir": func() -> void:
			_kur(Bolumler.liste()[14], [2440, 640, 0.0], [2300, 600, 0.0], 14)
			_w.t = 2.0
			_w.kollar = []
			_bak(Vector2(2700, 600), 760, 380, -0.05),
		"kare": func(k: float, t: float, dt: float) -> void:
			var y := _d(t, 0.0, 2.0)
			_koy(0, Vector2(lerpf(2440, 2862, y), lerpf(640, 652, y)), 0.0, dt)
			_koy(1, Vector2(lerpf(2300, 2836, _d(t, 0.1, 2.2)), lerpf(600, 556, y)), 0.0, dt)
			if _an(t, dt, 1.45):
				_ses("bitti")
			for n: float in [1.45, 1.9, 2.4]:
				if _an(t, dt, n):
					ana.sahne.olay({"tur": "bitti", "p": Vector2(2790 + 50.0 * sin(n * 9.0), 590)})
			_bak(Vector2(lerpf(2640, 2830, _d(t, 0.0, 2.2)), 590), lerpf(760, 440, _y(k)), lerpf(380, 240, _y(k)), lerpf(-0.05, 0.03, k))},
		{"sure": 4.2, "yazi": "Halat eskidi ama ikinizi hâlâ bağlıyor.", "gir": func() -> void:
			_kur(_avlu(), [500, 420, 0.0], [430, 520, 0.0])
			for m: ShaderMaterial in [ana.sahne._zemin_mat, ana.sahne._cisim_mat, ana.sahne._dekor_mat]:
				m.set_shader_parameter("ortam", Vector3(1.22, 0.92, 0.70))      # gün doğumu
			motor = true
			_bak(Vector2(480, 470), 320, 180, 0.04),
		"kare": func(k: float, t: float, dt: float) -> void:                 # yan yana, gevşek halatla uzaklaşırlar
			_koy(0, Vector2(500 + 118.0 * t, 420 + 10.0 * sin(t * 1.3)), 0.11 * cos(t * 1.3), dt)
			_koy(1, Vector2(430 + 122.0 * t, 520 - 12.0 * sin(t * 1.1 + 0.6)), -0.11 * cos(t * 1.1 + 0.6), dt)
			_bak(Vector2(480 + 96.0 * t, 468), lerpf(320, 820, _y(k)), lerpf(180, 400, _y(k)), lerpf(0.04, -0.03, k))},
	], bitti, 0.6)


## İlk Gece Mesaisi bitince: üç lamba da söndü.
func karanlik(bitti: Callable) -> void:
	_ac([
		{"sure": 3.7, "yazi": "Üçüncü lamba da söndü. Şantiye robotlara kaldı.", "gir": func() -> void:
			var m := _gece([796, 628, PI + 0.1], [905, 676, PI + 0.1])
			for i in 3:
				m.lambalar[i]["can"] = 0 if i < 2 else 1
			for i in 6:
				_robot(m, "kacak" if i != 2 else "makas", Vector2(620, 570) + Vector2.from_angle(PI * 0.75 + i * 0.75) * 44.0)
			motor = false
			_bak(Vector2(620, 570), 360, 190, 0.04),
		"kare": func(k: float, t: float, dt: float) -> void:                 # son ampul söner, geriye kızıl gözler kalır
			var m: Mesai = _w
			if _an(t, dt, 1.3):
				m.lambalar[2]["can"] = 0
				ana.sahne.olay({"tur": "lamba_sondu", "p": m.lambalar[2]["p"]})
				_ses("sondu")
			m.lambalar[2]["sars"] = 0.3 if t < 1.3 and fmod(t, 0.5) < 0.3 else 0.0
			for i in m.robotlar.size():
				var r: Dictionary = m.robotlar[i]
				var u := ((r["p"] as Vector2) - (m.lambalar[2]["p"] as Vector2)).normalized()
				r["v"] = u.rotated(0.5) * 58.0 if t > 1.9 else u * -6.0
				if t > 1.9:
					r["p"] = (r["p"] as Vector2) + (r["v"] as Vector2) * dt
			_bak(Vector2(620, 566), lerpf(330, 560, _d(t, 1.4, 3.7)), 200, lerpf(0.04, -0.05, k))},
		{"sure": 4.0, "yazi": "Ama farlarınız yanıyor. Lambaları onarıp yine başlayın!", "gir": func() -> void:
			var m := _gece([930, 610, -2.2], [1040, 560, -2.4])
			for i in 3:
				m.lambalar[i]["can"] = 0
			ana.sahne._karanlik = Vector3(0.20, 0.21, 0.36)
			_bak(Vector2(960, 540), 420, 230, -0.04),
		"kare": func(k: float, t: float, dt: float) -> void:                 # farlar sönük lambayı bulur, lamba kırpışıp yanar
			var m: Mesai = _w
			var y := _d(t, 0.2, 2.6)
			_koy(0, Vector2(930, 610).lerp(Vector2(880, 372), y), lerpf(-1.75, -2.0, y), dt)
			_koy(1, Vector2(1040, 560).lerp(Vector2(1002, 366), y), lerpf(-1.75, -1.35, y), dt)
			if _an(t, dt, 2.5):
				m.lambalar[1]["can"] = 10
				m.lambalar[1]["sars"] = 0.6
				ana.sahne.olay({"tur": "tamir", "p": m.lambalar[1]["p"]})
				_ses("kontrol")
			m.lambalar[1]["sars"] = maxf(0.0, float(m.lambalar[1]["sars"]) - dt)
			_bak(Vector2(960, 540).lerp(Vector2(948, 318), _d(t, 0.3, 3.2)), lerpf(420, 520, _y(k)), 260, lerpf(-0.04, 0.03, k))},
	], bitti, 0.6)
