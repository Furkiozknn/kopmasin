extends Node2D
## Dünya çizimi: zemin, engeller, halat, arabalar, toz ve iz, olay efektleri. Kamera iki arabayı birlikte tutar.

var dunya: Dunya
var kamera := Camera2D.new()
var zaman := 0.0
var sabit_zoom := 0.0
var yazilar_acik := true
var etiketler: Array = ["1", "2"] # arabaların üstündeki küçük etiket
var cekim := {} # ara sahne kamerası {m, gen, yuk, aci, halatsiz}; boşsa oyunun kendi kamerası
var _font: Font
var _parca: Array = [] # {p, v, omur, ilk, tur, renk, boy}
var _izler: Array = [] # [p0, p1, yas]
var _son_teker: Array = [[], []]
var _yazilar: Array = [] # {p, metin, renk, omur}
var _dusen: Array = [] # {p, a, i, t}
var _halat_yan := 1.0
var _sarsinti := 0.0
## Kenney, Top-down Tanks Redux (CC0), bkz. doku/KAYNAK.txt
const DEKOR := [preload("res://doku/barrelRust_top.png"), preload("res://doku/barrelRed_top.png"), preload("res://doku/crateMetal.png"), preload("res://doku/sandbagBrown.png"), preload("res://doku/sandbagBeige_open.png"), preload("res://doku/barricadeWood.png"), preload("res://doku/crateWood.png"), preload("res://doku/fenceYellow.png")]
const Parca := preload("res://gorunum/parca.gd")
const Orgu := preload("res://gorunum/orgu.gd")
# Katmanlar alttan üste: sabit zemin, alçak hareketliler (iz, plaka, bant), sabit duvar, malzeme yığınları, cisimler, yazı.
var _zemin_ag := MeshInstance2D.new()
var _alcak := Node2D.new()
var _duvar_ag := MeshInstance2D.new()
var _dekor := Node2D.new()
var _cisim := Node2D.new()
var _etiket: Array = []
var _zemin_mat := ShaderMaterial.new()
var _cisim_mat := ShaderMaterial.new()
var _dekor_mat := ShaderMaterial.new()
var _yigin: Array = []             # [doku ya da parça adı, yer, açı]
var _kapi_ag: Array = []
var _kontrol_ag: Array = []        # [önce, geçildi]
var _gorus := Rect2()
static var _halka_ag := {}
var _toz_t: Array = [0.0, 0.0]
# Gece Mesaisi: karanlık, lamba ve far ışıkları; _ust ışıktan etkilenmeyen üst çizim (göz, halka, yazı).
const Kayit = preload("res://gorunum/kayit.gd")      # tek çizimde toplama
const HUD_PAY := 62.0
var gorunus := {}                                    # marketten takılanlar: halat, sus, duman -> ürün
var _karanlik := Vector3.ONE
var _lamba_guc := PackedFloat32Array([0.0, 0.0, 0.0])
var _ust := Node2D.new()


func _ready() -> void:
	_font = ThemeDB.fallback_font
	add_child(kamera)
	kamera.enabled = true
	kamera.position_smoothing_enabled = false
	_zemin_mat.shader = preload("res://gorunum/zemin.gdshader")
	_zemin_mat.set_shader_parameter("doku", preload("res://doku/zemin.png"))
	_cisim_mat.shader = preload("res://gorunum/cisim.gdshader")
	_cisim_mat.set_shader_parameter("yonler", Parca.YONLER)
	_dekor_mat.shader = _cisim_mat.shader
	var duz := Image.create(1, 1, false, Image.FORMAT_RGB8)
	duz.fill(Color(0.5, 0.5, 0.0))
	_dekor_mat.set_shader_parameter("yonler", ImageTexture.create_from_image(duz))
	_zemin_ag.material = _zemin_mat
	_duvar_ag.material = _zemin_mat
	for n: Array in [[_alcak, _cisim_mat, _alcak_ciz], [_dekor, _dekor_mat, _dekor_ciz], [_cisim, _cisim_mat, _cisim_ciz], [_ust, null, _ust_ciz]]:
		(n[0] as Node2D).material = n[1]
		(n[0] as Node2D).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		(n[0] as Node2D).draw.connect(n[2])
	for n: Node2D in [_zemin_ag, _alcak, _duvar_ag, _dekor, _cisim, _ust]:
		add_child(n)
	for i in 2:
		var e := Node2D.new()
		e.draw.connect(_etiket_ciz.bind(e, i))
		_ust.add_child(e)
		_etiket.append(e)


func kur(d: Dunya) -> void:
	dunya = d
	_parca = []
	_izler = []
	for y: Dictionary in _yazilar:
		(y["n"] as Node2D).queue_free()
	_yazilar = []
	_dusen = []
	_son_teker = [[], []]
	var r := RandomNumberGenerator.new()
	r.seed = 77 + d.bolum_no * 13
	_sabit_kur(r)
	_isik_kur()
	kamera.position = _hedef()
	kamera.zoom = Vector2.ONE * _zoom()
	kamera.rotation = 0.0
	_ciz_iste()
	for e: Node2D in _etiket:
		e.queue_redraw()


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


## Bitiş ekranın dışındaysa ekranın ortasından ona doğru yön, görünüyorsa ya da bitiş yoksa sıfır.
func bitis_yonu() -> Vector2:
	if dunya == null or not dunya.bolum.has("bitis"):
		return Vector2.ZERO
	var r := Dunya._rect(dunya.bolum["bitis"])
	var gz := get_viewport_rect().size / kamera.zoom
	if Rect2(kamera.position - gz * 0.5, gz).grow(-50.0).intersects(r):
		return Vector2.ZERO
	return r.get_center() - kamera.position


func sars(g: float) -> void:
	_sarsinti = maxf(_sarsinti, g)


func ani_kamera() -> void:
	kamera.position = _hedef()


func guncelle(dt: float) -> void:
	zaman += dt
	if dunya == null:
		return
	kamera.ignore_rotation = cekim.is_empty()
	if cekim.is_empty():
		kamera.position = kamera.position.lerp(_hedef(), 1.0 - exp(-4.0 * dt))
		kamera.zoom = kamera.zoom.lerp(Vector2.ONE * _zoom(), 1.0 - exp(-3.0 * dt))
	else:
		var ekran := get_viewport_rect().size
		var z := minf(ekran.x / float(cekim["gen"]), ekran.y * 0.62 / float(cekim["yuk"]))
		kamera.zoom = Vector2.ONE * z
		kamera.rotation = cekim["aci"]
		kamera.position = (cekim["m"] as Vector2) + Vector2(0, ekran.y * 0.06 / z)      # yazı özneyi örtmesin
	_sarsinti = maxf(0.0, _sarsinti - dt * 18.0)
	kamera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _sarsinti
	for p: Dictionary in _parca:
		p["omur"] -= dt
		p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * dt
		p["v"] = (p["v"] as Vector2) * exp(-3.0 * dt)
	_parca = _parca.filter(func(p: Dictionary) -> bool: return p["omur"] > 0.0)
	for y: Dictionary in _yazilar:
		y["omur"] -= dt
		var n: Node2D = y["n"]
		n.position += Vector2(0, -26) * dt
		n.modulate.a = clampf(float(y["omur"]) * 2.0, 0.0, 1.0)
		n.scale = Vector2.ONE * (1.0 + 0.35 * clampf(1.0 - (float(y["ilk"]) - float(y["omur"])) * 7.0, 0.0, 1.0))
		n.visible = yazilar_acik
		if y["omur"] <= 0.0:
			n.queue_free()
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
		if kayiyor and _son_teker[i].size() == 2 and (_son_teker[i][0] as Vector2).distance_to(teker[0]) < 8.0:
			teker = _son_teker[i]              # kısa parçaları birleştir: az çizim
		elif kayiyor and _son_teker[i].size() == 2:
			for k in 2:
				if (_son_teker[i][k] as Vector2).distance_to(teker[k]) < 40.0:
					_izler.append([_son_teker[i][k], teker[k], 0.0])
			if _izler.size() > 240:
				_izler = _izler.slice(_izler.size() - 240)
		_son_teker[i] = teker if kayiyor else []
		_toz_t[i] -= dt
		if a["durum"] == "yol" and (hiz > 150.0 or kayiyor) and _toz_t[i] <= 0.0:
			_toz_t[i] = 0.05 if kayiyor else 0.09
			_parca_ekle(p - ileri * 20.0 + yan * randf_range(-10, 10), -ileri * 30.0 + yan * randf_range(-20, 20), 0.6, "toz", _duman_renk(), 7.0 + float(a["kayma"]) * 0.04)
	# Gevşek halatın sarktığı taraf yavaşça arabaların yan hareketini izler.
	var fark: Vector2 = (dunya.arabalar[1]["p"] as Vector2) - (dunya.arabalar[0]["p"] as Vector2)
	var ort_v: Vector2 = ((dunya.arabalar[0]["v"] as Vector2) + (dunya.arabalar[1]["v"] as Vector2)) * 0.5
	var istek := -signf(fark.orthogonal().dot(ort_v)) if ort_v.length() > 30.0 else _halat_yan
	if istek == 0.0:
		istek = _halat_yan
	_halat_yan = move_toward(_halat_yan, istek, dt * 1.5)
	if dunya is Mesai:
		_gece_guncelle(dt)
	for i in 2:
		var e: Node2D = _etiket[i]
		e.position = (dunya.arabalar[i]["p"] as Vector2) + Vector2(0, -38)
		e.visible = yazilar_acik
		if e.get_meta("ad", "") != tr(etiketler[i]):
			e.queue_redraw()
	_ciz_iste()


func _duman_renk() -> Color:
	match gorunus.get("duman", ""):
		"duman_pembe":
			return Color(1.0, 0.24, 0.58)
		"duman_renkli":
			return Color.from_hsv(fposmod(zaman * 0.45, 1.0), 0.85, 1.0)
	return Renk.TOZ


func _ciz_iste() -> void:
	var gz := get_viewport_rect().size / kamera.zoom
	_gorus = Rect2(kamera.position + kamera.offset - gz * 0.5, gz).grow(60.0 + absf(kamera.rotation) * maxf(gz.x, gz.y))
	_alcak.queue_redraw()
	_cisim.queue_redraw()
	_ust.queue_redraw()


func _parca_ekle(p: Vector2, v: Vector2, omur: float, tur: String, renk: Color, boy: float) -> void:
	_parca.append({"p": p, "v": v, "omur": omur, "ilk": omur, "tur": tur, "renk": renk, "boy": boy})
	if _parca.size() > 260:
		_parca.pop_front()


