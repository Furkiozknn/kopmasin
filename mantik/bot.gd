class_name Bot
extends RefCounted
## Sürücü yapay zekâsı. İki iş yapar:
## - takipci: öndeki arabanın izini halat boyunun gerisinden izler (tek kişide ikinci araba);
## - rota: noktadan noktaya sürer (testlerde öndeki araba).

var iz: Array = [] # öndekinin geçtiği noktalar
var rota: Array = []
var sira := 0
var dikkat := 1.0 # 0..1, düşükse savruk sürer
var cesaret := 0.8 # gaz miktarı
var _takili_t := 0.0
var _geri_t := 0.0
var _son := Vector2.ZERO
var _itiyor := false
var gurultu := 0.0 # 0..1: direksiyon titremesi ve ara sıra savrulma
var civata_topla := false # yakındaki cıvataya sapar
var _savrulma_t := 0.0
var _savrulma_yon := 0.0
var _civata_hedef := Vector2.INF
var rng := RandomNumberGenerator.new()
var uzama_sinir := 1000.0 # takılınca geri gitme yalnız halat bundan gevşekse


func _init(c: float = 0.8, d: float = 1.0) -> void:
	cesaret = c
	dikkat = d


static func sur(a: Dictionary, hedef: Vector2, gaz: float) -> Dictionary:
	var p: Vector2 = a["p"]
	var istek := (hedef - p).angle()
	var fark := wrapf(istek - float(a["a"]), -PI, PI)
	var g := {"gaz": gaz, "don": clampf(fark * 2.6, -1.0, 1.0), "fren": false}
	if absf(fark) > 1.3:
		g["gaz"] = gaz * 0.35
	return g


## Rota sürücüsü (öndeki araba). Arkadaşı çok geride kalırsa bekler.
func rota_girdi(d: Dunya, i: int, dt: float) -> Dictionary:
	_uzama_simdi = d.uzama
	var a: Dictionary = d.arabalar[i]
	var o: Dictionary = d.arabalar[1 - i]
	var p: Vector2 = a["p"]
	if sira >= rota.size():
		var br := Dunya._rect(d.bolum["bitis"])
		var dip := Vector2(br.end.x - 35.0, br.get_center().y)
		if br.size.y > br.size.x * 1.5:
			dip = br.get_center()
		if p.distance_to(dip) < 30.0:
			return {"gaz": 0.0, "don": 0.0, "fren": true}
		return sur(a, dip, cesaret * 0.6)
	if rota[sira][0] is String:
		return _savruk(_kasa_it(d, i, dt), dt)
	var h := Vector2(rota[sira][0], rota[sira][1])
	if p.distance_to(h) < 38.0:
		sira += 1
		return rota_girdi(d, i, dt)
	if _lazer_bekle(d, p, h):
		return {"gaz": 0.0, "don": 0.0, "fren": true}
	if civata_topla:
		var c := _civata_bul(d, p)
		if c != Vector2.INF:
			h = c
	var gaz := cesaret
	if d.uzama > 30.0 and o["durum"] == "yol" and (o["v"] as Vector2).length() > 25.0:
		return {"gaz": 0.0, "don": 0.0, "fren": false} # arkadaşı geliyor, bekle
	if d.uzama > 30.0 and o["durum"] == "yol":
		# Arkadaşı takıldı: biraz geri gelip halatı gevşet.
		var gg := sur(a, o["p"], 0.5)
		gg["gaz"] = -0.45
		gg["don"] = -float(gg["don"])
		return gg
	if d.uzama > 18.0 or o["durum"] == "sarkik":
		gaz *= 0.4 # yavaşça çek
	# Boşluk kenarı: halat gergin değilse girme, arkadaşın geri çekmesini bekle.
	var ileri: Vector2 = p + (h - p).normalized() * 34.0
	if a["durum"] == "yol" and d.cukurda(ileri) and d.uzama < 1.0:
		return {"gaz": 0.0, "don": 0.0, "fren": true, "bekliyor": true}
	var g := sur(a, h, gaz)
	_takilma(g, p, dt)
	return _savruk(g, dt)


## Önümüzde lazer var ve ikimiz de geçemeden yanacaksa dur.
func _lazer_bekle(d: Dunya, p: Vector2, h: Vector2) -> bool:
	for l: Array in d.bolum.get("lazerler", []):
		var u := Vector2(l[0], l[1])
		var w := Vector2(l[2], l[3])
		if Geometry2D.segment_intersects_segment(p, p + (h - p).normalized() * minf(110.0, p.distance_to(h)), u, w) != null:
			var s: Array = d.lazer_durum(l)
			if s[0] or float(s[1]) < 2.2:
				return true
	return false


