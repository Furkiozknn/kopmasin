class_name Dunya
extends RefCounted
## Oyun durumu ve kuralları. Girdiden ayrıdır: adim(dt, girdiler) her araba için {"gaz": -1..1, "don": -1..1, "fren": bool}.

var bolum: Dictionary = {}
var bolum_no := 0
var arabalar: Array = [] # {p, v, a, durum ("yol"|"sarkik"|"dustu"), dusme_t, carpma_t}
var kasalar: Array = [] # {p, v}
var civatalar: Array = [] # {p, alindi}
var kollar: Array = [] # {p, uzun, hiz, aci}
var kapilar: Array = [] # {r: Rect2, id, acik}
var plakalar: Array = [] # {r, id, basili}
var t := 0.0 # bölüm süresi
var gerilim := 0.0 # 0..1: kopmaya yakınlık
var uzama := 0.0 # halatın boyundan fazlası (px)
var _gerilim_t := 0.0
var kopma_sayisi := 0
var kopma_kim: Array = [0, 0] # kopmada daha çok çeken araba
var dusme_sayisi := 0
var kontrol := -1 # son geçilen kontrol noktası
var _kontrol_durum: Dictionary = {}
var bitti := false
var halat_carpan := 1.0 # yalnız testte: varsayımsal "sağlam halat" (kopma eşiği çarpanı)
var olaylar: Array = []
var guc: Dictionary = {} # marketten gelen etkiler (Veri.market_guc); boşsa hepsi Veri'deki değerinde


## Marketin değiştirdiği sayı; ürün yoksa verilen değer.
func g(ad: String, temel: float) -> float:
	return float(guc.get(ad, temel))


## Tek seferlik ürün varsa bir tane harcar ve olayını bildirir.
func _harca(ad: String, p: Vector2) -> bool:
	if int(guc.get(ad, 0)) <= 0:
		return false
	guc[ad] = int(guc[ad]) - 1
	olaylar.append({"tur": "harcandi", "ad": ad, "p": p})
	return true


func kur(b: Dictionary, no: int = 0) -> void:
	bolum = b
	bolum_no = no
	t = 0.0
	kopma_sayisi = 0
	kopma_kim = [0, 0]
	dusme_sayisi = 0
	kontrol = -1
	bitti = false
	civatalar = []
	for c: Array in b.get("civatalar", []):
		civatalar.append({"p": Vector2(c[0], c[1]), "alindi": false})
	_baslat(b["baslangic"])
	_kontrol_durum = _anlik()


func _baslat(bas: Array) -> void:
	arabalar = []
	for k in 2:
		var s: Array = bas[k]
		arabalar.append({"p": Vector2(s[0], s[1]), "v": Vector2.ZERO, "a": float(s[2]), "durum": "yol", "dusme_t": 0.0, "carpma_t": 0.0, "kayma": 0.0, "don": 0.0, "gaz": 0.0, "fren": false})
	kasalar = []
	for c: Array in bolum.get("kasalar", []):
		kasalar.append({"p": Vector2(c[0], c[1]), "v": Vector2.ZERO})
	kollar = []
	for c: Array in bolum.get("kollar", []):
		kollar.append({"p": Vector2(c[0], c[1]), "uzun": float(c[2]), "hiz": float(c[3]), "aci": float(c[4]) if c.size() > 4 else 0.0})
	plakalar = []
	for c: Array in bolum.get("plakalar", []):
		plakalar.append({"r": _rect(c[0]), "id": int(c[1]), "basili": false})
	kapilar = []
	for c: Array in bolum.get("kapilar", []):
		kapilar.append({"r": _rect(c[0]), "id": int(c[1]), "acik": false})
	gerilim = 0.0
	uzama = 0.0
	_gerilim_t = 0.0


static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


## Kontrol noktasında kaydedilen durum: araba konumları, kasalar.
func _anlik() -> Dictionary:
	var ar: Array = []
	for a: Dictionary in arabalar:
		ar.append([a["p"].x, a["p"].y, a["a"]])
	var ks: Array = []
	for k: Dictionary in kasalar:
		ks.append([k["p"], k.get("dolgu", false), k.get("oturdu", -1)])
	return {"arabalar": ar, "kasalar": ks}