func yazi(p: Vector2, metin: String, renk: Color, omur: float = 1.3) -> void:
	var n := Node2D.new()
	n.position = p
	n.draw.connect(func() -> void:
		var m := tr(metin)
		var q := Vector2(-_font.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x * 0.5, 0)
		n.draw_string_outline(_font, q, m, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 7, Renk.MUREKKEP)
		n.draw_string(_font, q, m, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, renk))
	_ust.add_child(n)
	_yazilar.append({"n": n, "omur": omur, "ilk": omur})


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
		"harcandi":
			yazi(p + Vector2(0, -30), {"yedek": "Yedek halat!", "emniyet": "Kanca tuttu!", "kit": "Yedek ampul!"}[o["ad"]], Renk.IYI, 1.4)
			for k in 12:
				_parca_ekle(p, Vector2.from_angle(k * TAU / 12.0) * 150.0, 0.5, "kivilcim", Renk.IYI, 5.0)
		"sok":
			sars(3.0)
			for k in 16:
				_parca_ekle(p + Vector2.from_angle(k * TAU / 16.0) * 26.0, Vector2.from_angle(k * TAU / 16.0) * 330.0, 0.35, "kivilcim", Color(0.6, 0.85, 1.0), 5.0)
		"bitti":
			for k in 50:
				var renk: Color = [Renk.ARABA[0], Renk.ARABA[1], Renk.CIVATA, Renk.YAZI][k % 4]
				_parca_ekle(p if p != Vector2.ZERO else kamera.position, Vector2.from_angle(randf() * TAU) * randf_range(100, 420), randf_range(0.8, 1.6), "konfeti", renk, 5.0)


# ---------------------------------------------------------------- sabit saha (bölüm başında bir kez kurulur)

func _sabit_kur(r: RandomNumberGenerator) -> void:
	var b: Dictionary = dunya.bolum
	var alan := Rect2(0, 0, b["boyut"][0], b["boyut"][1])
	var z := Orgu.new()
	_zemin(z, alan, r)
	for bz: Array in b.get("buzlar", []):
		_buz(z, Dunya._rect(bz))
	for c: Array in b.get("cukurlar", []):
		_ikaz_serit(z, Dunya._rect(c).grow(9))
	for c: Array in b.get("cukurlar", []):
		_cukur(z, Dunya._rect(c))
	for k: Array in b.get("kopruler", []):
		z.malzeme(Orgu.DUZ)
		z.golge(Rect2(Dunya._rect(k).position + Vector2(4, 14), Dunya._rect(k).size), 26.0, Color(0, 0, 0, 0.55))
	for k: Array in b.get("kopruler", []):
		_kopru(z, Dunya._rect(k))
	for bt: Array in b.get("bantlar", []):
		_bant_yatak(z, Dunya._rect(bt[0]), Vector2(bt[1], bt[2]))
	if b.has("bitis"):
		_bitis_zemin(z, Dunya._rect(b["bitis"]))
	_zemin_ag.mesh = z.ag()
	# Duvarlar: önce bütün yumuşak gölgeler, sonra gövdeler.
	var y := Orgu.new()
	var duvarlar: Array = b.get("duvarlar", []).map(func(q: Array) -> Rect2: return Dunya._rect(q))
	y.malzeme(Orgu.DUZ)
	for q: Rect2 in duvarlar:
		y.golge(Rect2(q.position + Vector2(9, 13), q.size), 22.0, Color(0.05, 0.04, 0.09, 0.42))
	for d: Array in b.get("direkler", []):
		y.golge(Rect2(Vector2(d[0], d[1]) + Vector2(10, 14) - Vector2.ONE * float(d[2]), Vector2.ONE * float(d[2]) * 2.0), 20.0, Color(0.05, 0.04, 0.09, 0.42))
	for q: Rect2 in duvarlar:
		_duvar(y, q)
	_duvar_ag.mesh = y.ag()
	_yigin_kur(alan.size, duvarlar, r)
	_dekor.queue_redraw()
	_kapi_ag = []
	for kp: Dictionary in dunya.kapilar:
		var o := Kayit.new()
		var kr: Rect2 = kp["r"]
		_ikaz_serit(o, kr, 15.0)
		var uzun := kr.size.y > kr.size.x
		var ince := Rect2(kr.position, Vector2(kr.size.x * 0.34, kr.size.y) if uzun else Vector2(kr.size.x, kr.size.y * 0.34))
		o.draw_rect(ince, Color(1, 1, 1, 0.22))
		o.draw_rect(Rect2(kr.end - ince.size, ince.size), Color(0, 0, 0, 0.24))
		o.draw_rect(kr, Renk.MUREKKEP, false, 3.0)
		_kapi_ag.append(o.ag())
	_kontrol_ag = []
	for k: Array in b.get("kontroller", []):
		var ciz: Array = []
		for renk: Color in [Renk.KONTROL, Renk.IYI]:
			var o := Kayit.new()
			_kontrol_alani(o, Dunya._rect(k), renk)
			ciz.append(o.ag())
		_kontrol_ag.append(ciz)


func _zemin(z: Orgu, alan: Rect2, r: RandomNumberGenerator) -> void:
	z.malzeme(Orgu.MOLOZ)
	# Yalnız alanın dışına: betonun altına da boyamak tablette kare hızını düşürüyordu.
	z.draw_rect(Rect2(-620, -620, alan.size.x + 1240, 620), Renk.TOPRAK)
	z.draw_rect(Rect2(-620, alan.end.y, alan.size.x + 1240, 620), Renk.TOPRAK)
	z.draw_rect(Rect2(-620, 0, 620, alan.size.y), Renk.TOPRAK)
	z.draw_rect(Rect2(alan.end.x, 0, 620, alan.size.y), Renk.TOPRAK)
	z.malzeme(Orgu.DUZ)
	# Dışarısı uzaklaştıkça kararır.
	var kara := Color(Renk.DIS.darkened(0.35), 0.86)
	var acik := Color(kara, 0.0)
	z.gecis(Rect2(-620, -620, alan.size.x + 1240, 560), kara, acik)
	z.gecis(Rect2(-620, alan.end.y + 60, alan.size.x + 1240, 560), acik, kara)
	z.gecis(Rect2(-620, -620, 560, alan.size.y + 1240), kara, acik, true)
	z.gecis(Rect2(alan.end.x + 60, -620, 560, alan.size.y + 1240), acik, kara, true)
	z.gecis(Rect2(6, alan.end.y, alan.size.x, 34), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0))
	z.gecis(Rect2(alan.end.x, 10, 26, alan.size.y), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), true)
	# Beton levhalar: her biri biraz farklı tonda, kenarı pahlı.
	z.malzeme(Orgu.BETON)
	var bx := 0
	while bx * 160 < alan.size.x:
		var by := 0
		while by * 160 < alan.size.y:
			var q := Rect2(bx * 160, by * 160, 160, 160).intersection(alan)
			var ton := r.randf_range(-0.055, 0.055)
			z.draw_rect(q, Renk.ZEMIN.lightened(ton) if ton > 0.0 else Renk.ZEMIN.darkened(-ton))
			by += 1
		bx += 1
	z.malzeme(Orgu.DUZ)
	for i in range(1, int(ceil(alan.size.x / 160.0))):
		z.draw_line(Vector2(i * 160, 0), Vector2(i * 160, alan.size.y), Color(0.2, 0.17, 0.17, 0.62), 2.6)
		z.draw_line(Vector2(i * 160 + 2.2, 0), Vector2(i * 160 + 2.2, alan.size.y), Color(1, 0.96, 0.88, 0.20), 1.4)
	for i in range(1, int(ceil(alan.size.y / 160.0))):
		z.draw_line(Vector2(0, i * 160), Vector2(alan.size.x, i * 160), Color(0.2, 0.17, 0.17, 0.62), 2.6)
		z.draw_line(Vector2(0, i * 160 + 2.2), Vector2(alan.size.x, i * 160 + 2.2), Color(1, 0.96, 0.88, 0.20), 1.4)
	# Yağ, ıslaklık, açık toz lekeleri ve eski teker izleri.
	for k in int(alan.get_area() / 95000.0):
		var p := Vector2(r.randf_range(60, alan.size.x - 60), r.randf_range(60, alan.size.y - 60))
		var renk := Color(0.13, 0.11, 0.13, 0.30) if k % 3 == 0 else (Color(0.93, 0.86, 0.74, 0.22) if k % 3 == 1 else Color(0.3, 0.27, 0.27, 0.24))
		var yc := r.randf_range(34, 120)
		for j in 3:
			z.leke(p + Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.4, 0.4)) * yc, yc * r.randf_range(0.5, 1.0), renk)
	for k in int(alan.get_area() / 330000.0) + 1:
		var m := Vector2(r.randf_range(100, alan.size.x - 100), r.randf_range(100, alan.size.y - 100))
		var yc := r.randf_range(140, 420)
		var a0 := r.randf_range(0, TAU)
		for j in 2:
			z.draw_arc(m, yc + j * 24.0, a0, a0 + r.randf_range(0.6, 1.4), 22, Color(0.12, 0.1, 0.12, 0.13), 6.0)


func _buz(z: Orgu, r: Rect2) -> void:
	z.malzeme(Orgu.DUZ)
	z.golge(r.grow(10), 24.0, Color(0.85, 0.95, 1.0, 0.5))
	z.malzeme(Orgu.BETON)
	z.gecis(r, Renk.BUZ.lightened(0.18), Renk.BUZ.darkened(0.08))
	z.malzeme(Orgu.DUZ)
	# Derin mavi lekeler, kar birikintileri, parlak yansıma ve çatlaklar (yerleri sabit).
	for k in int(r.get_area() / 9000.0):
		var p := r.position + Vector2(fposmod(k * 173.0, r.size.x - 60.0) + 30.0, fposmod(k * 97.0, r.size.y - 60.0) + 30.0)
		z.leke(p, 30.0 + fposmod(k * 31.0, 34.0), Color(0.36, 0.62, 0.86, 0.34) if k % 2 == 0 else Color(1, 1, 1, 0.36))
	for k in int(r.get_area() / 15000.0):
		var p := r.position + Vector2(fposmod(k * 137.0, maxf(20.0, r.size.x - 90.0)) + 14.0, fposmod(k * 89.0, r.size.y - 60.0) + 34.0)
		z.draw_line(p, p + Vector2(52, -26), Color(1, 1, 1, 0.75), 4.0)
		z.draw_line(p + Vector2(18, 7), p + Vector2(48, -8), Color(1, 1, 1, 0.5), 2.0)
		var c := PackedVector2Array([p + Vector2(8, 26), p + Vector2(26, 34), p + Vector2(38, 29), p + Vector2(60, 42)])
		z.draw_polyline(c, Color(0.42, 0.62, 0.8, 0.6), 1.6)
		z.draw_line(c[1], c[1] + Vector2(-4, 18), Color(0.42, 0.62, 0.8, 0.5), 1.3)
	var i := 0.0
	while i < 1.0:
		for kenar in 4:
			var a: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][kenar]
			var b: Vector2 = [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][kenar]
			z.leke(a.lerp(b, i), 13.0 + 9.0 * absf(sin(i * 37.0 + kenar)), Color(1, 1, 1, 0.55))
		i += 0.045


