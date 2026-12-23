extends Node2D
## Dünya çizimi: zemin, engeller, halat, arabalar, toz ve iz, olay efektleri. Kamera iki arabayı birlikte tutar.

var dunya: Dunya
var kamera := Camera2D.new()
var zaman := 0.0
var sabit_zoom := 0.0
var yazilar_acik := true
var etiketler: Array = ["1", "2"] # arabaların üstündeki küçük etiket
var _font: Font
var _parca: Array = [] # {p, v, omur, ilk, tur, renk, boy}
var _izler: Array = [] # [p0, p1, yas]
var _son_teker: Array = [[], []]
var _yazilar: Array = [] # {p, metin, renk, omur}
var _dusen: Array = [] # {p, a, i, t}
var _halat_yan := 1.0
var _sarsinti := 0.0
var _lekeler: Array = []
var _dekor: Node2D                 # şantiye kenarındaki malzeme yığınları: arabalar oraya çıkamaz, bir kez çizilir
## Kenney, Top-down Tanks Redux (CC0), bkz. doku/KAYNAK.txt
const KASA_DOKU := preload("res://doku/crateWood.png")
const DEKOR := [preload("res://doku/barrelRust_top.png"), preload("res://doku/barrelRed_top.png"), preload("res://doku/crateMetal.png"), preload("res://doku/sandbagBrown.png"), preload("res://doku/sandbagBeige_open.png"), preload("res://doku/barricadeWood.png"), preload("res://doku/crateWood.png"), preload("res://doku/fenceYellow.png")]
var _toz_t: Array = [0.0, 0.0]
# Gece Mesaisi: karanlık, lamba ve far ışıkları; _ust ışıktan etkilenmeyen üst çizim (göz, halka, yazı).
const Kayit = preload("res://gorunum/kayit.gd")      # tek çizimde toplama
const HUD_PAY := 62.0
var _gece: CanvasModulate
var _isiklar: Array = [] # lambalar, sonra iki far
var _ust := Node2D.new()
var _k: Kayit


func _ready() -> void:
	_font = ThemeDB.fallback_font
	add_child(kamera)
	kamera.enabled = true
	kamera.position_smoothing_enabled = false
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_ust.material = m
	_ust.z_index = 5
	_ust.draw.connect(_ust_ciz)
	add_child(_ust)


func kur(d: Dunya) -> void:
	dunya = d
	_parca = []
	_izler = []
	_yazilar = []
	_dusen = []
	_son_teker = [[], []]
	var r := RandomNumberGenerator.new()
	r.seed = 77 + d.bolum_no * 13
	_lekeler = []
	var b: Array = d.bolum["boyut"]
	for k in 26:
		_lekeler.append([Vector2(r.randf_range(40, b[0] - 40), r.randf_range(40, b[1] - 40)), r.randf_range(18, 60), r.randf_range(0.25, 0.6)])
	_dekor_kur(Vector2(b[0], b[1]), r)
	_gece_kur()
	kamera.position = _hedef()
	kamera.zoom = Vector2.ONE * _zoom()
	queue_redraw()


func _zoom() -> float:
	if sabit_zoom > 0.0:
		return sabit_zoom
	var ekran := get_viewport_rect().size
	if dunya is Mesai:
		return minf(ekran.x / Mesai.ALAN.x, (ekran.y - HUD_PAY) / Mesai.ALAN.y)
	# Küçük pencerede de iki araba ve çevresi okunur kalsın.
	return clampf(ekran.y / 540.0, 1.0, 1.6)


func _hedef() -> Vector2:
	if dunya is Mesai:
		return Mesai.ALAN * 0.5 - Vector2(0, HUD_PAY * 0.5 / _zoom())
	var a: Vector2 = dunya.arabalar[0]["p"]
	var b: Vector2 = dunya.arabalar[1]["p"]
	var v: Vector2 = ((dunya.arabalar[0]["v"] as Vector2) + (dunya.arabalar[1]["v"] as Vector2)) * 0.5
	return (a + b) * 0.5 + v * 0.45


func sars(g: float) -> void:
	_sarsinti = maxf(_sarsinti, g)


func ani_kamera() -> void:
	kamera.position = _hedef()


func guncelle(dt: float) -> void:
	zaman += dt
	if dunya == null:
		return
	var h := _hedef()
	kamera.position = kamera.position.lerp(h, 1.0 - exp(-4.0 * dt))
	kamera.zoom = kamera.zoom.lerp(Vector2.ONE * _zoom(), 1.0 - exp(-3.0 * dt))
	_sarsinti = maxf(0.0, _sarsinti - dt * 18.0)
	kamera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _sarsinti
	for p: Dictionary in _parca:
		p["omur"] -= dt
		p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * dt
		p["v"] = (p["v"] as Vector2) * exp(-3.0 * dt)
	_parca = _parca.filter(func(p: Dictionary) -> bool: return p["omur"] > 0.0)
	for y: Dictionary in _yazilar:
		y["omur"] -= dt
		y["p"] = (y["p"] as Vector2) + Vector2(0, -26) * dt
	_yazilar = _yazilar.filter(func(y: Dictionary) -> bool: return y["omur"] > 0.0)
	for d: Dictionary in _dusen:
		d["t"] += dt
	_dusen = _dusen.filter(func(d: Dictionary) -> bool: return d["t"] < 0.9)
	for iz: Array in _izler:
		iz[2] += dt
	if _izler.size() > 0 and _izler[0][2] > 9.0:
		_izler = _izler.filter(func(iz: Array) -> bool: return iz[2] < 9.0)
	# Teker izi ve toz.
	for i in 2:
		var a: Dictionary = dunya.arabalar[i]
		var ileri := Vector2.from_angle(a["a"])
		var yan := ileri.orthogonal()
		var p: Vector2 = a["p"]
		var teker := [p - ileri * 12.0 + yan * 12.0, p - ileri * 12.0 - yan * 12.0]
		var hiz := (a["v"] as Vector2).length()
		var kayiyor: bool = a["durum"] == "yol" and float(a["kayma"]) > 55.0
		if kayiyor and _son_teker[i].size() == 2:
			for k in 2:
				if (_son_teker[i][k] as Vector2).distance_to(teker[k]) < 30.0:
					_izler.append([_son_teker[i][k], teker[k], 0.0])
			if _izler.size() > 700:
				_izler = _izler.slice(_izler.size() - 700)
		_son_teker[i] = teker if kayiyor else []
		_toz_t[i] -= dt
		if a["durum"] == "yol" and (hiz > 150.0 or kayiyor) and _toz_t[i] <= 0.0:
			_toz_t[i] = 0.05 if kayiyor else 0.09
			_parca_ekle(p - ileri * 20.0 + yan * randf_range(-10, 10), -ileri * 30.0 + yan * randf_range(-20, 20), 0.6, "toz", Renk.TOZ, 7.0 + float(a["kayma"]) * 0.04)
	# Gevşek halatın sarktığı taraf yavaşça arabaların yan hareketini izler.
	var fark: Vector2 = (dunya.arabalar[1]["p"] as Vector2) - (dunya.arabalar[0]["p"] as Vector2)
	var ort_v: Vector2 = ((dunya.arabalar[0]["v"] as Vector2) + (dunya.arabalar[1]["v"] as Vector2)) * 0.5
	var istek := -signf(fark.orthogonal().dot(ort_v)) if ort_v.length() > 30.0 else _halat_yan
	if istek == 0.0:
		istek = _halat_yan
	_halat_yan = move_toward(_halat_yan, istek, dt * 1.5)
	if dunya is Mesai:
		_gece_guncelle(dt)
	queue_redraw()
	_ust.queue_redraw()