## Savruk sürücü: direksiyon titrer, ara sıra yanlış yöne kırar.
func _savruk(g: Dictionary, dt: float) -> Dictionary:
	if gurultu <= 0.0 or g.get("fren", false):
		return g
	g["don"] = clampf(float(g["don"]) + rng.randf_range(-1.0, 1.0) * gurultu, -1.0, 1.0)
	if _savrulma_t > 0.0:
		_savrulma_t -= dt
		g["don"] = _savrulma_yon
		g["gaz"] = maxf(float(g["gaz"]), 0.8)
	elif rng.randf() < gurultu * 0.35 * dt:
		_savrulma_t = rng.randf_range(0.2, 0.5)
		_savrulma_yon = 1.0 if rng.randf() < 0.5 else -1.0
	return g


## Yakında, düz yoldan ulaşılan alınmamış cıvata (yol çukur ve duvardan geçmemeli).
func _civata_bul(d: Dunya, p: Vector2) -> Vector2:
	if _civata_hedef != Vector2.INF:
		for c: Dictionary in d.civatalar:
			if c["p"] == _civata_hedef and not c["alindi"]:
				return _civata_hedef
		_civata_hedef = Vector2.INF
	var en := 280.0
	for c: Dictionary in d.civatalar:
		if c["alindi"]:
			continue
		var cp: Vector2 = c["p"]
		var dd := p.distance_to(cp)
		if dd >= en:
			continue
		var temiz := true
		for k in range(1, 11):
			var q := p.lerp(cp, k / 10.0)
			if d.cukurda(q):
				temiz = false
				break
			for rc: Rect2 in d.duvarlar():
				if rc.grow(Veri.ARABA_R).has_point(q):
					temiz = false
					break
			if not temiz:
				break
		if temiz:
			en = dd
			_civata_hedef = cp
	return _civata_hedef


## Rota adımı ["kasa", sıra, hx, hy]: kasayı hedefe it.
func _kasa_it(d: Dunya, i: int, dt: float) -> Dictionary:
	var a: Dictionary = d.arabalar[i]
	var p: Vector2 = a["p"]
	var adim_: Array = rota[sira]
	var k: Dictionary = d.kasalar[int(adim_[1])]
	var kp: Vector2 = k["p"]
	var hedef := Vector2(adim_[2], adim_[3])
	if kp.distance_to(hedef) < 26.0 or k.get("dolgu", false) or int(k.get("oturdu", -1)) >= 0:
		sira += 1
		return rota_girdi(d, i, dt)
	var yon := (hedef - kp).normalized()
	var arka := kp - yon * (Veri.KASA_R + Veri.ARABA_R + 14.0)
	var g: Dictionary
	var hiza := (kp - p).normalized().dot(yon)
	var on_yon := Vector2.from_angle(a["a"])
	_itiyor = (kp - p).normalized().dot(on_yon) > 0.75 and hiza > 0.5 and p.distance_to(kp) < 70.0 if _itiyor else hiza > 0.85 and p.distance_to(arka) < 50.0
	if _itiyor:
		# Kasa önde: hedefe doğru sür, kasa arabanın gidişine uyar.
		var duzelt := (hedef - kp).normalized() * 80.0 + (kp - p).normalized() * 30.0
		g = sur(a, kp + duzelt, cesaret * 0.6)
	else:
		# Kasanın çevresinden dolaşıp arkasına geç.
		var hedef_n := arka
		var q := Geometry2D.get_closest_point_to_segment(kp, p, arka)
		if q.distance_to(kp) < Veri.KASA_R + Veri.ARABA_R + 8.0 and p.distance_to(kp) > 10.0:
			var yan := (arka - p).orthogonal().normalized()
			if yan.dot(kp - p) > 0.0:
				yan = -yan
			hedef_n = kp + yan * (Veri.KASA_R + Veri.ARABA_R + 30.0)
		g = sur(a, hedef_n, cesaret * 0.55)
		if p.distance_to(hedef_n) < 70.0:
			g["gaz"] = float(g["gaz"]) * 0.6
	if d.uzama > 18.0:
		g["gaz"] = float(g["gaz"]) * 0.4
	_takilma(g, p, dt)
	return g