func _geri_don() -> void:
	var d := _kontrol_durum
	_baslat(d["arabalar"])
	for i in mini(kasalar.size(), (d["kasalar"] as Array).size()):
		kasalar[i]["p"] = d["kasalar"][i][0]
		kasalar[i]["dolgu"] = d["kasalar"][i][1]
		kasalar[i]["oturdu"] = d["kasalar"][i][2]
	olaylar.append({"tur": "basa_don"})


# ---------------------------------------------------------------- adım

func adim(dt: float, girdiler: Array) -> void:
	olaylar = []
	if bitti:
		return
	t += dt
	for k: Dictionary in kollar:
		k["aci"] = float(k["aci"]) + float(k["hiz"]) * dt
	_plakalar()
	for i in 2:
		_araba_adim(i, dt, girdiler[i] if i < girdiler.size() else {})
	_halat(dt)
	if bitti or olaylar.any(func(o: Dictionary) -> bool: return o["tur"] == "koptu"):
		return
	if _lazerler():
		return
	_kasalar_adim(dt)
	_carpismalar()
	_cukurlar(dt)
	_toplama()
	_kontrol_bitis()


func _araba_adim(i: int, dt: float, gd: Dictionary) -> void:
	var a: Dictionary = arabalar[i]
	a["carpma_t"] = maxf(0.0, float(a["carpma_t"]) - dt)
	var ileri := Vector2.from_angle(a["a"])
	var v: Vector2 = a["v"]
	var hiz_ileri := v.dot(ileri)
	var cekis: bool = a["durum"] == "yol"
	var sarkik: bool = a["durum"] == "sarkik"
	var gaz: float = clampf(float(gd.get("gaz", 0.0)), -1.0, 1.0)
	var buz := buzda(a["p"])
	a["buz"] = buz
	if buz:
		gaz *= Veri.BUZ_IVME
	var don: float = clampf(float(gd.get("don", 0.0)), -1.0, 1.0)
	a["don"] = don
	a["gaz"] = gaz
	a["fren"] = bool(gd.get("fren", false)) and cekis
	a["bekliyor"] = bool(gd.get("bekliyor", false))
	a["kol_t"] = maxf(0.0, float(a.get("kol_t", 0.0)) - dt)
	if sarkik:
		# Sarkan araba tekerleriyle kenara tutunur: zayıf çekiş, yavaş dönüş.
		gaz *= g("sarkik_guc", Veri.SARKIK_GUC)
	if cekis or sarkik:
		# Direksiyon hıza bağlı; geri giderken ters döner. Sarkarken hızdan bağımsız, yavaş.
		var oran := clampf(hiz_ileri / 110.0, -1.0, 1.0)
		if sarkik:
			oran = 0.35 * (signf(gaz) if gaz != 0.0 else 1.0)
		elif gaz > 0.0 and don != 0.0 and oran < Veri.DUVAR_DONUS and onu_kapali(a):
			oran = Veri.DUVAR_DONUS # yoksa duran araçta direksiyon hiçbir şey yapmaz, araç duvarda kalırdı
		a["a"] = float(a["a"]) + don * Veri.DONUS * oran * dt
		ileri = Vector2.from_angle(a["a"])
		if gaz > 0.0:
			v += ileri * gaz * Veri.IVME * g("ivme", 1.0) * dt
		elif gaz < 0.0:
			if hiz_ileri > 20.0:
				v += ileri * gaz * Veri.IVME * 1.4 * dt # fren gibi
			else:
				v += ileri * gaz * Veri.GERI_IVME * dt
		if gd.get("fren", false):
			v *= exp(-Veri.FREN * (g("buz_fren", Veri.BUZ_FREN) if buz else 1.0) * dt)
	# Tutuş: yanal hız söner (çukurda tutuş yok).
	hiz_ileri = v.dot(ileri)
	var yanal := v - ileri * hiz_ileri
	a["kayma"] = yanal.length()
	if cekis:
		yanal *= exp(-(g("buz_tutus", Veri.BUZ_TUTUS) if buz else Veri.YANAL_TUTUS) * dt)
		hiz_ileri *= exp(-Veri.SURTUNME * (0.6 if buz else 1.0) * dt)
		hiz_ileri = clampf(hiz_ileri, -Veri.AZAMI_GERI, Veri.AZAMI_HIZ * g("hiz", 1.0))
	elif sarkik:
		yanal *= exp(-2.0 * dt)
		hiz_ileri *= exp(-2.0 * dt)
	else:
		yanal *= exp(-1.0 * dt)
		hiz_ileri *= exp(-1.0 * dt)
	v = ileri * hiz_ileri + yanal
	# Taşıyıcı bant.
	for b: Array in bolum.get("bantlar", []):
		if _rect(b[0]).has_point(a["p"]):
			a["p"] = (a["p"] as Vector2) + Vector2(b[1], b[2]).normalized() * Veri.BANT_HIZ * dt
	a["v"] = v
	a["p"] = (a["p"] as Vector2) + v * dt