func _parca_ekle(p: Vector2, v: Vector2, omur: float, tur: String, renk: Color, boy: float) -> void:
	_parca.append({"p": p, "v": v, "omur": omur, "ilk": omur, "tur": tur, "renk": renk, "boy": boy})
	if _parca.size() > 260:
		_parca.pop_front()


func yazi(p: Vector2, metin: String, renk: Color, omur: float = 1.3) -> void:
	_yazilar.append({"p": p, "metin": metin, "renk": renk, "omur": omur})


## Mantıktan gelen olaylar efektlere dönüşür.
func olay(o: Dictionary) -> void:
	var p: Vector2 = o.get("p", Vector2.ZERO)
	match o["tur"]:
		"koptu":
			sars(10.0)
			for k in 14:
				var y := Vector2.from_angle(randf() * TAU)
				_parca_ekle(p, y * randf_range(80, 260), randf_range(0.5, 0.9), "lif", Renk.HALAT, randf_range(5, 10))
			yazi(p + Vector2(0, -30), "KOPTU!", Renk.GERGIN, 1.0)
		"dustu":
			_dusen.append({"p": p, "a": float(o.get("a", 0.0)), "i": int(o["i"]), "t": 0.0})
			sars(5.0)
		"civata":
			for k in 8:
				_parca_ekle(p, Vector2.from_angle(k * TAU / 8.0) * 120.0, 0.45, "kivilcim", Renk.CIVATA, 4.0)
			yazi(p + Vector2(0, -20), "+1", Renk.CIVATA, 0.9)
		"kontrol":
			yazi(p, "Kontrol noktası", Renk.KONTROL, 1.4)
			for k in 12:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(60, 160), 0.7, "kivilcim", Renk.KONTROL, 5.0)
		"carpti":
			var guc: float = o.get("guc", 150.0)
			sars(minf(6.0, guc / 50.0))
			for k in 5:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(60, 180), 0.3, "kivilcim", Renk.IKAZ, 3.0)
		"kol":
			sars(4.0)
			yazi(p + Vector2(0, -24), "Bonk!", Renk.KOL, 0.8)
		"kasa_dondu":
			yazi(p + Vector2(0, -40), "Kasa geri geldi", Renk.YAZI, 1.4)
			for k in 10:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(40, 120), 0.6, "toz", Renk.TOZ, 10.0)
		"oturdu":
			yazi(p + Vector2(0, -40), "Tık!", Renk.PLAKA_BASILI, 0.9)
		"dolgu":
			sars(5.0)
			for k in 16:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(40, 140), 0.8, "toz", Renk.TOZ, 12.0)
			yazi(p + Vector2(0, -30), "Köprü oldu!", Renk.IYI, 1.3)
		"sarkti":
			var a: Dictionary = dunya.arabalar[int(o["i"])]
			yazi((a["p"] as Vector2) + Vector2(0, -34), "Tut beni!", Renk.YAZI, 1.0)
		"kurtuldu":
			var a2: Dictionary = dunya.arabalar[int(o["i"])]
			yazi((a2["p"] as Vector2) + Vector2(0, -34), "Kurtuldum!", Renk.IYI, 1.0)
		"bicildi":
			var n: Vector2 = o["n"]
			var kombo: int = o["kombo"]
			sars(minf(6.0, 1.5 + kombo * 0.6))
			for k in 9:
				var y2 := n.rotated(randf_range(-0.9, 0.9))
				_parca_ekle(p, y2 * randf_range(120, 380), randf_range(0.35, 0.8), "lif" if k % 2 == 0 else "kivilcim", Renk.ROBOT[o["robot"]] if k % 3 else Renk.LAMBA_ISIK, randf_range(4, 8))
			yazi(p + Vector2(0, -18), "+%d" % int(o["puan"]) + ("  x%d" % kombo if kombo > 1 else ""), Renk.CIVATA if kombo > 2 else Renk.YAZI, 0.9)
		"robot_sarsildi":
			for k in 5:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(60, 180), 0.3, "kivilcim", Renk.IKAZ, 4.0)
		"makas_tuttu":
			yazi(p + Vector2(0, -26), "Kesiyor!", Renk.GERGIN, 1.0)
		"makas_kesti":
			for k in 10:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(80, 260), 0.6, "lif", Renk.HALAT, 7.0)
		"baglandi":
			yazi(p + Vector2(0, -20), "Bağlandı", Renk.IYI, 0.8)
		"kemirdi":
			for k in 3:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(50, 130), 0.3, "kivilcim", Renk.LAMBA_ISIK, 3.0)
		"lamba_sondu":
			sars(9.0)
			yazi(p + Vector2(0, -40), "Lamba söndü!", Renk.KOTU, 1.6)
			for k in 18:
				_parca_ekle(p, Vector2.from_angle(randf() * TAU) * randf_range(80, 300), randf_range(0.4, 0.9), "kivilcim", Renk.LAMBA_ISIK, 5.0)
		"tamir":
			yazi(p + Vector2(0, -26), "Tamir!", Renk.IYI, 1.2)
			for k in 10:
				_parca_ekle(p, Vector2.from_angle(k * TAU / 10.0) * 130.0, 0.5, "kivilcim", Renk.IYI, 4.0)
		"bitti":
			for k in 50:
				var renk: Color = [Renk.ARABA[0], Renk.ARABA[1], Renk.CIVATA, Renk.YAZI][k % 4]
				_parca_ekle(p if p != Vector2.ZERO else kamera.position, Vector2.from_angle(randf() * TAU) * randf_range(100, 420), randf_range(0.8, 1.6), "konfeti", renk, 5.0)