func _ikaz_serit(z: Kayit, r: Rect2, kalin: float = 13.0) -> void:
	# Çapraz sarı-siyah şerit, dikdörtgenin içinde kalır.
	z.draw_rect(r, Renk.IKAZ)
	var adim := kalin * 2.0
	var bas := -r.size.y
	while bas < r.size.x:
		# Şeridin üst ve alt kenarı kırpılarak dörtgene indirilir.
		var poli := PackedVector2Array([Vector2(bas, r.size.y), Vector2(bas + kalin, r.size.y), Vector2(bas + kalin + r.size.y, 0), Vector2(bas + r.size.y, 0)])
		for kp: PackedVector2Array in Geometry2D.intersect_polygons(poli, PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0), r.size, Vector2(0, r.size.y)])):
			z.draw_colored_polygon(Transform2D(0.0, r.position) * kp, Renk.MUREKKEP)
		bas += adim


func _cukur(z: Orgu, r: Rect2) -> void:
	z.malzeme(Orgu.DUZ)
	z.draw_rect(r.grow(9), Color(0, 0, 0, 0.35), false, 1.6)
	z.draw_rect(r, Renk.CUKUR.darkened(0.45))
	# Uzak ve sol yüz görünür: kazılmış toprak, derine indikçe kararır.
	var h := minf(74.0, r.size.y * 0.42)
	var g := minf(30.0, r.size.x * 0.3)
	var ust := Color(0.80, 0.60, 0.44)
	var dip := Color(0.05, 0.035, 0.06)
	z.malzeme(Orgu.MOLOZ)
	z.gecis(Rect2(r.position + Vector2(g, h), r.size - Vector2(g, h)), Color(0.13, 0.10, 0.12), Color(0.045, 0.035, 0.06))
	z.dort([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y + h), r.position + Vector2(g, h)], [ust, ust, dip, dip])
	var gol := Color(0.42, 0.31, 0.27)
	z.dort([r.position, r.position + Vector2(g, h), Vector2(r.position.x + g, r.end.y), Vector2(r.position.x, r.end.y)], [gol, dip, dip, gol])
	z.malzeme(Orgu.BETON)
	z.draw_rect(Rect2(r.position, Vector2(r.size.x, 13)), Color(0.52, 0.49, 0.46))
	z.dort([r.position, r.position + Vector2(7, 13), Vector2(r.position.x + 7, r.end.y), Vector2(r.position.x, r.end.y)], [Color(0.32, 0.30, 0.30), Color(0.26, 0.24, 0.25), Color(0.26, 0.24, 0.25), Color(0.32, 0.30, 0.30)])
	z.malzeme(Orgu.DUZ)
	z.gecis(Rect2(r.position + Vector2(0, 13), Vector2(r.size.x, 9)), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0))
	z.gecis(Rect2(Vector2(r.position.x, r.end.y - 5), Vector2(r.size.x, 5)), Color(1, 1, 1, 0.0), Color(1, 0.95, 0.85, 0.16))
	z.draw_rect(r, Renk.MUREKKEP, false, 2.6)


func _kopru(z: Orgu, r: Rect2) -> void:
	var yatay := r.size.x >= r.size.y
	z.malzeme(Orgu.DUZ)
	z.draw_rect(r.grow(1.5), Renk.MUREKKEP)
	z.malzeme(Orgu.AHSAP, yatay)
	var n := int(round((r.size.x if yatay else r.size.y) / 23.0))
	var adim := (r.size.x if yatay else r.size.y) / n
	for i in n:
		var t := Renk.KOPRU.lerp(Renk.KOPRU_KOYU, 0.38 * absf(sin(i * 12.9 + r.position.x)))
		z.draw_rect(Rect2(r.position + (Vector2(i * adim + 1.2, 0) if yatay else Vector2(0, i * adim + 1.2)), Vector2(adim - 2.4, r.size.y) if yatay else Vector2(r.size.x, adim - 2.4)), t)
	z.malzeme(Orgu.DUZ)
	for i in n:
		var p := r.position + (Vector2(i * adim + 1.2, 0) if yatay else Vector2(0, i * adim + 1.2))
		z.draw_line(p, p + (Vector2(0, r.size.y) if yatay else Vector2(r.size.x, 0)), Color(1, 0.9, 0.7, 0.35), 1.5)
		for u: float in [14.0, (r.size.y if yatay else r.size.x) - 14.0]:
			z.draw_circle(p + (Vector2(adim * 0.5, u) if yatay else Vector2(u, adim * 0.5)), 2.1, Color(0.2, 0.15, 0.13))
	# Yan kirişler.
	z.malzeme(Orgu.AHSAP, not yatay)
	for u: float in [0.0, 1.0]:
		var k := Rect2(r.position + (Vector2(0, u * (r.size.y - 8)) if yatay else Vector2(u * (r.size.x - 8), 0)), Vector2(r.size.x, 8) if yatay else Vector2(8, r.size.y))
		z.draw_rect(k, Renk.KOPRU.lightened(0.12 if u == 0.0 else 0.0))
	z.malzeme(Orgu.DUZ)
	for u: float in [8.0, (r.size.y if yatay else r.size.x) - 9.5]:
		z.draw_rect(Rect2(r.position + (Vector2(0, u) if yatay else Vector2(u, 0)), Vector2(r.size.x, 2.5) if yatay else Vector2(2.5, r.size.y)), Color(0.15, 0.1, 0.08, 0.55))


func _bant_yatak(z: Orgu, r: Rect2, yon: Vector2) -> void:
	z.malzeme(Orgu.BETON)
	z.draw_rect(r, Color(0.27, 0.26, 0.30))
	z.malzeme(Orgu.DUZ)
	var yatay := absf(yon.x) > 0.5
	var k := 0.0
	while k < (r.size.x if yatay else r.size.y):
		var p := r.position + (Vector2(k, 0) if yatay else Vector2(0, k))
		z.draw_line(p, p + (Vector2(0, r.size.y) if yatay else Vector2(r.size.x, 0)), Color(0, 0, 0, 0.35), 1.8)
		k += 10.0
	z.gecis(Rect2(r.position, Vector2(r.size.x, 24)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0))
	z.gecis(Rect2(r.position, Vector2(24, r.size.y)), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), true)
	# Çelik yan raylar ve cıvataları.
	for u: float in [0.0, 1.0]:
		var q := Rect2(r.position + (Vector2(0, u * (r.size.y - 12)) if yatay else Vector2(u * (r.size.x - 12), 0)), Vector2(r.size.x, 12) if yatay else Vector2(12, r.size.y))
		z.gecis(q, Color(0.74, 0.77, 0.83), Color(0.42, 0.45, 0.52), not yatay)
		z.draw_rect(q, Renk.MUREKKEP, false, 2.0)
		var j := 20.0
		while j < (r.size.x if yatay else r.size.y):
			var c := q.position + (Vector2(j, 6) if yatay else Vector2(6, j))
			z.draw_circle(c, 2.6, Color(0.26, 0.28, 0.34))
			z.draw_circle(c + Vector2(-0.6, -0.8), 1.4, Color(0.9, 0.93, 0.97))
			j += 40.0
	z.draw_rect(r, Renk.MUREKKEP, false, 2.6)


func _bitis_zemin(z: Orgu, r: Rect2) -> void:
	z.malzeme(Orgu.BETON)
	var kare := 20.0
	for i in int(ceil(r.size.x / kare)):
		for j in int(ceil(r.size.y / kare)):
			z.draw_rect(Rect2(r.position + Vector2(i, j) * kare, Vector2(kare, kare)).intersection(r), Color(Renk.BAYRAK_A, 0.86) if (i + j) % 2 == 0 else Color(Renk.MUREKKEP.lightened(0.06), 0.88))
	z.malzeme(Orgu.DUZ)
	z.draw_rect(r.grow(5), Renk.ALTIN, false, 6.0)
	z.draw_rect(r.grow(8.5), Color(Renk.MUREKKEP, 0.8), false, 1.6)


func _duvar(z: Orgu, r: Rect2) -> void:
	z.malzeme(Orgu.DUZ)
	z.draw_rect(r, Renk.MUREKKEP, false, 4.4)
	var kalin := minf(r.size.x, r.size.y) >= 90.0
	z.malzeme(Orgu.BETON)
	var yan := 13.0 if r.size.y > 24.0 else 8.0
	var ust := Rect2(r.position, r.size - Vector2(0, yan))
	z.gecis(Rect2(r.position + Vector2(0, r.size.y - yan), Vector2(r.size.x, yan)), Renk.BARIYER_YAN.darkened(0.12), Renk.BARIYER_YAN.darkened(0.42))
	z.gecis(ust, Renk.BARIYER.lightened(0.10), Renk.BARIYER.darkened(0.05))
	z.malzeme(Orgu.DUZ)
	z.draw_rect(Rect2(ust.position, Vector2(ust.size.x, 2.4)), Color(1, 1, 1, 0.5))
	z.draw_rect(Rect2(ust.position, Vector2(2.4, ust.size.y)), Color(1, 1, 1, 0.35))
	z.draw_rect(Rect2(Vector2(ust.end.x - 2.6, ust.position.y), Vector2(2.6, ust.size.y)), Color(0.2, 0.15, 0.15, 0.3))
	z.draw_rect(Rect2(Vector2(ust.position.x, ust.end.y - 2.0), Vector2(ust.size.x, 2.0)), Color(0.16, 0.12, 0.14, 0.7))
	if kalin:
		# Kalın duvar: beton bordürün içinde moloz dolu kapalı alan.
		var ic := ust.grow(-17)
		z.malzeme(Orgu.MOLOZ)
		z.draw_rect(ic, Renk.TOPRAK.darkened(0.06))
		z.malzeme(Orgu.DUZ)
		z.gecis(Rect2(ic.position, Vector2(ic.size.x, 34)), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0))
		z.gecis(Rect2(ic.position, Vector2(26, ic.size.y)), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), true)
		z.draw_rect(ic, Renk.MUREKKEP, false, 2.6)
		return
	# Levha ekleri.
	var yatay := r.size.x >= r.size.y
	var k := 120.0
	while k < (ust.size.x if yatay else ust.size.y) - 40.0:
		var p := ust.position + (Vector2(k, 0) if yatay else Vector2(0, k))
		var s := Vector2(0, ust.size.y) if yatay else Vector2(ust.size.x, 0)
		z.draw_line(p, p + s, Color(0.2, 0.16, 0.16, 0.5), 2.0)
		z.draw_line(p + Vector2(1.6, 1.6), p + s + Vector2(1.6, 1.6), Color(1, 1, 1, 0.3), 1.2)
		k += 120.0