## Aracın burnu duvara, kapalı kapıya ya da direğe dayalı mı?
func onu_kapali(a: Dictionary) -> bool:
	var burun := (a["p"] as Vector2) + Vector2.from_angle(a["a"]) * (Veri.ARABA_R + 8.0)
	for r: Rect2 in duvarlar():
		if r.has_point(burun):
			return true
	for d: Array in bolum.get("direkler", []):
		if burun.distance_to(Vector2(d[0], d[1])) < float(d[2]):
			return true
	return false


func buzda(p: Vector2) -> bool:
	for r: Array in bolum.get("buzlar", []):
		if _rect(r).has_point(p):
			return true
	return false


## Lazer [x1, y1, x2, y2, yanık sn, sönük sn, faz]: yanıyor mu ve bu durumun bitmesine kaç saniye var.
func lazer_durum(l: Array) -> Array:
	var tur := float(l[4]) + float(l[5])
	var f := fposmod(t + float(l[6]), tur)
	return [true, float(l[4]) - f] if f < float(l[4]) else [false, tur - f]


## Yanan lazere değen halat kesilir; arabalara zararı yoktur.
func _lazerler() -> bool:
	var pa: Vector2 = arabalar[0]["p"]
	var pb: Vector2 = arabalar[1]["p"]
	for l: Array in bolum.get("lazerler", []):
		if not lazer_durum(l)[0]:
			continue
		var kes: Variant = Geometry2D.segment_intersects_segment(pa, pb, Vector2(l[0], l[1]), Vector2(l[2], l[3]))
		if kes != null:
			kopma_sayisi += 1
			olaylar.append({"tur": "koptu", "lazer": true, "p": kes, "suclu": 0, "pa": pa, "pb": pb})
			_geri_don()
			return true
	return false


func _halat(dt: float) -> void:
	var a: Dictionary = arabalar[0]
	var b: Dictionary = arabalar[1]
	var fark: Vector2 = (b["p"] as Vector2) - (a["p"] as Vector2)
	var d := fark.length()
	uzama = maxf(0.0, d - Veri.HALAT_BOY)
	if uzama <= 0.0 or d < 0.001:
		_gerilim_t = maxf(0.0, _gerilim_t - dt * 2.0)
		gerilim = clampf(_gerilim_t / Veri.KOPMA_SURE, 0.0, 1.0) * 0.5
		return
	var n := fark / d
	var bagil := ((b["v"] as Vector2) - (a["v"] as Vector2)).dot(n)
	var kuvvet := Veri.HALAT_K * uzama + Veri.HALAT_SONUM * maxf(0.0, bagil)
	# Frenleyen araba ağırdır: halatı tutar (çapa).
	var capa := g("capa", Veri.FREN_KUTLE)
	var ma := capa if a.get("fren", false) else 1.0
	var mb := capa if b.get("fren", false) else 1.0
	var saglam := halat_carpan * g("halat", 1.0)
	a["v"] = (a["v"] as Vector2) + n * kuvvet * dt * 2.0 * mb / (ma + mb)
	b["v"] = (b["v"] as Vector2) - n * kuvvet * dt * 2.0 * ma / (ma + mb)
	# Kol çarpması oyuncunun suçu değil: kısa süre kopma birikmez.
	var affet: bool = float(a.get("kol_t", 0.0)) > 0.0 or float(b.get("kol_t", 0.0)) > 0.0
	if affet:
		_gerilim_t = minf(_gerilim_t, Veri.KOPMA_SURE * 0.6)
	elif uzama > Veri.KOPMA_FARK * saglam:
		_gerilim_t += dt
	else:
		_gerilim_t = maxf(0.0, _gerilim_t - dt)
	gerilim = clampf(maxf(_gerilim_t / Veri.KOPMA_SURE, uzama / (Veri.KOPMA_FARK * saglam) * 0.7), 0.0, 1.0)
	if _gerilim_t >= Veri.KOPMA_SURE or uzama > Veri.ANINDA_KOPMA * saglam * (1.5 if affet else 1.0):
		if _harca("yedek", ((a["p"] as Vector2) + (b["p"] as Vector2)) * 0.5):
			_yeniden_bagla(n, d)
			return
		kopma_sayisi += 1
		# Suçlu: halat yönünde arkadaşından daha hızlı uzaklaşan.
		var ca := -(a["v"] as Vector2).dot(n)
		var cb := (b["v"] as Vector2).dot(n)
		var suclu := 0 if ca >= cb else 1
		kopma_kim[suclu] += 1
		olaylar.append({"tur": "koptu", "p": ((a["p"] as Vector2) + (b["p"] as Vector2)) * 0.5, "suclu": suclu, "pa": a["p"], "pb": b["p"]})
		_geri_don()