# ---------------------------------------------------------------- çizim

func _draw() -> void:
	if dunya == null:
		return
	_k = Kayit.new(self)
	var b: Dictionary = dunya.bolum
	var boy: Array = b["boyut"]
	var alan := Rect2(0, 0, boy[0], boy[1])
	_k.draw_rect(alan.grow(3000), Renk.DIS)
	_zemin(alan)
	for bz: Array in b.get("buzlar", []):
		_buz(Dunya._rect(bz))
	for c: Array in b.get("cukurlar", []):
		_cukur(Dunya._rect(c))
	for k: Array in b.get("kopruler", []):
		_kopru(Dunya._rect(k), b)
	for bt: Array in b.get("bantlar", []):
		_bant(Dunya._rect(bt[0]), Vector2(bt[1], bt[2]))
	for pl: Dictionary in dunya.plakalar:
		_plaka(pl)
	var ks: Array = b.get("kontroller", [])
	for i in ks.size():
		_kontrol_alani(Dunya._rect(ks[i]), i <= dunya.kontrol)
	if b.has("bitis"):
		_bitis(Dunya._rect(b["bitis"]))
	for iz: Array in _izler:
		_k.draw_line(iz[0], iz[1], Color(Renk.MUREKKEP, 0.28 * (1.0 - iz[2] / 9.0)), 4.0)
	# Dolgu kasaları zeminin parçası olur.
	for k: Dictionary in dunya.kasalar:
		if k.get("dolgu", false):
			_kasa(k["p"], true)
	# Gölgeler önce, sonra yükseltili cisimler.
	for r: Rect2 in dunya.duvarlar():
		_k.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.22))
	for d: Array in b.get("direkler", []):
		_daire(_k, Vector2(d[0], d[1]) + Vector2(5, 7), float(d[2]), Color(0, 0, 0, 0.22))
	for r: Array in b.get("duvarlar", []):
		_duvar(Dunya._rect(r))
	for kp: Dictionary in dunya.kapilar:
		_kapi(kp)
	for d: Array in b.get("direkler", []):
		_direk(Vector2(d[0], d[1]), float(d[2]))
	for c: Dictionary in dunya.civatalar:
		if not c["alindi"]:
			_civata(c["p"])
	for k: Dictionary in dunya.kasalar:
		if not k.get("dolgu", false):
			_kasa(k["p"], false)
			if int(k.get("oturdu", -1)) >= 0:
				var r := Veri.KASA_R + 4.0
				_k.draw_rect(Rect2((k["p"] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0 + Vector2(0, 6)), Renk.PLAKA_BASILI, false, 3.0)
	if dunya is Mesai:
		_mesai_ciz(dunya)
	else:
		_halat()
	for i in 2:
		var a: Dictionary = dunya.arabalar[i]
		var s := 1.0
		var koy := 0.0
		if a["durum"] == "sarkik":
			s = 0.86 + sin(zaman * 18.0) * 0.02
			koy = 0.35
		araba(_k, a["p"], a["a"], i, s, koy, float(a.get("don", 0.0)))
	for k: Dictionary in dunya.kollar:
		_kol(k)
	for l: Array in b.get("lazerler", []):
		_lazer(l)
	if yazilar_acik and not (dunya is Mesai):
		_etiket_ciz(_k)
	for d: Dictionary in _dusen:
		var t: float = d["t"] / 0.9
		_daire(_k, d["p"], 30.0 * (1.0 - t * 0.5), Color(0, 0, 0, 0.35 * (1.0 - t)))
		araba(_k, d["p"], float(d["a"]) + t * 5.0, int(d["i"]), maxf(0.05, 1.0 - t), t * 0.8, 0.0)
	for p: Dictionary in _parca:
		var o: float = p["omur"] / p["ilk"]
		match p["tur"]:
			"toz":
				_daire(_k, p["p"], float(p["boy"]) * (1.6 - o * 0.6), Color(p["renk"], 0.45 * o))
			"lif":
				var u := Vector2.from_angle(float(p["omur"]) * 9.0) * float(p["boy"])
				_k.draw_line((p["p"] as Vector2) - u, (p["p"] as Vector2) + u, Color(p["renk"], o), 3.0)
			"konfeti":
				var u2 := Vector2.from_angle(float(p["omur"]) * 7.0) * 4.0
				_k.draw_line((p["p"] as Vector2) - u2, (p["p"] as Vector2) + u2, Color(p["renk"], minf(1.0, o * 2.0)), 4.0)
			_:
				_daire(_k, p["p"], float(p["boy"]) * o, Color(p["renk"], o))
	if yazilar_acik and not (dunya is Mesai):
		for y: Dictionary in _yazilar:
			var al: float = clampf(float(y["omur"]) * 2.0, 0.0, 1.0)
			_yazi(y["p"], y["metin"], 22, Color(y["renk"], al), true)
	_k.bas(self)


func _etiket_ciz(c) -> void:
	for i in 2:
		var et: String = tr(etiketler[i])
		if et == "":
			continue
		var q: Vector2 = (dunya.arabalar[i]["p"] as Vector2) + Vector2(0, -36)
		var gen := _font.get_string_size(et, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12.0
		var r := Rect2(q - Vector2(gen * 0.5, 11), Vector2(gen, 20))
		c.draw_rect(r, Renk.ARABA[i])
		c.draw_rect(r, Renk.MUREKKEP, false, 2.0)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 9), q + Vector2(5, 9), q + Vector2(0, 15)]), Renk.MUREKKEP)
		c.draw_string(_font, Vector2(r.position.x, q.y + 5), et, HORIZONTAL_ALIGNMENT_CENTER, gen, 16, Renk.MUREKKEP)