## Şantiye kenarına ve kapalı alanlara malzeme yığınları: arabalar oraya çıkamaz.
func _yigin_kur(boy: Vector2, duvarlar: Array, r: RandomNumberGenerator) -> void:
	_yigin = []
	for kenar in 4:
		var yatay := kenar < 2
		var uzun := boy.x if yatay else boy.y
		var x := r.randf_range(40, 160)
		while x < uzun - 40.0:
			for k in r.randi_range(1, 4):
				var dis := r.randf_range(38, 118)
				var q := Vector2(x + k * 34.0, -dis if kenar == 0 else boy.y + dis) if yatay else Vector2(-dis if kenar == 2 else boy.x + dis, x + k * 34.0)
				_yigin.append([DEKOR[r.randi() % DEKOR.size()], q, r.randf_range(-0.35, 0.35) + (0.0 if yatay else PI / 2.0)])
			x += r.randf_range(190, 420)
	for d: Rect2 in duvarlar:
		if minf(d.size.x, d.size.y) < 120.0:
			continue
		var ic := d.grow(-52)
		for k in int(ic.get_area() / 26000.0) + 1:
			_yigin.append([DEKOR[r.randi() % 5], ic.position + Vector2(r.randf() * ic.size.x, r.randf() * ic.size.y), r.randf_range(-0.6, 0.6)])


func _dekor_ciz() -> void:
	for p: Array in _yigin:
		var b: Vector2 = (p[0] as Texture2D).get_size() * 0.8
		for k in 2:
			_dekor.draw_set_transform((p[1] as Vector2) + Vector2(4 + k * 3, 6 + k * 4), p[2])
			_dekor.draw_texture_rect(p[0], Rect2(-b / 2.0, b), false, Color(0, 0, 0, 0.24))
		_dekor.draw_set_transform(p[1], p[2])
		_dekor.draw_texture_rect(p[0], Rect2(-b / 2.0, b), false, Color(0.86, 0.84, 0.82))


# ---------------------------------------------------------------- çizim

static func parca(c: CanvasItem, ad: String, p: Vector2, aci := 0.0, olcek := Vector2.ONE, renk := Color.WHITE) -> void:
	var y: Rect2 = Parca.YER[ad]
	c.draw_set_transform(p, aci, olcek / 3.0)
	c.draw_texture_rect_region(Parca.DOKU, Rect2(y.size * -0.5, y.size), y, renk)


static func _bitir(c: CanvasItem) -> void:
	c.draw_set_transform(Vector2.ZERO)


## Gölgenin yönü: gündüz sağ alta; gecede en yakın yanan lambadan uzağa.
func _golge_kay(p: Vector2, boy: float) -> Vector2:
	if dunya is Mesai:
		var en := 1e9
		var kay := Vector2(0.5, 0.8)
		for l: Dictionary in (dunya as Mesai).lambalar:
			var f: Vector2 = p - (l["p"] as Vector2)
			if int(l["can"]) > 0 and f.length() < en:
				en = f.length()
				kay = f / maxf(en, 1.0) * clampf(en / 140.0, 0.35, 1.7)
		return kay * boy
	return Vector2(0.62, 0.86) * boy


func _alcak_ciz() -> void:
	if dunya == null:
		return
	var c := _alcak
	var k := Kayit.new(c)
	var b: Dictionary = dunya.bolum
	for i in _kontrol_ag.size():
		c.draw_mesh(_kontrol_ag[i][1 if i <= dunya.kontrol else 0], null)
	for bt: Array in b.get("bantlar", []):
		var r := Dunya._rect(bt[0])
		if _gorus.intersects(r):
			_bant(k, r, Vector2(bt[1], bt[2]))
	for pl: Dictionary in dunya.plakalar:
		if _gorus.intersects(pl["r"]):
			_plaka(k, pl)
	for iz: Array in _izler:
		k.draw_line(iz[0], iz[1], Color(0.1, 0.08, 0.11, 0.34 * (1.0 - iz[2] / 9.0)), 5.0)
	k.bas(c)
	# Dolgu kasaları zeminin parçası olur.
	for ks: Dictionary in dunya.kasalar:
		if ks.get("dolgu", false):
			parca(c, "g_kare", (ks["p"] as Vector2) + Vector2(2, 3), 0.0, Vector2.ONE * 1.3, Color(0, 0, 0, 0.6))
			parca(c, "kasa", ks["p"], 0.0, Vector2.ONE * 1.17, Color(0.66, 0.62, 0.62))
	_bitir(c)


func _cisim_ciz() -> void:
	if dunya == null:
		return
	var c := _cisim
	var k := Kayit.new(c)
	var b: Dictionary = dunya.bolum
	for i in dunya.kapilar.size():
		_kapi(c, k, i)
	k.bas(c)
	for d: Array in b.get("direkler", []):
		var p := Vector2(d[0], d[1])
		if _gorus.has_point(p):
			parca(c, "direk", p + Vector2(0, -3), 0.0, Vector2.ONE * float(d[2]) / 20.0)
	for v: Dictionary in dunya.civatalar:
		if not v["alindi"] and _gorus.has_point(v["p"]):
			_civata(c, v["p"])
	for ks: Dictionary in dunya.kasalar:
		if not ks.get("dolgu", false) and _gorus.has_point(ks["p"]):
			parca(c, "g_kare", (ks["p"] as Vector2) + _golge_kay(ks["p"], 9.0), 0.0, Vector2.ONE, Color(0.04, 0.03, 0.08, 0.5))
			parca(c, "kasa", ks["p"], 0.0, Vector2.ONE)
			if int(ks.get("oturdu", -1)) >= 0:
				_bitir(c)
				var r := Veri.KASA_R + 5.0
				k.draw_rect(Rect2((ks["p"] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), Color(0.6, 1.0, 0.55, 0.7 + 0.3 * sin(zaman * 5.0)), false, 3.0)
				k.bas(c)
	_bitir(c)
	if b.has("bitis"):
		_bayrak(k, Dunya._rect(b["bitis"]))
	var halat: bool = not cekim.get("halatsiz", false)
	if dunya is Mesai:
		_mesai_ciz(c, k, dunya)
		halat = halat and (dunya as Mesai).halatsiz_t <= 0.0
	for i in 2:
		var a: Dictionary = dunya.arabalar[i]
		if a["durum"] == "yol":
			parca(c, "g_araba", (a["p"] as Vector2) + _golge_kay(a["p"], 8.0), a["a"], Vector2.ONE, Color(0.04, 0.03, 0.08, 0.55))
	_bitir(c)
	if halat:
		_halat(k)
		k.bas(c)
	for i in 2:
		var a: Dictionary = dunya.arabalar[i]
		var s := 1.0
		var koy := 0.0
		if a["durum"] == "sarkik":
			s = 0.86 + sin(zaman * 18.0) * 0.02
			koy = 0.42
		araba(c, a["p"], a["a"], i, s, koy, float(a.get("don", 0.0)))
		# Tepe lambası döner; frende arka stoplar yanar.
		var ileri := Vector2.from_angle(a["a"])
		var nab := maxf(0.0, sin(zaman * 6.0 + i * 2.0))
		parca(c, "isima", (a["p"] as Vector2) + ileri * 6.0, 0.0, Vector2.ONE * 0.9, Color(1.0, 0.72, 0.25, 0.6 * nab * nab))
		if a.get("fren", false) and a["durum"] == "yol":
			for yn: float in [-8.0, 8.0]:
				parca(c, "isima", (a["p"] as Vector2) - ileri * 23.0 + ileri.orthogonal() * yn, 0.0, Vector2.ONE * 0.6, Color(1.0, 0.16, 0.1, 0.9))
	_bitir(c)
	if gorunus.get("sus", "") != "":
		for i in 2:
			var a: Dictionary = dunya.arabalar[i]
			sus(k, a["p"], a["a"], 0.86 if a["durum"] == "sarkik" else 1.0, gorunus["sus"], zaman + i * 0.7)
		k.bas(c)
	for kl: Dictionary in dunya.kollar:
		_kol(c, k, kl)
	for l: Array in b.get("lazerler", []):
		_lazer(c, k, l)
	for d: Dictionary in _dusen:
		var t: float = d["t"] / 0.9
		araba(c, d["p"], float(d["a"]) + t * 5.0, int(d["i"]), maxf(0.05, 1.0 - t), t * 0.9, 0.0)
	_parcaciklar(c, k)


func _parcaciklar(c: CanvasItem, k: Kayit) -> void:
	# Duman tek dokudan, geri kalanı üçgenlerden: iki toplu çizim.
	for p: Dictionary in _parca:
		if p["tur"] == "toz":
			var o: float = p["omur"] / p["ilk"]
			var boy := float(p["boy"]) * (2.1 - o * 1.2) / 15.0
			parca(c, "duman", p["p"], float(p["boy"]) * 3.0 + o, Vector2(boy, boy), Color((p["renk"] as Color).lightened(0.45), 0.75 * o))
	_bitir(c)
	for p: Dictionary in _parca:
		var o: float = p["omur"] / p["ilk"]
		match p["tur"]:
			"toz":
				pass
			"lif":
				var u := Vector2.from_angle(float(p["omur"]) * 9.0) * float(p["boy"])
				k.draw_line((p["p"] as Vector2) - u, (p["p"] as Vector2) + u, Color(p["renk"], o), 3.0)
			"konfeti":
				var u2 := Vector2.from_angle(float(p["omur"]) * 7.0) * 4.5
				k.draw_line((p["p"] as Vector2) - u2, (p["p"] as Vector2) + u2, Color((p["renk"] as Color).lightened(0.25 * absf(sin(float(p["omur"]) * 9.0))), minf(1.0, o * 2.0)), 5.0)
			_:
				# Kıvılcım: gittiği yöne uzayan parlak çizgi.
				var hz := (p["v"] as Vector2) * 0.05 * o
				var yc := float(p["boy"]) * o
				k.draw_line((p["p"] as Vector2) - hz, p["p"], Color(p["renk"], o * 0.55), yc * 1.7)
				k.draw_circle(p["p"], yc * 0.95, Color((p["renk"] as Color).lightened(0.45 * o), o))
	k.bas(c)


func _bant(k: Kayit, r: Rect2, yon: Vector2) -> void:
	var u := yon.normalized()
	var dik := u.orthogonal()
	var uzun := absf(r.size.dot(u))
	var gen := absf(r.size.dot(dik))
	var bas := r.get_center() - u * uzun * 0.5
	var s := -60.0 + fmod(zaman * Veri.BANT_HIZ, 60.0)
	while s < uzun:
		if s > 14.0 and s < uzun - 8.0:
			var m := bas + u * s
			var kol := minf(gen * 0.32, 44.0)
			var ok := PackedVector2Array([m - u * 16.0 + dik * kol, m, m - u * 16.0 - dik * kol])
			var al := clampf(minf(s - 14.0, uzun - 8.0 - s) / 30.0, 0.0, 1.0)
			k.draw_polyline(Transform2D(0.0, Vector2(0, 2)) * ok, Color(0, 0, 0, 0.45 * al), 8.0)
			k.draw_polyline(ok, Color(Renk.IKAZ, 0.85 * al), 7.0)
		s += 60.0


## Lazer: iki uçta kutu. Yanarken kalın ışın; sönükken ince kesikli çizgi, yanmadan önce hızlı kırpışır.
func _lazer(c: CanvasItem, k: Kayit, l: Array) -> void:
	var u := Vector2(l[0], l[1])
	var w := Vector2(l[2], l[3])
	if not _gorus.has_point(u) and not _gorus.has_point(w):
		return
	var s: Array = dunya.lazer_durum(l)
	if s[0]:
		var ti := 1.0 + 0.2 * sin(zaman * 40.0)
		for g: Array in [[46.0, 0.10], [30.0, 0.16], [17.0, 0.30]]:
			k.draw_line(u, w, Color(Renk.LAZER, g[1]), g[0] * ti)
		k.draw_line(u, w, Renk.LAZER.lightened(0.15), 7.0 * ti)
		k.draw_line(u, w, Color(1, 0.94, 0.92), 3.0)
		for j in 5:
			var p := u.lerp(w, fmod(zaman * 0.9 + j * 0.2, 1.0)) + (w - u).normalized().orthogonal() * sin(zaman * 23.0 + j * 9.0) * 9.0
			k.draw_circle(p, 1.8, Color(1, 0.7, 0.66, 0.9))
	else:
		var yakin: bool = float(s[1]) < 0.9
		if not yakin or fmod(zaman, 0.16) < 0.08:
			k.draw_dashed_line(u, w, Color(Renk.LAZER, 0.9 if yakin else 0.45), 3.0, 12.0)
	k.bas(c)
	for q: Vector2 in [u, w]:
		parca(c, "g_kare", q + Vector2(5, 7), 0.0, Vector2.ONE * 0.62, Color(0.04, 0.03, 0.08, 0.5))
		parca(c, "isin", q)
		parca(c, "isima", q, 0.0, Vector2.ONE * (1.5 if s[0] else 0.4), Color(1.0, 0.25, 0.25, 0.95))
	_bitir(c)
	# Kalan süre: üst kutunun çevresinde dolan halka.
	var top := float(l[4]) if s[0] else float(l[5])
	k.draw_arc(u, 23.0, 0.0, TAU, 26, Color(Renk.MUREKKEP, 0.55), 6.5)
	k.draw_arc(u, 23.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(s[1]) / top, 0.0, 1.0), 26, Renk.LAZER if s[0] else Renk.IYI, 4.0)
	k.bas(c)