## Yedek halat: araçlar halat boyuna çekilir, uzaklaşma hızı söner; bölüm başa dönmez.
func _yeniden_bagla(n: Vector2, d: float) -> void:
	var pay := maxf(0.0, d - Veri.HALAT_BOY - 2.0) * 0.5 # hâlâ gergin: sarkan araç düşmesin
	for i in 2:
		var a: Dictionary = arabalar[i]
		var iceri := n if i == 0 else -n
		a["p"] = (a["p"] as Vector2) + iceri * pay
		a["v"] = (a["v"] as Vector2) - iceri * minf(0.0, (a["v"] as Vector2).dot(iceri))
	uzama = 2.0
	gerilim = 0.0
	_gerilim_t = 0.0


func halat_gergin() -> bool:
	return uzama > 2.0


# ---------------------------------------------------------------- çarpışma

func duvarlar() -> Array:
	var sonuc: Array = []
	for r: Array in bolum.get("duvarlar", []):
		sonuc.append(_rect(r))
	for k: Dictionary in kapilar:
		if not k["acik"]:
			sonuc.append(k["r"])
	return sonuc


## Daireyi dikdörtgenden dışarı iter. Dönüş: [yeni konum, normal] ya da normal sıfır.
static func daire_rect(p: Vector2, r: float, rc: Rect2) -> Array:
	var en_yakin := Vector2(clampf(p.x, rc.position.x, rc.end.x), clampf(p.y, rc.position.y, rc.end.y))
	var f := p - en_yakin
	var d := f.length()
	if d >= r:
		return [p, Vector2.ZERO]
	if d < 0.001:
		# Merkez içeride: en kısa kenardan çıkar.
		var sol := p.x - rc.position.x
		var sag := rc.end.x - p.x
		var ust := p.y - rc.position.y
		var alt := rc.end.y - p.y
		var m := minf(minf(sol, sag), minf(ust, alt))
		if m == sol:
			return [Vector2(rc.position.x - r, p.y), Vector2.LEFT]
		if m == sag:
			return [Vector2(rc.end.x + r, p.y), Vector2.RIGHT]
		if m == ust:
			return [Vector2(p.x, rc.position.y - r), Vector2.UP]
		return [Vector2(p.x, rc.end.y + r), Vector2.DOWN]
	var n := f / d
	return [en_yakin + n * r, n]


func _govde_coz(g: Dictionary, r: float, sekme: float) -> void:
	var p: Vector2 = g["p"]
	for rc: Rect2 in duvarlar():
		var s := daire_rect(p, r, rc)
		var n: Vector2 = s[1]
		if n != Vector2.ZERO:
			p = s[0]
			var v: Vector2 = g["v"]
			var vn := v.dot(n)
			if vn < 0.0:
				g["v"] = v - n * vn * (1.0 + sekme)
				if g.has("carpma_t") and vn < -120.0 and g["carpma_t"] <= 0.0:
					g["carpma_t"] = 0.3
					olaylar.append({"tur": "carpti", "p": p, "guc": -vn})
	for d: Array in bolum.get("direkler", []):
		var dp := Vector2(d[0], d[1])
		var rr := float(d[2]) + r
		var f := p - dp
		if f.length() < rr and f.length() > 0.001:
			var n := f.normalized()
			p = dp + n * rr
			var v: Vector2 = g["v"]
			var vn := v.dot(n)
			if vn < 0.0:
				g["v"] = v - n * vn * (1.0 + sekme)
	g["p"] = p