func _yazi(p: Vector2, metin: String, boy: int, renk: Color, orta: bool = false, c = null) -> void:
	if c == null:
		c = _k
	metin = tr(metin)
	var gen := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var q := p - Vector2(gen * 0.5 if orta else 0.0, 0)
	c.draw_string_outline(_font, q, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 6, Color(Renk.MUREKKEP, renk.a))
	c.draw_string(_font, q, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)


func _zemin(alan: Rect2) -> void:
	_k.draw_rect(alan, Renk.ZEMIN)
	# Beton plaka derzleri ve lekeler.
	var x := 0.0
	while x <= alan.size.x:
		_k.draw_line(Vector2(x, 0), Vector2(x, alan.size.y), Renk.DERZ, 2.0)
		x += 160.0
	var y := 0.0
	while y <= alan.size.y:
		_k.draw_line(Vector2(0, y), Vector2(alan.size.x, y), Renk.DERZ, 2.0)
		y += 160.0
	for l: Array in _lekeler:
		_daire(_k, l[0], l[1], Color(Renk.LEKE, l[2] * 0.5))


func _duvar(r: Rect2) -> void:
	if minf(r.size.x, r.size.y) >= 90.0:
		# Kalın duvar: beton bordürle çevrili kapalı alan (göz yormasın diye koyu).
		_k.draw_rect(r, Renk.DUVAR_YAN)
		var ic := r.grow(-16)
		_k.draw_rect(ic, Renk.DIS.lightened(0.06))
		var x := ic.position.x + 30.0
		while x < ic.end.x:
			var y := ic.position.y + 30.0
			while y < ic.end.y:
				_daire(_k, Vector2(x, y), 3.0, Renk.DIS.lightened(0.12))
				y += 60.0
			x += 60.0
		_k.draw_rect(Rect2(r.position, Vector2(r.size.x, 10)), Renk.DUVAR_UST)
		_k.draw_rect(ic, Renk.MUREKKEP, false, 2.0)
		_k.draw_rect(r, Renk.MUREKKEP, false, 3.0)
		return
	_k.draw_rect(r, Renk.DUVAR_YAN)
	var ust := Rect2(r.position, Vector2(r.size.x, maxf(4.0, r.size.y - 9.0)))
	_k.draw_rect(ust, Renk.DUVAR_UST)
	_k.draw_rect(r, Renk.MUREKKEP, false, 3.0)
	_k.draw_line(ust.position + Vector2(0, ust.size.y), ust.end, Color(Renk.MUREKKEP, 0.5), 2.0)


func _ikaz_serit(r: Rect2, kalin: float) -> void:
	# Çapraz sarı-siyah şerit (yalnız dikdörtgen içinde, kare kare).
	_k.draw_rect(r, Renk.IKAZ)
	var adim := kalin * 2.0
	var bas := -r.size.y
	while bas < r.size.x:
		var p0 := Vector2(bas, r.size.y)
		var p1 := Vector2(bas + kalin, r.size.y)
		var p2 := Vector2(bas + kalin + r.size.y, 0)
		var p3 := Vector2(bas + r.size.y, 0)
		var poli := PackedVector2Array()
		for q: Vector2 in [p0, p1, p2, p3]:
			poli.append(q)
		var kesik := Geometry2D.intersect_polygons(poli, PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0), r.size, Vector2(0, r.size.y)]))
		for kp: PackedVector2Array in kesik:
			var t := PackedVector2Array()
			for q: Vector2 in kp:
				t.append(q + r.position)
			_k.draw_colored_polygon(t, Renk.MUREKKEP)
		bas += adim


func _cukur(r: Rect2) -> void:
	_k.draw_rect(r.grow(7), Renk.IKAZ)
	_k.draw_rect(r, Renk.CUKUR)
	# Üst kenarda iç duvar yüzü: derinlik hissi.
	_k.draw_rect(Rect2(r.position, Vector2(r.size.x, 18)), Renk.CUKUR_KENAR)
	_k.draw_rect(Rect2(r.position, Vector2(14, r.size.y)), Color(Renk.CUKUR_KENAR, 0.6))
	_k.draw_rect(r.grow(7), Renk.MUREKKEP, false, 3.0)
	_k.draw_rect(r, Renk.MUREKKEP, false, 2.0)


func _kopru(r: Rect2, b: Dictionary) -> void:
	_k.draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.35))
	_k.draw_rect(r, Renk.KOPRU)
	var yatay := r.size.x >= r.size.y
	var adim := 22.0
	if yatay:
		var x := r.position.x + adim
		while x < r.end.x:
			_k.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Renk.KOPRU_KOYU, 2.0)
			x += adim
	else:
		var y := r.position.y + adim
		while y < r.end.y:
			_k.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Renk.KOPRU_KOYU, 2.0)
			y += adim
	_k.draw_rect(r, Renk.MUREKKEP, false, 2.0)


func _bant(r: Rect2, yon: Vector2) -> void:
	_k.draw_rect(r, Renk.BANT)
	var u := yon.normalized()
	var dik := u.orthogonal()
	var kayma := fmod(zaman * Veri.BANT_HIZ, 60.0)
	var uzun := absf(r.size.dot(u))
	var gen := absf(r.size.dot(dik))
	var bas := r.get_center() - u * uzun * 0.5
	var k := -60.0 + kayma
	while k < uzun:
		if k > 8.0 and k < uzun - 8.0:
			var m := bas + u * k
			var kol := minf(gen * 0.32, 40.0)
			_k.draw_polyline(PackedVector2Array([m - u * 14.0 + dik * kol, m, m - u * 14.0 - dik * kol]), Renk.BANT_OK, 6.0)
		k += 60.0
	_k.draw_rect(r, Renk.MUREKKEP, false, 3.0)