func _plaka(k: Kayit, pl: Dictionary) -> void:
	var r: Rect2 = pl["r"]
	var bas: bool = pl["basili"]
	# Çelik çerçeve, içinde yükseltili (basılınca gömülen) düğme.
	k.draw_rect(Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, 0.3))
	k.draw_primitive(_dortgen(r), PackedColorArray([Color(0.72, 0.74, 0.79), Color(0.6, 0.62, 0.68), Color(0.42, 0.44, 0.5), Color(0.72, 0.74, 0.79), Color(0.42, 0.44, 0.5), Color(0.56, 0.58, 0.64)]), PackedVector2Array())
	k.draw_rect(r, Renk.MUREKKEP, false, 3.0)
	for q: Vector2 in [r.position + Vector2(5.5, 5.5), Vector2(r.end.x - 5.5, r.position.y + 5.5), r.end - Vector2(5.5, 5.5), Vector2(r.position.x + 5.5, r.end.y - 5.5)]:
		k.draw_circle(q, 2.4, Color(0.25, 0.26, 0.31))
	var ic := r.grow(-11)
	k.draw_rect(ic, Color(0.12, 0.1, 0.14))
	var renk := Renk.PLAKA_BASILI if bas else Renk.PLAKA
	var d := Rect2(ic.position + Vector2(3, 5), ic.size - Vector2(6, 8)) if bas else Rect2(ic.position + Vector2(1.5, 1.5), ic.size - Vector2(3, 9))
	if not bas:
		k.draw_rect(Rect2(d.position + Vector2(0, 6), d.size), renk.darkened(0.45))
	k.draw_primitive(_dortgen(d), PackedColorArray([renk.lightened(0.22), renk.lightened(0.06), renk.darkened(0.14), renk.lightened(0.22), renk.darkened(0.14), renk]), PackedVector2Array())
	k.draw_rect(d.grow(-7), Color(1, 1, 1, 0.22), false, 2.5)
	k.draw_rect(Rect2(d.position, Vector2(d.size.x, 2.5)), Color(1, 1, 1, 0.45))
	var m := d.get_center()
	for i: float in [-1.0, 1.0]:                       # ortada "buraya kasa" işareti
		k.draw_line(m + Vector2(-13, -13 * i), m + Vector2(13, 13 * i), Color(1, 1, 1, 0.30), 5.0)
	if bas:
		k.draw_rect(r.grow(4), Color(0.6, 1.0, 0.55, 0.30 + 0.15 * sin(zaman * 5.0)), false, 6.0)


static func _dortgen(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, r.position, r.end, Vector2(r.position.x, r.end.y)])


func _kontrol_alani(k: Kayit, r: Rect2, renk: Color) -> void:
	k.draw_rect(r, Color(renk, 0.13))
	for i in 5:
		k.draw_rect(r.grow(-6.0 - i * 5.0), Color(renk, 0.11 - i * 0.02), false, 5.0)
	var kenar := [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]
	for q: Array in kenar:
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var n := int(a.distance_to(b) / 18.0)
		for j in range(0, n, 2):
			k.draw_line(a.lerp(b, float(j) / n), a.lerp(b, float(j + 1) / n), Color(renk.lightened(0.15), 0.95), 4.0)
	# Köşe köşebentleri ve küçük bayrak.
	for i in 4:
		var c: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][i]
		var ix := 1.0 if i in [0, 3] else -1.0
		var iy := 1.0 if i < 2 else -1.0
		k.draw_polyline(PackedVector2Array([c + Vector2(30 * ix, 0), c, c + Vector2(0, 30 * iy)]), renk.lightened(0.3), 6.0)
	var d := r.position + Vector2(22, 20)
	k.draw_line(d + Vector2(4, 34), d + Vector2(18, 34), Color(0, 0, 0, 0.25), 6.0)
	k.draw_line(d + Vector2(0, 34), d + Vector2(0, -2), Renk.MUREKKEP, 5.0)
	k.draw_line(d + Vector2(0, 32), d, Color(0.85, 0.87, 0.92), 2.2)
	k.draw_colored_polygon(PackedVector2Array([d + Vector2(1, -3), d + Vector2(29, 8), d + Vector2(1, 19)]), Renk.MUREKKEP)
	k.draw_colored_polygon(PackedVector2Array([d + Vector2(3, 0), d + Vector2(24, 8), d + Vector2(3, 16)]), renk)


func _bayrak(k: Kayit, r: Rect2) -> void:
	var d := r.position + Vector2(r.size.x * 0.5, -6)
	k.draw_line(d, d + Vector2(26, 14), Color(0, 0, 0, 0.28), 5.0)
	k.draw_line(d + Vector2(0, 2), d + Vector2(0, -58), Renk.MUREKKEP, 7.0)
	k.draw_line(d, d + Vector2(0, -56), Color(0.88, 0.9, 0.94), 3.0)
	# Dalgalanan damalı bayrak.
	for i in 5:
		for j in 3:
			var q := PackedVector2Array()
			for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x := (i + o.x) * 9.0
				q.append(d + Vector2(x + 2.0, -56.0 + (j + o.y) * 9.0 + sin(zaman * 5.0 - x * 0.11) * x * 0.09))
			var t := 0.12 * cos(zaman * 5.0 - i * 1.0)
			var renk := (Renk.ALTIN if (i + j) % 2 == 0 else Renk.MUREKKEP.lightened(0.1))
			var c := PackedColorArray()
			c.resize(6)
			c.fill(renk.lightened(t) if t > 0.0 else renk.darkened(-t))
			k.draw_primitive(q, c, PackedVector2Array())


func _kapi(c: CanvasItem, k: Kayit, i: int) -> void:
	var kp: Dictionary = dunya.kapilar[i]
	var r: Rect2 = kp["r"]
	if not _gorus.intersects(r):
		return
	if kp["acik"]:
		# Açık kapı: yerde ray.
		k.draw_rect(r, Color(0.1, 0.08, 0.12, 0.42))
		k.draw_rect(r, Color(Renk.IYI, 0.75), false, 2.5)
		return
	k.draw_rect(Rect2(r.position + Vector2(8, 11), r.size), Color(0.05, 0.04, 0.09, 0.4))
	k.bas(c)
	c.draw_mesh(_kapi_ag[i], null)


func _civata(c: CanvasItem, p: Vector2) -> void:
	var z := sin(zaman * 4.0 + p.x * 0.01)
	parca(c, "g_daire", p + Vector2(5, 9 + z * 2.0), 0.0, Vector2.ONE * 0.42, Color(0.04, 0.03, 0.08, 0.45))
	parca(c, "isima", p, 0.0, Vector2.ONE * (1.25 + 0.15 * z), Color(1.0, 0.82, 0.3, 0.55))
	parca(c, "civata", p + Vector2(0, z * 3.0 - 4.0), zaman * 1.5, Vector2.ONE * 1.12)


func _kol(c: CanvasItem, k: Kayit, kl: Dictionary) -> void:
	var m: Vector2 = kl["p"]
	var uz := float(kl["uzun"])
	if not _gorus.grow(uz).has_point(m):
		return
	var u := Vector2.from_angle(kl["aci"]) * uz
	k.draw_line(m - u + Vector2(11, 15), m + u + Vector2(11, 15), Color(0.04, 0.03, 0.08, 0.16), 22.0)
	k.draw_line(m - u + Vector2(11, 15), m + u + Vector2(11, 15), Color(0.04, 0.03, 0.08, 0.24), 15.0)
	k.draw_line(m - u, m + u, Renk.MUREKKEP, 18.5)
	k.bas(c)
	# Kırmızı-beyaz bölmeli kol.
	for j in 8:
		parca(c, "kol0" if j % 2 == 0 else "kol1", m - u + u * (j * 2 + 1) / 8.0, kl["aci"], Vector2((uz / 4.0 - 0.6) / 24.0, 1.0))
	parca(c, "g_daire", m + Vector2(5, 7), 0.0, Vector2.ONE * 0.8, Color(0.04, 0.03, 0.08, 0.5))
	parca(c, "gobek", m, kl["aci"])
	_bitir(c)