func _carpismalar() -> void:
	for a: Dictionary in arabalar:
		if a["durum"] != "dustu":
			_govde_coz(a, Veri.ARABA_R, 0.3)
	for k: Dictionary in kasalar:
		if not k.get("dolgu", false):
			_govde_coz(k, Veri.KASA_R, 0.1)
	# Araba-araba, araba-kasa, kasa-kasa.
	var govdeler: Array = []
	for a: Dictionary in arabalar:
		govdeler.append([a, Veri.ARABA_R, 1.0, true])
	for k: Dictionary in kasalar:
		if not k.get("dolgu", false):
			govdeler.append([k, Veri.KASA_R, 1000.0 if int(k.get("oturdu", -1)) >= 0 else 2.2, false])
	for i in govdeler.size():
		for j in range(i + 1, govdeler.size()):
			var x: Dictionary = govdeler[i][0]
			var y: Dictionary = govdeler[j][0]
			var f: Vector2 = (y["p"] as Vector2) - (x["p"] as Vector2)
			var rr: float = govdeler[i][1] + govdeler[j][1]
			var d := f.length()
			if d < rr and d > 0.001:
				var n := f / d
				var mx: float = govdeler[i][2]
				var my: float = govdeler[j][2]
				var pay := (rr - d)
				x["p"] = (x["p"] as Vector2) - n * pay * my / (mx + my)
				y["p"] = (y["p"] as Vector2) + n * pay * mx / (mx + my)
				var bagil := ((y["v"] as Vector2) - (x["v"] as Vector2)).dot(n)
				if bagil < 0.0:
					var imp := -bagil * 1.2 / (1.0 / mx + 1.0 / my)
					x["v"] = (x["v"] as Vector2) - n * imp / mx
					y["v"] = (y["v"] as Vector2) + n * imp / my
					# Araba kasayı kepçe gibi iter: kasa arabanın gidişine uyar.
					if govdeler[i][3] and not govdeler[j][3]:
						y["v"] = (y["v"] as Vector2).lerp((x["v"] as Vector2) * 1.05, 0.6)
					elif govdeler[j][3] and not govdeler[i][3]:
						x["v"] = (x["v"] as Vector2).lerp((y["v"] as Vector2) * 1.05, 0.6)
	# Döner kollar: çarpan itilir (ölüm yok).
	for k: Dictionary in kollar:
		var u := Vector2.from_angle(k["aci"]) * float(k["uzun"])
		var s0: Vector2 = (k["p"] as Vector2) - u
		var s1: Vector2 = (k["p"] as Vector2) + u
		for g: Array in govdeler:
			var b: Dictionary = g[0]
			var q := Geometry2D.get_closest_point_to_segment(b["p"], s0, s1)
			var f: Vector2 = (b["p"] as Vector2) - q
			var r: float = g[1] + 8.0
			if f.length() < r:
				var n := f.normalized() if f.length() > 0.001 else Vector2.UP
				b["p"] = q + n * r
				var vn := (b["v"] as Vector2).dot(n)
				if vn < Veri.KOL_ITIS:
					b["v"] = (b["v"] as Vector2) + n * (Veri.KOL_ITIS - vn)
				if b.has("kol_t"):
					b["kol_t"] = 0.8
				if b.has("carpma_t") and b["carpma_t"] <= 0.0:
					b["carpma_t"] = 0.4
					olaylar.append({"tur": "kol", "p": b["p"]})
	# Gergin halat kasaları süpürür.
	if uzama > -12.0 and arabalar[0]["p"].distance_to(arabalar[1]["p"]) > Veri.HALAT_BOY * 0.9:
		var s0: Vector2 = arabalar[0]["p"]
		var s1: Vector2 = arabalar[1]["p"]
		for k: Dictionary in kasalar:
			if k.get("dolgu", false) or int(k.get("oturdu", -1)) >= 0:
				continue
			var q := Geometry2D.get_closest_point_to_segment(k["p"], s0, s1)
			if q == s0 or q == s1:
				continue
			var f: Vector2 = (k["p"] as Vector2) - q
			if f.length() < Veri.KASA_R + 3.0:
				var n := f.normalized() if f.length() > 0.001 else (s1 - s0).orthogonal().normalized()
				k["p"] = q + n * (Veri.KASA_R + 3.0)
				var orta: Vector2 = ((arabalar[0]["v"] as Vector2) + (arabalar[1]["v"] as Vector2)) * 0.5
				var vn := orta.dot(n)
				if vn > 0.0:
					k["v"] = (k["v"] as Vector2) + n * (vn - (k["v"] as Vector2).dot(n)) * 0.8
				for a: Dictionary in arabalar:
					a["v"] = (a["v"] as Vector2) * 0.985 # kasa yükü