func _buz(r: Rect2) -> void:
	_k.draw_rect(r, Renk.BUZ)
	_k.draw_rect(r, Renk.BUZ.darkened(0.18), false, 4.0)
	# Parlak çizgiler ve ince çatlaklar (yerleri sabit).
	for k in int(r.get_area() / 14000.0):
		var p := r.position + Vector2(fposmod(k * 137.0, r.size.x - 70.0) + 10.0, fposmod(k * 89.0, r.size.y - 50.0) + 30.0)
		_k.draw_line(p, p + Vector2(44, -22), Color(Renk.BUZ_CIZGI, 0.8), 3.0)
		_k.draw_line(p + Vector2(16, 6), p + Vector2(42, -7), Color(Renk.BUZ_CIZGI, 0.6), 2.0)


## Lazer: iki uçta kutu. Yanarken kalın ışın; sönükken ince kesikli çizgi, yanmadan önce hızlı kırpışır.
func _lazer(l: Array) -> void:
	var u := Vector2(l[0], l[1])
	var w := Vector2(l[2], l[3])
	var s: Array = dunya.lazer_durum(l)
	if s[0]:
		var ti := 1.0 + 0.2 * sin(zaman * 40.0)
		_k.draw_line(u, w, Color(Renk.LAZER, 0.25), 18.0 * ti)
		_k.draw_line(u, w, Renk.LAZER, 7.0 * ti)
		_k.draw_line(u, w, Color(1, 0.9, 0.88), 2.5)
	else:
		var yakin: bool = float(s[1]) < 0.9
		if not yakin or fmod(zaman, 0.16) < 0.08:
			_k.draw_dashed_line(u, w, Color(Renk.LAZER, 0.85 if yakin else 0.35), 3.0, 12.0)
	for q: Vector2 in [u, w]:
		_k.draw_rect(Rect2(q - Vector2(13, 13), Vector2(26, 26)), Renk.MUREKKEP)
		_k.draw_rect(Rect2(q - Vector2(9, 9), Vector2(18, 18)), Renk.IKAZ)
		_daire(_k, q, 5.0, Renk.LAZER if s[0] else Renk.MUREKKEP)
	# Kalan süre: üst kutunun yanında dolan halka.
	var top := float(l[4]) if s[0] else float(l[5])
	_k.draw_arc(u, 20.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(s[1]) / top, 0.0, 1.0), 24, Renk.LAZER if s[0] else Renk.IYI, 4.0)


func _plaka(pl: Dictionary) -> void:
	var r: Rect2 = pl["r"]
	_k.draw_rect(r, Renk.DUVAR_YAN)
	var ic := r.grow(-10)
	if not pl["basili"]:
		_k.draw_rect(Rect2(ic.position + Vector2(0, 5), ic.size), Renk.PLAKA.darkened(0.35))
	_k.draw_rect(ic, Renk.PLAKA_BASILI if pl["basili"] else Renk.PLAKA)
	_k.draw_rect(r, Renk.MUREKKEP, false, 3.0)
	_k.draw_rect(ic, Renk.MUREKKEP, false, 2.0)


func _kontrol_alani(r: Rect2, gecildi: bool) -> void:
	var renk := Renk.IYI if gecildi else Renk.KONTROL
	_k.draw_rect(r, Color(renk, 0.12))
	var adim := 18.0
	var kenar := [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]
	for k: Array in kenar:
		var a: Vector2 = k[0]
		var b: Vector2 = k[1]
		var n := int(a.distance_to(b) / adim)
		for j in range(0, n, 2):
			_k.draw_line(a.lerp(b, float(j) / n), a.lerp(b, float(j + 1) / n), Color(renk, 0.8), 3.0)
	# Küçük bayrak direği.
	var d := r.position + Vector2(16, 16)
	_k.draw_line(d + Vector2(0, 26), d, Renk.MUREKKEP, 3.0)
	_k.draw_colored_polygon(PackedVector2Array([d, d + Vector2(18, 6), d + Vector2(0, 12)]), renk)


func _bitis(r: Rect2) -> void:
	var kare := 20.0
	var nx := int(ceil(r.size.x / kare))
	var ny := int(ceil(r.size.y / kare))
	for i in nx:
		for j in ny:
			var q := Rect2(r.position + Vector2(i, j) * kare, Vector2(kare, kare)).intersection(r)
			_k.draw_rect(q, Color(Renk.BAYRAK_A, 0.55) if (i + j) % 2 == 0 else Color(Renk.MUREKKEP, 0.55))
	_k.draw_rect(r, Renk.MUREKKEP, false, 3.0)
	var d := r.position + Vector2(r.size.x * 0.5, -6)
	_k.draw_line(d, d + Vector2(0, -44), Renk.MUREKKEP, 4.0)
	var dal := sin(zaman * 5.0) * 3.0
	_k.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -44), d + Vector2(30, -38 + dal), d + Vector2(0, -28)]), Renk.ALTIN)


func _kapi(kp: Dictionary) -> void:
	var r: Rect2 = kp["r"]
	if kp["acik"]:
		# Açık kapı: yerde ince ray.
		_k.draw_rect(r, Color(Renk.MUREKKEP, 0.25))
		_k.draw_rect(r, Color(Renk.IKAZ, 0.6), false, 2.0)
		return
	_k.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.22))
	_ikaz_serit(r, 14.0)
	_k.draw_rect(r, Renk.MUREKKEP, false, 3.0)


func _direk(p: Vector2, r: float) -> void:
	_daire(_k, p, r, Renk.DIREK.darkened(0.3))
	_daire(_k, p + Vector2(0, -4), r, Renk.DIREK)
	_k.draw_arc(p + Vector2(0, -4), r, 0, TAU, 20, Renk.MUREKKEP, 3.0)
	_daire(_k, p + Vector2(0, -4), r * 0.45, Renk.MUREKKEP)