func _halat(k: Kayit) -> void:
	var a: Vector2 = dunya.arabalar[0]["p"]
	var b: Vector2 = dunya.arabalar[1]["p"]
	var d := a.distance_to(b)
	var g := dunya.gerilim
	var renk := Renk.HALAT.lerp(Renk.GERGIN, clampf(g * 1.2, 0.0, 1.0))
	var kalin := 6.0 + g * 1.5
	var nokta := PackedVector2Array()
	var dik := (b - a).orthogonal().normalized()
	var sark := sqrt(maxf(0.0, Veri.HALAT_BOY * Veri.HALAT_BOY - d * d)) * 0.42 * _halat_yan
	var titre := 0.0
	if g > 0.55:
		titre = sin(zaman * 70.0) * (g - 0.55) * 7.0
	var n := 18 if sark * sark > 60.0 else 9
	for i in n + 1:
		var t := float(i) / n
		nokta.append(a.lerp(b, t) + dik * (sark * 4.0 * t * (1.0 - t) + titre * sin(t * PI)))
	var kay := _golge_kay((a + b) * 0.5, 6.0)
	k.draw_polyline(Transform2D(0.0, kay) * nokta, Color(0.04, 0.03, 0.08, 0.18), kalin + 4.0)
	k.draw_polyline(Transform2D(0.0, kay) * nokta, Color(0.04, 0.03, 0.08, 0.26), kalin)
	if g > 0.35:                                      # kopmaya yakın: kızıl hale
		k.draw_polyline(nokta, Color(Renk.GERGIN, (g - 0.35) * 0.5), kalin + 16.0)
	if gorunus.get("halat", "") != "":
		ozel_halat(k, nokta, kalin, g, gorunus["halat"], zaman)
		return
	k.draw_polyline(nokta, Renk.MUREKKEP, kalin + 3.6, true)
	k.draw_polyline(nokta, renk.darkened(0.22), kalin)
	k.draw_polyline(Transform2D(0.0, Vector2(-0.9, -1.2)) * nokta, renk.lightened(0.12), kalin * 0.55)
	# Büküm: eşit aralıklı eğik koyu tel, yanında ince ışık.
	var top := 0.0
	var sonraki := 24.0
	var tel := PackedVector2Array()
	for i in n:
		var p0 := nokta[i]
		var y := nokta[i + 1] - p0
		var uz := y.length()
		y /= maxf(uz, 0.01)
		var yn := y.orthogonal() * kalin * 0.5
		while sonraki < top + uz:
			var p := p0 + y * (sonraki - top)
			tel.append_array([p - yn - y * 2.6, p - yn - y * 0.6, p + yn + y * 2.6, p - yn - y * 2.6, p + yn + y * 2.6, p + yn + y * 0.6])
			sonraki += 7.0
		top += uz
	k._koy(tel, Color(renk.darkened(0.55), 0.85))


## Marketten alınan halat: şeker, zincir ya da ışıklı. g: gerilim (0..1); gerildikçe kızarır.
static func ozel_halat(k: Kayit, nokta: PackedVector2Array, kalin: float, g: float, tur: String, zmn: float) -> void:
	var kiz := clampf(g * 1.2, 0.0, 1.0) * 0.75
	var taban: Color = {"halat_seker": Color(0.98, 0.95, 0.9), "halat_zincir": Color(0.3, 0.32, 0.38), "halat_isik": Color(0.16, 0.2, 0.3)}[tur]
	if tur != "halat_zincir":
		k.draw_polyline(nokta, Renk.MUREKKEP, kalin + 3.6, true)
		k.draw_polyline(nokta, taban.lerp(Renk.GERGIN, kiz), kalin)
	var ara: float = {"halat_seker": 11.0, "halat_zincir": 8.5, "halat_isik": 19.0}[tur]
	var top := 0.0
	var sonraki := 22.0
	var no := 0
	for i in nokta.size() - 1:
		var p0 := nokta[i]
		var y := nokta[i + 1] - p0
		var uz := y.length()
		y /= maxf(uz, 0.01)
		var yn := y.orthogonal() * kalin * 0.5
		while sonraki < top + uz:
			var p := p0 + y * (sonraki - top)
			match tur:
				"halat_seker":
					k._koy(PackedVector2Array([p - yn - y * 4.2, p - yn + y * 1.0, p + yn + y * 4.2, p - yn - y * 4.2, p + yn + y * 4.2, p + yn - y * 1.0]), Color(0.88, 0.14, 0.2).lerp(Renk.GERGIN.lightened(0.2), kiz))
				"halat_zincir":
					var ac := y.angle()
					var renk := Color(0.72, 0.76, 0.84).lerp(Renk.GERGIN, kiz)
					if no % 2 == 0:          # yatık bakla: ortası boş halka
						k.draw_set_transform(p, ac, Vector2(1.45, 1.0))
						k.draw_circle(Vector2.ZERO, kalin * 0.80, Renk.MUREKKEP)
						k.draw_circle(Vector2.ZERO, kalin * 0.62, renk)
						k.draw_circle(Vector2.ZERO, kalin * 0.28, Renk.MUREKKEP)
					else:                    # dik bakla: üstten ince görünür
						k.draw_set_transform(p, ac)
						k.draw_line(Vector2(-6.5, 0), Vector2(6.5, 0), Renk.MUREKKEP, kalin * 0.62)
						k.draw_line(Vector2(-5.5, 0), Vector2(5.5, 0), renk.lightened(0.18), kalin * 0.34)
					k.draw_set_transform(Vector2.ZERO)
				"halat_isik":
					var renk := Color.from_hsv(fposmod(no * 0.17 + 0.02, 1.0), 0.75, 1.0).lerp(Renk.GERGIN, kiz)
					var yan := 0.55 + 0.45 * sin(zmn * 5.0 + no * 1.9)
					k.draw_circle(p, kalin * 1.9, Color(renk, 0.20 * yan))
					k.draw_circle(p, kalin * 1.15, Color(renk, 0.34 * yan))
					k.draw_circle(p, kalin * 0.62, renk.lightened(0.25 + 0.55 * yan))
			no += 1
			sonraki += ara
		top += uz


## Marketten alınan süs, aracın üstüne çizilir.
static func sus(k: Kayit, p: Vector2, aci: float, s: float, tur: String, zmn: float) -> void:
	if tur == "":
		return
	k.draw_set_transform(p, aci, Vector2(s, s))
	match tur:
		"sus_flama":
			var dal := func(x: float, y: float) -> Vector2: return Vector2(-20.0 - x, y + sin(zmn * 8.0 - x * 0.22) * x * 0.13)
			var dis := PackedVector2Array()
			for i in 6:
				dis.append(dal.call(i * 4.6, -7.6))
			for i in range(5, -1, -1):
				dis.append(dal.call(i * 4.6, 7.6))
			k.draw_colored_polygon(dis, Renk.MUREKKEP)
			for i in 5:
				for j in 3:
					var y0 := -6.3 + j * 4.2
					k.draw_colored_polygon(PackedVector2Array([dal.call(i * 4.4 + 0.8, y0), dal.call(i * 4.4 + 5.2, y0), dal.call(i * 4.4 + 5.2, y0 + 4.2), dal.call(i * 4.4 + 0.8, y0 + 4.2)]), Renk.BAYRAK_A if (i + j) % 2 == 0 else Renk.MUREKKEP)
			k.draw_line(Vector2(-20, -8.5), Vector2(-20, 8.5), Renk.MUREKKEP, 4.4)
			k.draw_line(Vector2(-20, -7.5), Vector2(-20, 7.5), Renk.IKAZ, 2.2)
		"sus_ordek":
			var sari := Color(1.0, 0.83, 0.16)
			k.draw_circle(Vector2(5.5, 3.0), 9.4, Color(0, 0, 0, 0.3))
			k.draw_colored_polygon(PackedVector2Array([Vector2(-7.5, -4.5), Vector2(-7.5, 4.5), Vector2(-1.0, 6.0), Vector2(-1.0, -6.0)]), Renk.MUREKKEP)
			k.draw_circle(Vector2(3.5, 0), 8.8, Renk.MUREKKEP)
			k.draw_colored_polygon(PackedVector2Array([Vector2(-5.8, -3.0), Vector2(-5.8, 3.0), Vector2(0.0, 4.6), Vector2(0.0, -4.6)]), sari)
			k.draw_circle(Vector2(3.5, 0), 7.4, sari)
			for yn: float in [-1.0, 1.0]:
				k.draw_circle(Vector2(1.6, 4.6 * yn), 2.7, sari.darkened(0.16))
			k.draw_colored_polygon(PackedVector2Array([Vector2(12.0, -3.4), Vector2(17.6, -1.8), Vector2(17.6, 1.8), Vector2(12.0, 3.4)]), Renk.MUREKKEP)
			k.draw_colored_polygon(PackedVector2Array([Vector2(12.0, -2.2), Vector2(16.4, -1.1), Vector2(16.4, 1.1), Vector2(12.0, 2.2)]), Color(1.0, 0.45, 0.1))
			k.draw_circle(Vector2(9.0, 0), 5.8, Renk.MUREKKEP)
			k.draw_circle(Vector2(9.0, 0), 4.6, sari.lightened(0.25))
			for yn: float in [-1.0, 1.0]:
				k.draw_circle(Vector2(10.6, 2.3 * yn), 1.15, Renk.MUREKKEP)
		"sus_altin":
			var altin := Color(1.0, 0.80, 0.22)
			var acik := Color(1.0, 0.95, 0.66)
			for yn: float in [-1.0, 1.0]:                 # kasa kenarı ve kaput şeridi
				k.draw_line(Vector2(-21, 10.6 * yn), Vector2(-1, 10.6 * yn), altin, 3.4)
				k.draw_line(Vector2(-20, 11.2 * yn), Vector2(-3, 11.2 * yn), acik, 1.0)
				k.draw_line(Vector2(15.5, 5.6 * yn), Vector2(22.0, 5.6 * yn), altin, 2.6)
			k.draw_line(Vector2(-21, -10.6), Vector2(-21, 10.6), altin, 3.2)
			k.draw_line(Vector2(24.4, -9.6), Vector2(24.4, 9.6), altin, 3.6)
			k.draw_line(Vector2(25.0, -7.5), Vector2(25.0, 7.5), acik, 1.0)
			k.draw_rect(Rect2(1.6, -7.8, 9.0, 15.6), Renk.MUREKKEP)
			k.draw_rect(Rect2(2.6, -6.8, 7.0, 13.6), altin)
			var kay := fposmod(zmn * 0.5, 1.6) * 16.0 - 8.0     # tavanda gezen parıltı
			if absf(kay) < 6.0:
				k.draw_line(Vector2(2.8, kay - 0.8), Vector2(9.4, kay + 0.8), acik, 1.8)
	k.draw_set_transform(Vector2.ZERO)


## Üstten oyuncak çekici. koy: 0..1 karartma (sarkma/düşme). Arayüz de kullanır (cisim.gdshader ile).
static func araba(c: CanvasItem, p: Vector2, aci: float, i: int, s: float = 1.0, koy: float = 0.0, don: float = 0.0) -> void:
	var t := Color.WHITE.lerp(Color(0.22, 0.2, 0.28), koy)
	for k: Vector2 in [Vector2(-12, -13), Vector2(-12, 13), Vector2(13, -13), Vector2(13, 13)]:
		parca(c, "teker", p + k.rotated(aci) * s, aci + (don * 0.45 if k.x > 0.0 else 0.0), Vector2(s, s), t)
	parca(c, "araba%d" % i, p, aci, Vector2(s, s), t)
	_bitir(c)