func _kasalar_adim(dt: float) -> void:
	for k: Dictionary in kasalar:
		if k.get("dolgu", false):
			continue
		if int(k.get("oturdu", -1)) >= 0:
			# Plakaya oturan kasa ortaya kayar ve orada kalır.
			k["v"] = Vector2.ZERO
			k["p"] = (k["p"] as Vector2).move_toward((plakalar[int(k["oturdu"])]["r"] as Rect2).get_center(), 90.0 * dt)
			continue
		for b: Array in bolum.get("bantlar", []):
			if _rect(b[0]).has_point(k["p"]):
				k["p"] = (k["p"] as Vector2) + Vector2(b[1], b[2]).normalized() * Veri.BANT_HIZ * dt
		k["v"] = (k["v"] as Vector2) * exp(-(Veri.BUZ_KASA if buzda(k["p"]) else Veri.KASA_SURTUNME) * dt)
		k["p"] = (k["p"] as Vector2) + (k["v"] as Vector2) * dt
		if cukurda(k["p"]):
			# Kasa çukura düşerse çukuru doldurur: üstünden geçilir.
			k["dolgu"] = true
			k["v"] = Vector2.ZERO
			if _serbest_kasa() < _bos_plaka():
				# Plakalar için kasa kalmazdı: kasa başladığı yere döner (oyun kilitlenmesin).
				k["dolgu"] = false
				var bas: Array = bolum["kasalar"][kasalar.find(k)]
				k["p"] = Vector2(bas[0], bas[1])
				olaylar.append({"tur": "kasa_dondu", "p": k["p"]})
			else:
				olaylar.append({"tur": "dolgu", "p": k["p"]})


func _serbest_kasa() -> int:
	var n := 0
	for k: Dictionary in kasalar:
		if not k.get("dolgu", false) and int(k.get("oturdu", -1)) < 0:
			n += 1
	return n


func _bos_plaka() -> int:
	var n := plakalar.size()
	for k: Dictionary in kasalar:
		if int(k.get("oturdu", -1)) >= 0:
			n -= 1
	return n


# ---------------------------------------------------------------- çukur

func cukurda(p: Vector2) -> bool:
	for c: Array in bolum.get("cukurlar", []):
		if _rect(c).has_point(p):
			for k: Array in bolum.get("kopruler", []):
				if _rect(k).has_point(p):
					return false
			for k: Dictionary in kasalar:
				if k.get("dolgu", false) and p.distance_to(k["p"]) < Veri.KASA_R + 26.0:
					return false
			return true
	return false