func _civata(p: Vector2) -> void:
	var z := sin(zaman * 4.0 + p.x * 0.01) * 3.0
	var q := p + Vector2(0, z - 4)
	_daire(_k, p + Vector2(3, 6), 10.0, Color(0, 0, 0, 0.25))
	var poli := PackedVector2Array()
	for k in 6:
		poli.append(q + Vector2.from_angle(k * TAU / 6.0 + zaman * 1.5) * 12.0)
	_k.draw_colored_polygon(poli, Renk.CIVATA)
	poli.append(poli[0])
	_k.draw_polyline(poli, Renk.MUREKKEP, 2.5)
	_daire(_k, q, 4.5, Renk.MUREKKEP)


func _kasa(p: Vector2, dolgu: bool) -> void:
	var r := Veri.KASA_R
	var kr := Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0)
	if dolgu:
		_k.draw_rect(kr.grow(5), Renk.KASA_KOYU)
		_k.draw_rect(kr.grow(5), Renk.MUREKKEP, false, 2.0)
		_k.draw_line(kr.position, kr.end, Renk.MUREKKEP, 2.0)
		_k.draw_line(Vector2(kr.end.x, kr.position.y), Vector2(kr.position.x, kr.end.y), Renk.MUREKKEP, 2.0)
		return
	_k.draw_rect(Rect2(kr.position + Vector2(5, 8), kr.size), Color(0, 0, 0, 0.25))
	_k.draw_rect(Rect2(kr.position + Vector2(0, 6), kr.size), Renk.KASA_KOYU)
	_k.draw_texture_rect(KASA_DOKU, kr, false)
	_k.draw_rect(Rect2(kr.position, kr.size + Vector2(0, 6)), Renk.MUREKKEP, false, 3.0)


func _kol(k: Dictionary) -> void:
	var m: Vector2 = k["p"]
	var u := Vector2.from_angle(k["aci"]) * float(k["uzun"])
	_k.draw_line(m - u + Vector2(6, 9), m + u + Vector2(6, 9), Color(0, 0, 0, 0.25), 16.0)
	_k.draw_line(m - u, m + u, Renk.MUREKKEP, 18.0)
	# Kırmızı-beyaz bölmeli kol.
	var n := 8
	for j in n:
		var a := (m - u).lerp(m + u, float(j) / n)
		var b := (m - u).lerp(m + u, float(j + 1) / n)
		_k.draw_line(a, b, Renk.KOL if j % 2 == 0 else Renk.YAZI, 12.0)
	_daire(_k, m, 16.0, Renk.DUVAR_YAN)
	_k.draw_arc(m, 16.0, 0, TAU, 20, Renk.MUREKKEP, 3.0)
	_daire(_k, m, 6.0, Renk.MUREKKEP)


func _halat() -> void:
	var a: Vector2 = dunya.arabalar[0]["p"]
	var b: Vector2 = dunya.arabalar[1]["p"]
	var d := a.distance_to(b)
	var g := dunya.gerilim
	var renk := Renk.HALAT.lerp(Renk.GERGIN, clampf(g * 1.2, 0.0, 1.0))
	var kalin := 5.0 + g * 2.0
	var nokta := PackedVector2Array()
	var dik := (b - a).orthogonal().normalized()
	var sark := sqrt(maxf(0.0, Veri.HALAT_BOY * Veri.HALAT_BOY - d * d)) * 0.42 * _halat_yan
	var titre := 0.0
	if g > 0.55:
		titre = sin(zaman * 70.0) * (g - 0.55) * 7.0
	var n := 18
	for k in n + 1:
		var t := float(k) / n
		var egri := 4.0 * t * (1.0 - t)
		nokta.append(a.lerp(b, t) + dik * (sark * egri + titre * sin(t * PI)))
	var golge := PackedVector2Array()
	for q: Vector2 in nokta:
		golge.append(q + Vector2(3, 5))
	_k.draw_polyline(golge, Color(0, 0, 0, 0.25), kalin)
	_k.draw_polyline(nokta, Renk.MUREKKEP, kalin + 3.0)
	_k.draw_polyline(nokta, renk, kalin)
	# Örgü deseni: kısa koyu çizgiler.
	for k in range(1, n, 2):
		var p0: Vector2 = nokta[k]
		var p1: Vector2 = nokta[k + 1]
		_k.draw_line(p0, p0.lerp(p1, 0.45), renk.darkened(0.3), kalin * 0.5)


## Daire: tek beyaz dokudan boyanır. draw_circle her daire için ayrı çokgen yollar ve web'de kare hızını düşürür;
## aynı dokulu dörtgenler ise tek seferde çizilir.
static var _daire_doku: Texture2D

static func _daire(c, p: Vector2, r: float, renk: Color) -> void:
	if c is Kayit:
		c.daire(p, r, renk)
		return
	if _daire_doku == null:
		var n := 48
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var u := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(n, n) * 0.5)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(n * 0.5 - u, 0.0, 1.0)))
		_daire_doku = ImageTexture.create_from_image(img)
	c.draw_texture_rect(_daire_doku, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, renk)


## Üstten oyuncak çekici. koy: 0..1 karartma (sarkma/düşme). Arayüz de kullanır.
static func araba(c, p: Vector2, aci: float, i: int, s: float = 1.0, koy: float = 0.0, don: float = 0.0) -> void:
	var renk: Color = Renk.ARABA[i].lerp(Renk.MUREKKEP, koy)
	c.draw_set_transform(p + Vector2(4, 6) * s, aci, Vector2(s, s))
	c.draw_rect(Rect2(-22, -14, 44, 28), Color(0, 0, 0, 0.28 * (1.0 - koy)))
	c.draw_set_transform(p, aci, Vector2(s, s))
	# Tekerlekler (öndekiler direksiyonla döner).
	for t: Vector2 in [Vector2(-12, -14), Vector2(-12, 14)]:
		c.draw_rect(Rect2(t - Vector2(6, 4), Vector2(12, 8)), Renk.TEKER)
	var dt := don * 0.45
	for t: Vector2 in [Vector2(12, -14), Vector2(12, 14)]:
		var u := Vector2.from_angle(dt) * 6.0
		c.draw_line(t - u, t + u, Renk.TEKER, 8.0)
	# Gövde ve kasa.
	c.draw_rect(Rect2(-22, -12, 44, 24), Renk.MUREKKEP)
	c.draw_rect(Rect2(-19.5, -9.5, 39, 19), renk)
	c.draw_rect(Rect2(-19.5, -9.5, 17, 19), renk.darkened(0.22))
	for k in 3:
		c.draw_line(Vector2(-17 + k * 5, -7), Vector2(-17 + k * 5, 7), renk.darkened(0.4), 2.0)
	# Kabin ve cam.
	c.draw_rect(Rect2(1, -8, 13, 16), renk.lightened(0.18))
	c.draw_rect(Rect2(9, -7, 5, 14), Renk.CAM.lerp(Renk.MUREKKEP, koy))
	c.draw_rect(Rect2(1, -8, 13, 16), Renk.MUREKKEP, false, 2.0)
	# Farlar ve çekme kancası.
	_daire(c, Vector2(20, -7), 2.5, Renk.IKAZ.lerp(Renk.MUREKKEP, koy))
	_daire(c, Vector2(20, 7), 2.5, Renk.IKAZ.lerp(Renk.MUREKKEP, koy))
	_daire(c, Vector2(-23, 0), 4.0, Renk.MUREKKEP)
	c.draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- Gece Mesaisi