func _etiket_ciz(c: Node2D, i: int) -> void:
	var et: String = tr(etiketler[i])
	c.set_meta("ad", et)
	if et == "":
		return
	var gen := _font.get_string_size(et, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 14.0
	var k := StyleBoxFlat.new()
	k.bg_color = Renk.ARABA[i]
	k.border_color = Renk.MUREKKEP
	k.set_border_width_all(2)
	k.set_corner_radius_all(6)
	k.shadow_color = Color(0, 0, 0, 0.3)
	k.shadow_size = 3
	k.shadow_offset = Vector2(1, 2)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-6, 8), Vector2(6, 8), Vector2(0, 16)]), Renk.MUREKKEP)
	c.draw_style_box(k, Rect2(-gen * 0.5, -12, gen, 22))
	c.draw_string(_font, Vector2(-gen * 0.5, 5), et, HORIZONTAL_ALIGNMENT_CENTER, gen, 16, Renk.MUREKKEP)


# ---------------------------------------------------------------- market resimleri

## Ürünün market kartındaki resmi. r: 68 birimlik kare.
static func urun_ciz(c: Control, id: String, r: Rect2) -> void:
	var m := r.get_center()
	var k := Kayit.new(c)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var hat := func(a: Vector2, b: Vector2, sark: float) -> PackedVector2Array:
		var n := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			n.append(m + a.lerp(b, t) + Vector2(0, sark * 4.0 * t * (1.0 - t)))
		return n
	var bukum := func(n: PackedVector2Array, kalin: float) -> void:
		k.draw_polyline(n, Renk.MUREKKEP, kalin + 4.0, true)
		k.draw_polyline(n, Renk.HALAT.darkened(0.2), kalin)
		k.draw_polyline(Transform2D(0.0, Vector2(-0.8, -1.4)) * n, Renk.HALAT.lightened(0.15), kalin * 0.5)
		for i in n.size() - 1:
			var y := (n[i + 1] - n[i]).normalized()
			k.draw_line(n[i] - y.orthogonal() * kalin * 0.42 - y * 1.6, n[i] + y.orthogonal() * kalin * 0.42 + y * 1.6, Renk.HALAT_KOYU.darkened(0.3), 1.6)
	match id:
		"yedek":                                  # kangal
			for y: float in [24.0, 17.0, 10.0]:
				var n := PackedVector2Array()
				for i in 25:
					n.append(m + Vector2.from_angle(i * TAU / 24.0) * y)
				bukum.call(n, 5.0)
		"halat":
			bukum.call(hat.call(Vector2(-29, -4), Vector2(29, -4), 9.0), 14.0)
		"emniyet":                                # kanca
			k.draw_line(m + Vector2(4, -30), m + Vector2(4, -6), Renk.MUREKKEP, 9.0)
			k.draw_line(m + Vector2(4, -30), m + Vector2(4, -6), Renk.IKAZ, 5.0)
			k.draw_arc(m + Vector2(-6, 8), 16.0, -0.9, PI * 0.95, 24, Renk.MUREKKEP, 12.0)
			k.draw_arc(m + Vector2(-6, 8), 16.0, -0.9, PI * 0.95, 24, Color(0.78, 0.82, 0.88), 7.0)
			k.draw_colored_polygon(PackedVector2Array([m + Vector2(-30, 12), m + Vector2(-14, 12), m + Vector2(-23, -4)]), Renk.MUREKKEP)
			k.draw_colored_polygon(PackedVector2Array([m + Vector2(-27, 10), m + Vector2(-18, 10), m + Vector2(-23, 1)]), Color(0.78, 0.82, 0.88))
		"kit", "lamba", "sok":
			if id == "sok":
				for i in 7:
					var u := Vector2.from_angle(i * TAU / 7.0 + 0.2)
					var q := u.orthogonal()
					k.draw_polyline(PackedVector2Array([m + u * 20.0, m + u * 25.0 + q * 3.5, m + u * 27.0 - q * 3.0, m + u * 34.0]), Color(0.6, 0.88, 1.0), 2.6)
			k.bas(c)
			var bo := 1.0 if id == "lamba" else 0.78
			parca(c, "lamba", m, 0.0, Vector2.ONE * bo)
			_bitir(c)
			k.draw_circle(m, 13.0 * bo, Color(Renk.LAMBA_ISIK, 0.45))
			k.draw_circle(m, 9.0 * bo, Renk.LAMBA_ISIK)
			k.draw_circle(m, 5.0 * bo, Color.WHITE)
			if id == "lamba":
				k.draw_arc(m, 31.0, 0, TAU, 32, Color(0.7, 0.92, 1.0, 0.8), 4.0, true)
			elif id == "kit":
				k.draw_circle(m + Vector2(21, 21), 12.0, Renk.MUREKKEP)
				k.draw_circle(m + Vector2(21, 21), 10.0, Renk.IYI.darkened(0.15))
				k.draw_line(m + Vector2(15, 21), m + Vector2(27, 21), Color.WHITE, 3.6)
				k.draw_line(m + Vector2(21, 15), m + Vector2(21, 27), Color.WHITE, 3.6)
		"motor":
			k.bas(c)
			parca(c, "gobek", m, 0.4, Vector2.ONE * 1.35)
			_bitir(c)
			for i in 3:
				k.draw_line(m + Vector2(-33, -12 + i * 12), m + Vector2(-21 - (i % 2) * 4, -12 + i * 12), Renk.YAZI, 3.0)
		"fis":
			k.draw_set_transform(m, -0.14)
			k.draw_rect(Rect2(-25, -31, 50, 62), Renk.MUREKKEP)
			k.draw_rect(Rect2(-22, -28, 44, 56), Color(0.97, 0.93, 0.82))
			for i in 3:
				k.draw_line(Vector2(-16, 9 + i * 6), Vector2(16 - i * 6, 9 + i * 6), Color(0.6, 0.55, 0.5), 2.4)
			k.draw_circle(Vector2(0, -10), 14.0, Renk.MUREKKEP)
			k.draw_circle(Vector2(0, -10), 11.4, Color.WHITE)
			k.draw_line(Vector2(0, -10), Vector2(0, -18), Renk.MUREKKEP, 2.6)
			k.draw_line(Vector2(0, -10), Vector2(6, -7), Renk.KOTU, 2.6)
		"lastik":
			k.draw_circle(m, 30.0, Renk.MUREKKEP)
			for i in 12:
				var u := Vector2.from_angle(i * TAU / 12.0)
				k.draw_circle(m + u * 30.0, 4.0, Color(0.8, 0.84, 0.9))
			k.draw_circle(m, 26.5, Color(0.28, 0.27, 0.32))
			k.draw_circle(m, 15.0, Renk.MUREKKEP)
			k.draw_circle(m, 12.5, Color(0.62, 0.66, 0.74))
			for i in 5:
				k.draw_circle(m + Vector2.from_angle(i * TAU / 5.0) * 7.6, 1.9, Renk.MUREKKEP)
		"miknatis":
			var n := PackedVector2Array([m + Vector2(-18, -14), m + Vector2(-18, 4)])
			for i in range(1, 13):
				n.append(m + Vector2(0, 4) + Vector2.from_angle(PI - i * PI / 12.0) * 18.0)
			n.append(m + Vector2(18, -14))
			k.draw_polyline(n, Renk.MUREKKEP, 17.0)
			k.draw_polyline(n, Renk.KOTU, 12.0)
			for x: float in [-18.0, 18.0]:
				k.draw_rect(Rect2(m.x + x - 8.5, m.y - 25, 17, 13), Renk.MUREKKEP)
				k.draw_rect(Rect2(m.x + x - 6, m.y - 23, 12, 10), Color(0.92, 0.94, 0.97))
			k.bas(c)
			parca(c, "civata", m + Vector2(0, -22), 0.3, Vector2.ONE * 0.62)
			_bitir(c)
		"tirnak":
			k.draw_rect(Rect2(m.x - 34, m.y + 4, 34, 30), Renk.ZEMIN)
			k.draw_rect(Rect2(m.x, m.y + 4, 34, 30), Renk.CUKUR)
			k.bas(c)
			parca(c, "araba1", m + Vector2(4, -6), 0.35, Vector2.ONE)
			_bitir(c)
			for i in 3:
				k.draw_line(m + Vector2(-26 + i * 9, 14), m + Vector2(-21 + i * 9, -4), Renk.MUREKKEP, 6.0)
				k.draw_line(m + Vector2(-26 + i * 9, 13), m + Vector2(-21 + i * 9, -3), Color(0.85, 0.88, 0.93), 3.0)
		"capa":
			k.draw_arc(m + Vector2(0, 2), 23.0, 0.15, PI - 0.15, 24, Renk.MUREKKEP, 12.0)
			k.draw_line(m + Vector2(0, -20), m + Vector2(0, 26), Renk.MUREKKEP, 12.0)
			k.draw_line(m + Vector2(-13, -8), m + Vector2(13, -8), Renk.MUREKKEP, 10.0)
			k.draw_circle(m + Vector2(0, -24), 10.0, Renk.MUREKKEP)
			var gr := Color(0.62, 0.68, 0.78)
			k.draw_arc(m + Vector2(0, 2), 23.0, 0.15, PI - 0.15, 24, gr, 7.0)
			k.draw_line(m + Vector2(0, -18), m + Vector2(0, 25), gr, 7.0)
			k.draw_line(m + Vector2(-11, -8), m + Vector2(11, -8), gr, 5.5)
			k.draw_circle(m + Vector2(0, -24), 7.0, gr)
			k.draw_circle(m + Vector2(0, -24), 3.4, Renk.MUREKKEP)
		"bicer":
			var n: PackedVector2Array = hat.call(Vector2(-29, 4), Vector2(29, 4), -5.0)
			for i in range(1, 12, 2):
				for yn: float in [-1.0, 1.0]:
					var y := (n[i + 1] - n[i - 1]).normalized()
					var q := y.orthogonal() * yn
					k.draw_colored_polygon(PackedVector2Array([n[i] - y * 6.5, n[i] + q * 21.0, n[i] + y * 6.5]), Renk.MUREKKEP)
					k.draw_colored_polygon(PackedVector2Array([n[i] - y * 3.6, n[i] + q * 16.0, n[i] + y * 3.6]), Color(0.85, 0.88, 0.94))
			bukum.call(n, 10.0)
		"yayli":
			var n := PackedVector2Array()
			for i in 9:
				n.append(m + Vector2(-22 + i * 4.6, 11.0 if i % 2 == 0 else -11.0))
			k.draw_polyline(n, Renk.MUREKKEP, 8.0)
			k.draw_polyline(n, Color(0.72, 0.8, 0.95), 4.0)
			k.draw_arc(m + Vector2(23, 4), 9.0, -PI * 0.7, PI * 0.7, 18, Renk.MUREKKEP, 9.0)
			k.draw_arc(m + Vector2(23, 4), 9.0, -PI * 0.7, PI * 0.7, 18, Renk.IKAZ, 5.0)
		"halat_seker", "halat_zincir", "halat_isik":
			ozel_halat(k, hat.call(Vector2(-46, -5), Vector2(34, -5), 9.0), 13.0, 0.0, id, 0.4)
		"sus_flama", "sus_ordek", "sus_altin":
			k.bas(c)
			var kay := Vector2(9, 0) if id == "sus_flama" else Vector2.ZERO
			parca(c, "araba0", m + kay, 0.0, Vector2.ONE * 1.12)
			_bitir(c)
			sus(k, m + kay, 0.0, 1.12, id, 0.5)
		"duman_pembe", "duman_renkli":
			k.bas(c)
			for i in 4:
				var renk := Color(1.0, 0.24, 0.58) if id == "duman_pembe" else Color.from_hsv(i * 0.22, 0.85, 1.0)
				parca(c, "duman", m + Vector2(-25 + i * 11, 13 - i * 9 + (i % 2) * 5), i * 1.3, Vector2.ONE * (1.05 - i * 0.12), Color(renk.lightened(0.3), 0.92))
			parca(c, "araba1", m + Vector2(15, -15), -0.6, Vector2.ONE * 0.72)
			_bitir(c)
	k.bas(c)