func _cukurlar(dt: float) -> void:
	for i in 2:
		var a: Dictionary = arabalar[i]
		var o: Dictionary = arabalar[1 - i]
		if not cukurda(a["p"]):
			if a["durum"] == "sarkik":
				a["durum"] = "yol"
				olaylar.append({"tur": "kurtuldu", "i": i})
			a["dusme_t"] = 0.0
			if guc.has("emniyet") and not cukurda((a["p"] as Vector2) + (a["v"] as Vector2).normalized() * 22.0):
				a["saglam"] = a["p"]
			continue
		var tutuyor: bool = o["durum"] == "yol" and (a["p"] as Vector2).distance_to(o["p"]) >= Veri.HALAT_BOY - 6.0
		if tutuyor:
			if a["durum"] != "sarkik":
				olaylar.append({"tur": "sarkti", "i": i})
			a["durum"] = "sarkik"
			a["dusme_t"] = 0.0
			# Çukur sarkanı aşağı (arkadaşından uzağa) çeker.
			var n: Vector2 = ((a["p"] as Vector2) - (o["p"] as Vector2)).normalized()
			a["v"] = (a["v"] as Vector2) + n * Veri.SARKMA_CEKIS * dt
		else:
			a["durum"] = "sarkik" if a["durum"] == "sarkik" else "yol"
			a["dusme_t"] = float(a["dusme_t"]) + dt
			if a["dusme_t"] >= g("dusme", Veri.DUSME_SURE):
				if a.has("saglam") and _harca("emniyet", a["p"]):
					a["p"] = a["saglam"]
					a["v"] = Vector2.ZERO
					a["durum"] = "yol"
					a["dusme_t"] = 0.0
					continue
				dusme_sayisi += 1
				olaylar.append({"tur": "dustu", "i": i, "p": a["p"], "a": a["a"]})
				_geri_don()
				return


# ---------------------------------------------------------------- plaka, kapı, toplama, bitiş

func _plakalar() -> void:
	# Kapı, kendi kimliğindeki bütün plakalar basılıyken açılır.
	var acik_id := {}
	var eksik_id := {}
	for pi in plakalar.size():
		var pl: Dictionary = plakalar[pi]
		var bas := false
		for a: Dictionary in arabalar:
			if (pl["r"] as Rect2).has_point(a["p"]):
				bas = true
		for k: Dictionary in kasalar:
			if (pl["r"] as Rect2).has_point(k["p"]):
				bas = true
				if int(k.get("oturdu", -1)) < 0 and (pl["r"] as Rect2).grow(-12).has_point(k["p"]):
					k["oturdu"] = pi
					olaylar.append({"tur": "oturdu", "p": (pl["r"] as Rect2).get_center()})
		if bas and not pl["basili"]:
			olaylar.append({"tur": "plaka", "p": (pl["r"] as Rect2).get_center()})
		pl["basili"] = bas
		if bas:
			acik_id[pl["id"]] = true
		else:
			eksik_id[pl["id"]] = true
	for k: Dictionary in kapilar:
		var acik: bool = acik_id.has(k["id"]) and not eksik_id.has(k["id"])
		if acik != k["acik"]:
			olaylar.append({"tur": "kapi_acildi" if acik else "kapi_kapandi", "p": (k["r"] as Rect2).get_center()})
		k["acik"] = acik


func _toplama() -> void:
	for c: Dictionary in civatalar:
		if c["alindi"]:
			continue
		for a: Dictionary in arabalar:
			if (a["p"] as Vector2).distance_to(c["p"]) < Veri.ARABA_R + 12.0 + g("miknatis", 0.0):
				c["alindi"] = true
				olaylar.append({"tur": "civata", "p": c["p"]})
				break


func ikisi_icinde(r: Rect2) -> bool:
	return r.has_point(arabalar[0]["p"]) and r.has_point(arabalar[1]["p"])


func _kontrol_bitis() -> void:
	var ks: Array = bolum.get("kontroller", [])
	for i in ks.size():
		if i > kontrol and ikisi_icinde(_rect(ks[i])):
			kontrol = i
			_kontrol_durum = _anlik()
			olaylar.append({"tur": "kontrol", "p": _rect(ks[i]).get_center()})
	if ikisi_icinde(_rect(bolum["bitis"])):
		bitti = true
		olaylar.append({"tur": "bitti"})


func alinan_civata() -> int:
	var n := 0
	for c: Dictionary in civatalar:
		if c["alindi"]:
			n += 1
	return n


## Süre yıldızının sınırı (fazla mesai fişi uzatır).
func hedef() -> float:
	return float(bolum.get("hedef_sn", 60.0)) + g("ek_sure", 0.0)


## Bölüm yıldızları: bitirmek 1, süre hedefi 1, bütün cıvatalar 1.
func yildiz() -> int:
	var y := 1
	if t <= hedef():
		y += 1
	if alinan_civata() == civatalar.size():
		y += 1
	return y