func _dekor_kur(boy: Vector2, r: RandomNumberGenerator) -> void:
	if _dekor != null:
		_dekor.queue_free()
	_dekor = Node2D.new()
	var parca: Array = []           # [doku, yer, açı]
	for kenar in 4:
		var yatay := kenar < 2
		var uzun := boy.x if yatay else boy.y
		var x := r.randf_range(40, 160)
		while x < uzun - 40.0:
			for k in r.randi_range(1, 4):
				var dis := r.randf_range(38, 118)
				var q := Vector2(x + k * 34.0, -dis if kenar == 0 else boy.y + dis) if yatay else Vector2(-dis if kenar == 2 else boy.x + dis, x + k * 34.0)
				var d: Texture2D = DEKOR[r.randi() % DEKOR.size()]
				parca.append([d, q, r.randf_range(-0.35, 0.35) + (0.0 if yatay else PI / 2.0)])
			x += r.randf_range(190, 420)
	_dekor.draw.connect(func() -> void:
		for p: Array in parca:
			var b: Vector2 = (p[0] as Texture2D).get_size() * 0.8
			_dekor.draw_set_transform(p[1] + Vector2(4, 6), p[2])
			_dekor.draw_texture_rect(p[0], Rect2(-b / 2.0, b), false, Color(0, 0, 0, 0.3))
			_dekor.draw_set_transform(p[1], p[2])
			_dekor.draw_texture_rect(p[0], Rect2(-b / 2.0, b), false, Color(0.82, 0.8, 0.8)))
	add_child(_dekor)


func _gece_kur() -> void:
	for l: Sprite2D in _isiklar:
		l.queue_free()
	_isiklar = []
	if _gece != null:
		_gece.queue_free()
		_gece = null
	if not (dunya is Mesai):
		return
	_gece = CanvasModulate.new()
	_gece.color = Renk.GECE
	add_child(_gece)
	for l: Dictionary in (dunya as Mesai).lambalar:
		_isiklar.append(_isik_ekle(l["p"], _yuvarlak_isik(), 3.4, Renk.LAMBA_ISIK))
	for i in 2:
		_isiklar.append(_isik_ekle(Vector2.ZERO, _far_isik(), 2.0, Color(1, 0.95, 0.8)))
	_gece_guncelle(1.0)


## Işık, üste eklenen (additive) yumuşak bir leke: gerçek 2B ışıktan çok daha ucuz, web'de kare hızını düşürmez.
func _isik_ekle(p: Vector2, doku: Texture2D, olcek: float, renk: Color) -> Sprite2D:
	var l := Sprite2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	l.material = m
	l.texture = doku
	l.scale = Vector2.ONE * olcek
	l.modulate = renk
	l.position = p
	add_child(l)
	return l


static func _yuvarlak_isik() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(0, 0, 0, 1))
	g.add_point(0.35, Color(0.5, 0.5, 0.5))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## Far konisi: dokunun ortasından sağa açılır.
static func _far_isik() -> Texture2D:
	var n := 128
	var img := Image.create(n * 2, n * 2, false, Image.FORMAT_RGBA8)
	for y in n * 2:
		for x in n * 2:
			var v := Vector2(x - n, y - n)
			var g := 0.0
			if v.x > 0.0:
				var u := v.length() / n
				g = clampf(1.0 - absf(v.angle()) / 0.5, 0.0, 1.0) * clampf(1.0 - u, 0.0, 1.0) * clampf(v.x / 14.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(g, g, g, 1.0))
	return ImageTexture.create_from_image(img)


func _gece_guncelle(dt: float) -> void:
	var m: Mesai = dunya
	_gece.color = _gece.color.lerp(Renk.GECE_KOYU.lerp(Renk.GECE, m.isik()), 1.0 - exp(-3.0 * dt))
	for i in m.lambalar.size():
		var l: Dictionary = m.lambalar[i]
		var hedef := 0.0 if int(l["can"]) <= 0 else 0.35 + 0.5 * float(l["can"]) / Mesai.LAMBA_CAN
		if float(l["sars"]) > 0.0 and fmod(zaman, 0.12) < 0.06:
			hedef *= 0.4
		_isiklar[i].self_modulate = Color(hedef, hedef, hedef) * 0.6
	for i in 2:
		var a: Dictionary = m.arabalar[i]
		var f: Sprite2D = _isiklar[m.lambalar.size() + i]
		f.rotation = a["a"]
		f.position = (a["p"] as Vector2) + Vector2.from_angle(a["a"]) * 18.0
		f.self_modulate = Color(0.45, 0.45, 0.45)