# ---------------------------------------------------------------- ışık ve Gece Mesaisi

## Gündüz bölümlerinin havası: sabah, öğle, ikindi; buzlu bölümler serin.
func _isik_kur() -> void:
	var gece := dunya is Mesai
	var ton := Vector3(1.0, 0.99, 0.96)
	if dunya.bolum.has("buzlar"):
		ton = Vector3(0.90, 0.97, 1.08)
	elif not gece:
		ton = [Vector3(1.06, 1.0, 0.90), Vector3(1.02, 1.01, 0.98), Vector3(1.10, 0.96, 0.84)][dunya.bolum_no % 3]
	_karanlik = Vector3(0.40, 0.42, 0.62) if gece else ton
	for m: ShaderMaterial in [_zemin_mat, _cisim_mat, _dekor_mat]:
		m.set_shader_parameter("gece", gece)
		m.set_shader_parameter("ortam", _karanlik)
	if gece:
		_gece_guncelle(1.0)


func _gece_guncelle(dt: float) -> void:
	var m: Mesai = dunya
	_karanlik = _karanlik.lerp(Vector3(0.20, 0.21, 0.36).lerp(Vector3(0.40, 0.42, 0.62), m.isik()), 1.0 - exp(-3.0 * dt))
	var lam: Array = []
	for i in m.lambalar.size():
		var l: Dictionary = m.lambalar[i]
		var hedef := 0.0 if int(l["can"]) <= 0 else 0.55 + 0.75 * float(l["can"]) / m.lamba_can()
		if float(l["sars"]) > 0.0 and fmod(zaman, 0.12) < 0.06:
			hedef *= 0.4
		_lamba_guc[i] = lerpf(_lamba_guc[i], hedef, 1.0 - exp(-14.0 * dt))
		lam.append(Vector3(l["p"].x, l["p"].y, _lamba_guc[i] * (1.0 + 0.03 * sin(zaman * 9.0 + i * 2.0))))
	var far: Array = []
	for i in 2:
		var a: Dictionary = m.arabalar[i]
		var u := Vector2.from_angle(a["a"])
		var p := (a["p"] as Vector2) + u * 22.0
		far.append(Vector4(p.x, p.y, u.x, u.y))
	for mt: ShaderMaterial in [_zemin_mat, _cisim_mat, _dekor_mat]:
		mt.set_shader_parameter("ortam", _karanlik)
		mt.set_shader_parameter("lamba", lam)
		mt.set_shader_parameter("far", far)


func _mesai_ciz(c: CanvasItem, k: Kayit, m: Mesai) -> void:
	for l: Dictionary in m.lambalar:
		parca(c, "g_daire", (l["p"] as Vector2) + Vector2(5, 7), 0.0, Vector2.ONE * 1.1, Color(0.02, 0.02, 0.06, 0.5))
		parca(c, "lamba", l["p"])
	for q: Dictionary in m.kitler:
		if float(q["omur"]) < 3.0 and fmod(zaman, 0.3) < 0.12:
			continue
		parca(c, "g_kare", (q["p"] as Vector2) + _golge_kay(q["p"], 7.0), 0.0, Vector2(0.75, 0.65), Color(0.02, 0.02, 0.06, 0.5))
		parca(c, "kit", (q["p"] as Vector2) + Vector2(0, sin(zaman * 4.0) * 2.0))
	for r: Dictionary in m.robotlar:
		parca(c, "g_daire", (r["p"] as Vector2) + _golge_kay(r["p"], 7.0), 0.0, Vector2.ONE * float(r["r"]) / 22.0 * _dogma(r), Color(0.02, 0.02, 0.06, 0.55))
	_bitir(c)
	for r: Dictionary in m.robotlar:
		_ayaklar(k, r)
	k.bas(c)
	for r: Dictionary in m.robotlar:
		_robot(c, r)
	_bitir(c)


func _dogma(r: Dictionary) -> float:
	return clampf(1.0 - maxf(0.0, r["dogus"]) / Mesai.DOGUS_SURE, 0.15, 1.0)


func _ayaklar(k: Kayit, r: Dictionary) -> void:
	var p: Vector2 = r["p"]
	var b := float(r["r"]) * _dogma(r)
	var v: Vector2 = r["v"]
	var adim := sin(zaman * 14.0 + p.x * 0.1) * 4.0 * clampf(v.length() / 40.0, 0.0, 1.0)
	var yan := Vector2.from_angle(v.angle()).orthogonal() if v.length() > 5.0 else Vector2.RIGHT
	for s: float in [-1.0, 1.0]:
		var ayak := p + yan * s * b * 0.9 + yan.orthogonal() * adim * s
		k.draw_circle(ayak, b * 0.40, Renk.MUREKKEP)
		k.draw_circle(ayak + Vector2(-0.6, -0.8), b * 0.24, Color(0.42, 0.44, 0.54))


func _robot(c: CanvasItem, r: Dictionary) -> void:
	var p: Vector2 = r["p"]
	var s := _dogma(r)
	var v: Vector2 = r["v"]
	var salla := sin(zaman * 14.0 + p.x * 0.1) * 0.09 * clampf(v.length() / 40.0, 0.0, 1.0)
	if r["tur"] == "makas":
		var keser: bool = float(r["kes_t"]) > 0.0
		var u := v.angle() if not keser else v.angle() + PI / 2.0
		var ac := 0.25 + 0.35 * absf(sin(zaman * (22.0 if keser else 8.0)))
		for y: float in [-1.0, 1.0]:
			parca(c, "bicak", p + Vector2.from_angle(u + ac * y) * 19.0 * s, u + ac * y, Vector2(1.25 * s, 1.1 * s * y))
	var renk := Color(0.72, 0.68, 0.66) if r["tur"] == "kova" and int(r["can"]) == 1 else Color.WHITE
	parca(c, r["tur"], p, salla, Vector2(s, s), renk)
	if r["tur"] == "kova" and int(r["can"]) == 1:
		_bitir(c)
		c.draw_polyline(PackedVector2Array([p + Vector2(-13, -15), p + Vector2(-3, -5), p + Vector2(2, -9), p + Vector2(13, 6)]), Renk.MUREKKEP, 2.6)


## Lambanın can halkası: her can değeri bir kez kurulur.
func _halka(can: int, beyaz: bool) -> ArrayMesh:
	var tam := (dunya as Mesai).lamba_can()
	var ad := tam * 100 + can * 2 + int(beyaz)
	if not _halka_ag.has(ad):
		var oran := float(can) / tam
		var k := Kayit.new()
		k.draw_arc(Vector2.ZERO, 33.0, 0, TAU, 32, Color(Renk.MUREKKEP, 0.75), 8.0, true)
		if can > 0:
			k.draw_arc(Vector2.ZERO, 33.0, -PI / 2.0, -PI / 2.0 + TAU * oran, 32, Color.WHITE if beyaz else Renk.KOTU.lerp(Renk.IYI, clampf(oran * 1.4 - 0.3, 0.0, 1.0)), 5.0, true)
		_halka_ag[ad] = k.ag()
	return _halka_ag[ad]


## Karanlıktan etkilenmeyenler: ampul, can halkası, robot gözleri, doğuş uyarısı, kesme halkası.
func _ust_ciz() -> void:
	if not (dunya is Mesai):
		return
	var u := Kayit.new(_ust)
	var m: Mesai = dunya
	for i in m.lambalar.size():
		var l: Dictionary = m.lambalar[i]
		var p: Vector2 = l["p"]
		var oran := float(l["can"]) / m.lamba_can()
		if oran > 0.0:
			for g: Array in [[30.0, 0.10], [21.0, 0.16], [14.0, 0.3]]:
				u.draw_circle(p, g[0], Color(Renk.LAMBA_ISIK, g[1] * _lamba_guc[i]))
			u.draw_circle(p, 8.5, Renk.LAMBA_ISIK)
			u.draw_circle(p, 5.0, Color.WHITE)
		u.bas(_ust)
		_ust.draw_mesh(_halka(int(l["can"]), float(l["sars"]) > 0.2), null, Transform2D(0.0, p))
	for r: Dictionary in m.robotlar:
		var p: Vector2 = r["p"]
		if float(r["dogus"]) > 0.0:
			u.draw_arc(p, 30.0 * float(r["dogus"]) / Mesai.DOGUS_SURE + 6.0, 0, TAU, 20, Color(Renk.ROBOT_GOZ, 0.8), 3.0)
			continue
		var kova: bool = r["tur"] == "kova"
		var bak := Vector2.ZERO if (r["v"] as Vector2).length() < 1.0 else (r["v"] as Vector2).normalized() * Vector2(2.4, 1.2)
		for s: float in [-1.0, 1.0]:
			var q := p + bak + Vector2((4.6 if kova else 4.4) * s, 3.0 if kova else 1.0)
			u.draw_circle(q, 5.4, Color(Renk.ROBOT_GOZ, 0.28))
			u.draw_circle(q, 2.7, Renk.ROBOT_GOZ)
			u.draw_circle(q + Vector2(-0.6, -0.6), 1.1, Color(1, 0.85, 0.8))
		if float(r["kes_t"]) > 0.0:
			u.draw_arc(p, 24.0, -PI / 2.0, -PI / 2.0 + TAU * float(r["kes_t"]) / Mesai.KESME_SURE, 24, Renk.GERGIN, 5.0)
	u.bas(_ust)