## Takipçi: izde, halat boyunun ~%70'i gerideki noktaya gider.
func takip_girdi(d: Dunya, i: int, dt: float) -> Dictionary:
	_uzama_simdi = d.uzama
	uzama_sinir = 6.0 # takipçi halat gerginken geri gitmez (kopartır)
	var a: Dictionary = d.arabalar[i]
	var on: Dictionary = d.arabalar[1 - i]
	var op: Vector2 = on["p"]
	if iz.is_empty() or (iz[iz.size() - 1] as Vector2).distance_to(op) > 10.0:
		iz.append(op)
		if iz.size() > 400:
			iz.pop_front()
	var p: Vector2 = a["p"]
	var uzak := p.distance_to(op)
	# Öndeki boşluk kenarında bekliyor: geri çekip halatı ger.
	var on_ileri: Vector2 = op + Vector2.from_angle(on["a"]) * 34.0
	if a["durum"] == "yol" and on["durum"] == "yol" and (on.get("bekliyor", false) or ((on["v"] as Vector2).length() < 20.0 and d.cukurda(on_ileri))) and d.uzama < 1.0:
		var gg := sur(a, op, 0.6)
		gg["gaz"] = -0.6
		gg["don"] = -float(gg["don"])
		return gg
	if uzak < Veri.HALAT_BOY * 0.55:
		return {"gaz": 0.0, "don": 0.0, "fren": true}
	# İzde, öndekine en yakın noktadan geriye doğru say.
	var hedef := op
	var top := 0.0
	var k := iz.size() - 1
	while k > 0 and top < Veri.HALAT_BOY * 0.6:
		top += (iz[k] as Vector2).distance_to(iz[k - 1])
		k -= 1
	# Takipçiye en yakın iz noktasından başlayıp o hedefe doğru ilerle.
	var en := INF
	var bas := k
	for j in range(maxi(0, k - 60), k + 1):
		var dd := p.distance_to(iz[j])
		if dd < en:
			en = dd
			bas = j
	hedef = iz[mini(bas + 3, iz.size() - 1)]
	if en > 120.0:
		hedef = iz[bas] # izden koptu: en yakın iz noktasına dön
	# Kasalara çarpma: yoldaki kasadan yana kaç.
	for ks: Dictionary in d.kasalar:
		if ks.get("dolgu", false):
			continue
		var kp: Vector2 = ks["p"]
		var f := p - kp
		if f.length() < 75.0 and (hedef - p).dot(kp - p) > 0.0:
			hedef += f.normalized() * 70.0
	var gaz := clampf((uzak - Veri.HALAT_BOY * 0.55) / 60.0, 0.25, 1.0) * dikkat + (1.0 - dikkat) * 0.9
	# Çukur kenarı: halat gerilmeden girme (gerilince sarkar, gevşekse düşer).
	var ileri: Vector2 = p + (hedef - p).normalized() * 34.0
	if a["durum"] == "yol" and d.cukurda(ileri) and uzak < Veri.HALAT_BOY - 3.0 and dikkat > 0.5:
		return {"gaz": 0.0, "don": 0.0, "fren": true}
	if on["durum"] == "sarkik" and a["durum"] == "yol":
		# Arkadaşı sarkıyor: tut; çok gerilirse azıcık bırak.
		if d.uzama > 26.0:
			return sur(a, op, 0.3)
		return {"gaz": 0.0, "don": 0.0, "fren": true}
	var g := sur(a, hedef, gaz)
	_takilma(g, p, dt)
	return _savruk(g, dt)


var _uzama_simdi := 0.0


func _takilma(g: Dictionary, p: Vector2, dt: float) -> void:
	if _geri_t > 0.0:
		_geri_t -= dt
		g["gaz"] = -0.8
		g["don"] = -float(g["don"])
		return
	if g["gaz"] > 0.2 and p.distance_to(_son) < 25.0 * dt:
		_takili_t += dt
		if _takili_t > 0.8 and _uzama_simdi < uzama_sinir:
			_takili_t = 0.0
			_geri_t = 0.6
	else:
		_takili_t = 0.0
	_son = p


## Kontrol noktasından sonra rotada kalınacak yer: kontrol dikdörtgeninin sonrasındaki ilk nokta.
static func rota_bas(b: Dictionary, kontrol: int) -> int:
	if kontrol < 0:
		return 0
	var r: Array = b["kontroller"][kontrol]
	var merkez := Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)
	var rota: Array = b["rota"]
	var en := INF
	var sec := 0
	for i in rota.size():
		if rota[i][0] is String:
			continue
		var dd := merkez.distance_to(Vector2(rota[i][0], rota[i][1]))
		if dd < en:
			en = dd
			sec = i
	return sec