func _mesai_ciz(m: Mesai) -> void:
	for l: Dictionary in m.lambalar:
		var p: Vector2 = l["p"]
		var yanik := int(l["can"]) > 0
		_daire(_k, p + Vector2(6, 8), Mesai.LAMBA_R, Color(0, 0, 0, 0.25))
		_daire(_k, p, Mesai.LAMBA_R, Renk.DUVAR_YAN)
		_k.draw_arc(p, Mesai.LAMBA_R, 0, TAU, 28, Renk.MUREKKEP, 3.0)
		for k in 4:
			var u := Vector2.from_angle(k * PI / 2.0 + PI / 4.0)
			_k.draw_line(p + u * 12.0, p + u * 21.0, Renk.MUREKKEP, 4.0)
		_daire(_k, p, 13.0, Renk.MUREKKEP)
		if not yanik:
			_daire(_k, p, 10.0, Renk.DIS.lightened(0.15))
	for k: Dictionary in m.kitler:
		if float(k["omur"]) < 3.0 and fmod(zaman, 0.3) < 0.12:
			continue
		var q: Vector2 = k["p"]
		var r := Rect2(q - Vector2(15, 12), Vector2(30, 24))
		_k.draw_rect(Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, 0.25))
		_k.draw_rect(r, Renk.IYI)
		_k.draw_rect(r, Renk.MUREKKEP, false, 3.0)
		_k.draw_rect(Rect2(q - Vector2(9, 3), Vector2(18, 6)), Renk.YAZI)
		_k.draw_rect(Rect2(q - Vector2(3, 9), Vector2(6, 18)), Renk.YAZI)
	if m.halatsiz_t <= 0.0:
		_halat()
	for r: Dictionary in m.robotlar:
		_robot(r)


func _robot(r: Dictionary) -> void:
	var p: Vector2 = r["p"]
	var dogus: float = maxf(0.0, r["dogus"])
	var s := (1.0 - dogus / Mesai.DOGUS_SURE) if dogus > 0.0 else 1.0
	var b := float(r["r"]) * maxf(0.15, s)
	var v: Vector2 = r["v"]
	var renk: Color = Renk.ROBOT[r["tur"]]
	var adim := sin(zaman * 14.0 + p.x * 0.1) * 3.0 * clampf(v.length() / 40.0, 0.0, 1.0)
	_daire(_k, p + Vector2(4, 6), b, Color(0, 0, 0, 0.25))
	var yan := Vector2.from_angle(v.angle()).orthogonal() if v.length() > 5.0 else Vector2.RIGHT
	for k: float in [-1.0, 1.0]:
		var ayak := p + yan * k * b * 0.85 + yan.orthogonal() * adim * k
		_daire(_k, ayak, b * 0.34, Renk.MUREKKEP)
	match r["tur"]:
		"kova":
			var kr := Rect2(p - Vector2(b, b) * 0.9, Vector2(b, b) * 1.8)
			_k.draw_rect(kr.grow(3), Renk.MUREKKEP)
			_k.draw_rect(kr, renk if int(r["can"]) > 1 else renk.darkened(0.25))
			_k.draw_rect(kr.grow(-5), renk.lightened(0.2), false, 3.0)
			if int(r["can"]) == 1:
				_k.draw_polyline(PackedVector2Array([kr.position + Vector2(4, 2), p + Vector2(-2, -2), p + Vector2(5, 4), kr.end - Vector2(3, 6)]), Renk.MUREKKEP, 2.5)
		"makas":
			var u := Vector2.from_angle(v.angle()) if float(r["kes_t"]) <= 0.0 else yan
			var ac := 0.25 + 0.35 * absf(sin(zaman * (22.0 if float(r["kes_t"]) > 0.0 else 8.0)))
			for k: float in [-1.0, 1.0]:
				_k.draw_line(p, p + u.rotated(ac * k) * b * 2.1, Renk.MUREKKEP, 7.0)
				_k.draw_line(p, p + u.rotated(ac * k) * b * 2.0, Renk.BAYRAK_A, 4.0)
			_daire(_k, p, b + 2.5, Renk.MUREKKEP)
			_daire(_k, p, b, renk)
		_:
			_daire(_k, p, b + 2.5, Renk.MUREKKEP)
			_daire(_k, p, b, renk)
			_k.draw_line(p + Vector2(0, -b), p + Vector2(0, -b - 7), Renk.MUREKKEP, 3.0)


## Karanlıktan etkilenmeyenler: ampul, can halkası, robot gözleri, doğuş uyarısı, kesme halkası, yazılar.
func _ust_ciz() -> void:
	if not (dunya is Mesai):
		return
	var u := Kayit.new(_ust)
	var m: Mesai = dunya
	for l: Dictionary in m.lambalar:
		var p: Vector2 = l["p"]
		var oran := float(l["can"]) / Mesai.LAMBA_CAN
		if oran > 0.0:
			_daire(u, p, 10.0, Renk.LAMBA_ISIK)
			_daire(u, p, 5.0, Color.WHITE)
		u.draw_arc(p, 33.0, 0, TAU, 32, Color(Renk.MUREKKEP, 0.7), 7.0)
		var renk := Renk.KOTU.lerp(Renk.IYI, clampf(oran * 1.4 - 0.3, 0.0, 1.0))
		if float(l["sars"]) > 0.2:
			renk = Color.WHITE
		u.draw_arc(p, 33.0, -PI / 2.0, -PI / 2.0 + TAU * oran, 32, renk, 5.0)
	for r: Dictionary in m.robotlar:
		var p: Vector2 = r["p"]
		if float(r["dogus"]) > 0.0:
			u.draw_arc(p, 30.0 * float(r["dogus"]) / Mesai.DOGUS_SURE + 6.0, 0, TAU, 20, Color(Renk.ROBOT_GOZ, 0.8), 3.0)
			continue
		var v: Vector2 = r["v"]
		var bak := v.normalized() * 3.0
		var ara := float(r["r"]) * 0.38
		for k: float in [-1.0, 1.0]:
			_daire(u, p + bak + Vector2(ara * k, -1), 3.2, Renk.ROBOT_GOZ)
		if float(r["kes_t"]) > 0.0:
			u.draw_arc(p, 24.0, -PI / 2.0, -PI / 2.0 + TAU * float(r["kes_t"]) / Mesai.KESME_SURE, 24, Renk.GERGIN, 5.0)
	if yazilar_acik:
		_etiket_ciz(u)
		for y: Dictionary in _yazilar:
			_yazi(y["p"], y["metin"], 24, Color(y["renk"], clampf(float(y["omur"]) * 2.0, 0.0, 1.0)), true, u)
	u.bas(_ust)