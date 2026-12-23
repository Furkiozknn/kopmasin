class_name Mesai
extends Dunya
## Gece Mesaisi: tek ekranlık şantiyede üç lamba var, kaçak robotlar lambaları kemirir. Silah halattır: gergin ve hızlı
## halat robotu biçer. Araba fiziği ve halat Dunya'dan gelir; burada lambalar, robotlar, dalgalar ve puan var.

const ALAN := Vector2(1240, 760)
const LAMBA_CAN := 10
const LAMBA_R := 24.0
const KEMIRME := 3.2 # robot lambaya bu aralıkla bir hasar verir
const BAGLANMA := 1.6 # kopan halat bu kadar sonra yeniden bağlanır
const BICME_HIZ := 80.0 # halat noktasının robota doğru en az hızı (px/s)
const BICME_BOY := 95.0 # iki araba bundan yakınsa halat gevşektir, biçmez
const EZME_HIZ := 120.0 # makası arabayla ezmek için
const SILKME_HIZ := 170.0 # halata tutunan makası savurmak için
const KESME_SURE := 1.3
const KOMBO_SURE := 1.6
const DOGUS_SURE := 0.9
const EN_COK := 34 # aynı anda alandaki robot
const TUR := {
	"kacak": {"r": 13.0, "hiz": 62.0, "can": 1, "puan": 10},
	"kova": {"r": 20.0, "hiz": 44.0, "can": 2, "puan": 30},
	"makas": {"r": 13.0, "hiz": 74.0, "can": 1, "puan": 25},
}

var robotlar: Array = [] # {tur, p, v, r, can, dogus, vur_t, kes_t}
var lambalar: Array = [] # {p, can, sars}
var halatsiz_t := 0.0 # >0: halat kopuk, biçmez
var puan := 0
var dalga := 0
var bicilen := 0
var kombo := 0
var en_kombo := 0
var kombo_t := 0.0
var kitler: Array = [] # {p, omur}
var rng := RandomNumberGenerator.new()
var _sira: Array = [] # bu dalgada doğacak türler
var _dogus_t := 0.0
var _ara_t := 2.0 # dalga arası


static func alan_verisi() -> Dictionary:
	var g := ALAN.x
	var y := ALAN.y
	return {
		"ad": "Gece Mesaisi", "ipucu": "Lambaları koruyun: halatı gerip robotların üstünden hızla süpürün.",
		"boyut": [g, y], "baslangic": [[g * 0.5 - 60, y * 0.42, -PI / 2.0], [g * 0.5 + 60, y * 0.42, -PI / 2.0]],
		"duvarlar": [[0, 0, g, 20], [0, y - 20, g, 20], [0, 0, 20, y], [g - 20, 0, 20, y]],
		"direkler": [[150, y - 150, 20], [g - 150, y - 150, 20]],
		"lambalar": [[290, 260], [g - 290, 260], [g * 0.5, y - 190]],
	}


func basla(tohum: int) -> void:
	rng.seed = tohum
	kur(alan_verisi(), 0)
	lambalar = []
	for l: Array in bolum["lambalar"]:
		lambalar.append({"p": Vector2(l[0], l[1]), "can": lamba_can(), "sars": 0.0, "sok_t": 0.0})


func adim(dt: float, girdiler: Array) -> void:
	olaylar = []
	if bitti:
		return
	t += dt
	for l: Dictionary in lambalar:
		l["sars"] = maxf(0.0, float(l["sars"]) - dt)
		l["sok_t"] = maxf(0.0, float(l["sok_t"]) - dt)
	for i in 2:
		_araba_adim(i, dt, girdiler[i] if i < girdiler.size() else {})
	if halatsiz_t > 0.0:
		halatsiz_t -= dt
		uzama = 0.0
		gerilim = 0.0
		if halatsiz_t <= 0.0:
			# Bağlanma anı: arabalar uzaktaysa birbirine çekilmiş başlar, hemen yeniden kopmaz.
			var f: Vector2 = (arabalar[1]["p"] as Vector2) - (arabalar[0]["p"] as Vector2)
			if f.length() > Veri.HALAT_BOY:
				halatsiz_t = 0.05
				for i in 2:
					arabalar[i]["p"] = (arabalar[i]["p"] as Vector2) + f.normalized() * (420.0 * dt if i == 0 else -420.0 * dt)
			else:
				olaylar.append({"tur": "baglandi", "p": ((arabalar[0]["p"] as Vector2) + (arabalar[1]["p"] as Vector2)) * 0.5})
	else:
		_halat(dt)
	_carpismalar()
	_lamba_carpisma()
	_dalga_adim(dt)
	_robot_adim(dt)
	_kit_adim(dt)
	kombo_t -= dt
	if kombo_t <= 0.0:
		kombo = 0


## Halat kopunca bölüm başa dönmez: kombo gider, halat kısa süre yok olur, sonra yeniden bağlanır.
func _geri_don() -> void:
	halatsiz_t = BAGLANMA * g("baglanma", 1.0)
	uzama = 0.0
	gerilim = 0.0
	_gerilim_t = 0.0
	if not guc.has("baglanma"):
		kombo = 0
	for r: Dictionary in robotlar:
		r["kes_t"] = 0.0


func lamba_can() -> int:
	return LAMBA_CAN + int(g("lamba", 0.0))


func acik_lamba() -> int:
	var n := 0
	for l: Dictionary in lambalar:
		if int(l["can"]) > 0:
			n += 1
	return n


## Toplam ışık: 0..1 (görünümün karanlığı buna bağlı).
func isik() -> float:
	var n := 0
	for l: Dictionary in lambalar:
		n += int(l["can"])
	return float(n) / (lamba_can() * maxi(1, lambalar.size()))


func _lamba_carpisma() -> void:
	for l: Dictionary in lambalar:
		for a: Dictionary in arabalar:
			var f: Vector2 = (a["p"] as Vector2) - (l["p"] as Vector2)
			var en := LAMBA_R + Veri.ARABA_R
			if f.length() < en and f.length() > 0.01:
				var n := f.normalized()
				a["p"] = (l["p"] as Vector2) + n * en
				var vn := (a["v"] as Vector2).dot(n)
				if vn < 0.0:
					a["v"] = (a["v"] as Vector2) - n * vn * 1.2


# ---------------------------------------------------------------- dalgalar

static func dalga_listesi(n: int) -> Array:
	var l: Array = []
	for k in 3 + n * 2:
		l.append("kacak")
	for k in (n - 1) / 2:
		l.append("kova")
	if n >= 2:
		for k in 1 + (n - 2) / 2:
			l.append("makas")
	return l


func _dalga_adim(dt: float) -> void:
	if _sira.is_empty() and robotlar.is_empty():
		_ara_t -= dt
		if _ara_t > 0.0:
			return
		dalga += 1
		_ara_t = 2.6
		_sira = dalga_listesi(dalga)
		# Karıştır (tohumlu).
		for i in range(_sira.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var g: String = _sira[i]
			_sira[i] = _sira[j]
			_sira[j] = g
		_dogus_t = 0.4
		if dalga > 1:
			puan += 25 * (dalga - 1)
			# Dalga arasında yanan lambalar biraz toparlanır; sönen lamba yalnız tamir kitiyle yanar.
			for l: Dictionary in lambalar:
				if int(l["can"]) > 0:
					l["can"] = mini(lamba_can(), int(l["can"]) + 3)
			if dalga % 2 == 1:
				kitler.append({"p": Vector2(rng.randf_range(420, ALAN.x - 420), rng.randf_range(160, 420)), "omur": 14.0})
		olaylar.append({"tur": "dalga", "n": dalga, "p": ALAN * 0.5})
		return
	_dogus_t -= dt
	if _dogus_t <= 0.0 and not _sira.is_empty() and robotlar.size() < EN_COK:
		_dogus_t = maxf(0.22, 0.95 - dalga * 0.055)
		dogur(_sira.pop_back(), _kenar_nokta())


func _kenar_nokta() -> Vector2:
	var en := Vector2.ZERO
	var en_d := -1.0
	# Üç adaydan lambalara en uzak olanı: dibinde doğmasın.
	for k in 3:
		var p := Vector2(rng.randf_range(60, ALAN.x - 60), 44.0 if rng.randf() < 0.5 else ALAN.y - 44.0)
		if rng.randf() < 0.4:
			p = Vector2(44.0 if rng.randf() < 0.5 else ALAN.x - 44.0, rng.randf_range(60, ALAN.y - 60))
		var d := INF
		for l: Dictionary in lambalar:
			d = minf(d, p.distance_to(l["p"]))
		if d > en_d:
			en_d = d
			en = p
	return en


func dogur(tur: String, p: Vector2) -> Dictionary:
	var v: Dictionary = TUR[tur]
	var r := {"tur": tur, "p": p, "v": Vector2.ZERO, "r": v["r"], "can": v["can"], "dogus": DOGUS_SURE, "vur_t": 0.0, "kes_t": 0.0, "kemir_t": 0.0, "hiz": float(v["hiz"]) * minf(1.55, 1.0 + 0.035 * dalga)}
	robotlar.append(r)
	return r


# ---------------------------------------------------------------- robotlar

func _robot_adim(dt: float) -> void:
	var s0: Vector2 = arabalar[0]["p"]
	var s1: Vector2 = arabalar[1]["p"]
	var boy := s0.distance_to(s1)
	for i in robotlar.size():
		var r: Dictionary = robotlar[i]
		if float(r["dogus"]) > 0.0:
			r["dogus"] = float(r["dogus"]) - dt
			continue
		r["vur_t"] = maxf(0.0, float(r["vur_t"]) - dt)
		var p: Vector2 = r["p"]
		var q := Geometry2D.get_closest_point_to_segment(p, s0, s1)
		var makas: bool = r["tur"] == "makas"
		var lamba := _yakin_lamba(p)
		var hedef: Vector2 = lamba["p"]
		if makas and halatsiz_t <= 0.0:
			hedef = s0.lerp(s1, clampf(_oran(q, s0, s1), 0.3, 0.7))
		var istek := (hedef - p).normalized() * float(r["hiz"])
		for j in robotlar.size():
			if j != i:
				var f: Vector2 = p - (robotlar[j]["p"] as Vector2)
				var en := float(r["r"]) + float(robotlar[j]["r"]) + 4.0
				if f.length_squared() < en * en and f.length_squared() > 0.01:
					istek += f.normalized() * 60.0
		if float(r["kes_t"]) > 0.0 and makas:
			istek = Vector2.ZERO
		r["v"] = (r["v"] as Vector2).lerp(istek, 1.0 - exp((-2.0 if float(r["vur_t"]) > 0.0 else -7.0) * dt))
		r["p"] = p + (r["v"] as Vector2) * dt
		_govde_coz(r, r["r"], 0.4)
		if halatsiz_t <= 0.0:
			_halat_robot(r, s0, s1, boy, dt)
		if int(r["can"]) > 0:
			_araba_robot(r)
		r["p"] = (r["p"] as Vector2).clamp(Vector2(34, 34), ALAN - Vector2(34, 34))
		if int(r["can"]) > 0:
			_kemir(r, lamba, dt)
		if bitti:
			return
	robotlar = robotlar.filter(func(x: Dictionary) -> bool: return int(x["can"]) > 0)


func _yakin_lamba(p: Vector2) -> Dictionary:
	var en := INF
	var s := {}
	for l: Dictionary in lambalar:
		var d := p.distance_squared_to(l["p"])
		if int(l["can"]) > 0 and d < en:
			en = d
			s = l
	return s if not s.is_empty() else lambalar[0]


func _kemir(r: Dictionary, l: Dictionary, dt: float) -> void:
	var f: Vector2 = (r["p"] as Vector2) - (l["p"] as Vector2)
	var en := LAMBA_R + float(r["r"])
	if f.length() < en:
		r["p"] = (l["p"] as Vector2) + (f.normalized() if f.length() > 0.01 else Vector2.UP) * en
	if f.length() > en + 6.0 or int(l["can"]) <= 0:
		return
	r["kemir_t"] = float(r["kemir_t"]) + dt
	if float(r["kemir_t"]) < KEMIRME:
		return
	r["kemir_t"] = 0.0
	l["can"] = maxi(0, int(l["can"]) - (2 if r["tur"] == "kova" else 1))
	l["sars"] = 0.4
	olaylar.append({"tur": "kemirdi", "p": l["p"]})
	if guc.has("sok") and float(l["sok_t"]) <= 0.0:
		_sok(l)
	if int(l["can"]) == 0 and _harca("kit", l["p"]):
		l["can"] = 5
	if int(l["can"]) == 0:
		olaylar.append({"tur": "lamba_sondu", "p": l["p"]})
		if acik_lamba() == 0:
			bitti = true
			olaylar.append({"tur": "mesai_bitti"})


## Kıvılcımlı lamba: yanındaki robotları savurur, ısırık sayaçları baştan başlar.
func _sok(l: Dictionary) -> void:
	l["sok_t"] = g("sok", 5.0)
	for r: Dictionary in robotlar:
		var f: Vector2 = (r["p"] as Vector2) - (l["p"] as Vector2)
		if f.length() < 110.0 and float(r["dogus"]) <= 0.0:
			r["v"] = f.normalized() * 420.0
			r["vur_t"] = 0.5
			r["kemir_t"] = 0.0
	olaylar.append({"tur": "sok", "p": l["p"]})


static func _oran(q: Vector2, a: Vector2, b: Vector2) -> float:
	var d := a.distance_to(b)
	return 0.5 if d < 1.0 else a.distance_to(q) / d


func _halat_robot(r: Dictionary, s0: Vector2, s1: Vector2, boy: float, dt: float) -> void:
	var p: Vector2 = r["p"]
	var q := Geometry2D.get_closest_point_to_segment(p, s0, s1)
	var oran := _oran(q, s0, s1)
	var f := p - q
	if f.length() > float(r["r"]) + 6.0 or oran < 0.06 or oran > 0.94:
		r["kes_t"] = maxf(0.0, float(r["kes_t"]) - dt * 2.0)
		return
	var n := f.normalized() if f.length() > 0.01 else (s1 - s0).orthogonal().normalized()
	var hv: Vector2 = (arabalar[0]["v"] as Vector2).lerp(arabalar[1]["v"], oran)
	if boy > BICME_BOY and float(r["vur_t"]) <= 0.0 and hv.dot(n) - (r["v"] as Vector2).dot(n) * 0.5 > BICME_HIZ * g("bicme", 1.0):
		for a: Dictionary in arabalar:
			a["v"] = (a["v"] as Vector2) * (0.9 if r["tur"] == "kova" else 0.98)
		_vur(r, n)
		return
	if r["tur"] == "makas":
		# Halata tutunup keser; halat hızla savrulursa kopup dağılır.
		if hv.length() > SILKME_HIZ * g("bicme", 1.0) and boy > BICME_BOY:
			_vur(r, n)
			return
		if float(r["kes_t"]) <= 0.0:
			olaylar.append({"tur": "makas_tuttu", "p": p})
		r["kes_t"] = float(r["kes_t"]) + dt
		r["p"] = q + n * 4.0
		if float(r["kes_t"]) >= KESME_SURE * g("kesme", 1.0):
			if _harca("yedek", q):
				r["can"] = 0
				return
			kopma_sayisi += 1
			olaylar.append({"tur": "makas_kesti", "p": q})
			r["can"] = 0
			_geri_don()
	elif boy > BICME_BOY:
		# Yavaş halat robotu yalnız iter.
		r["p"] = q + n * (float(r["r"]) + 6.0)


func _vur(r: Dictionary, n: Vector2) -> void:
	r["can"] = int(r["can"]) - 1
	if int(r["can"]) > 0:
		r["v"] = n * 330.0
		r["vur_t"] = 0.45
		olaylar.append({"tur": "robot_sarsildi", "p": r["p"]})
		return
	bicilen += 1
	kombo += 1
	kombo_t = KOMBO_SURE
	en_kombo = maxi(en_kombo, kombo)
	var kazanc := int(TUR[r["tur"]]["puan"]) * mini(kombo, 8)
	puan += kazanc
	olaylar.append({"tur": "bicildi", "p": r["p"], "n": n, "robot": r["tur"], "puan": kazanc, "kombo": kombo})


func _araba_robot(r: Dictionary) -> void:
	for i in 2:
		var a: Dictionary = arabalar[i]
		var f: Vector2 = (r["p"] as Vector2) - (a["p"] as Vector2)
		var en := Veri.ARABA_R + float(r["r"])
		if f.length() >= en:
			continue
		var n := f.normalized() if f.length() > 0.01 else Vector2.UP
		if r["tur"] == "makas" and (a["v"] as Vector2).length() > EZME_HIZ:
			_vur(r, n)
			return
		# Araba robotu yalnız iter; ağır kova arabayı yavaşlatır.
		r["p"] = (a["p"] as Vector2) + n * en
		var vn := (a["v"] as Vector2).dot(n)
		if vn > 0.0:
			r["v"] = (r["v"] as Vector2) + n * vn * (0.25 if r["tur"] == "kova" else 0.6)
			a["v"] = (a["v"] as Vector2) - n * vn * (0.25 if r["tur"] == "kova" else 0.05)


func _kit_adim(dt: float) -> void:
	for k: Dictionary in kitler:
		k["omur"] = float(k["omur"]) - dt
		for a: Dictionary in arabalar:
			if float(k["omur"]) > 0.0 and (a["p"] as Vector2).distance_to(k["p"]) < Veri.ARABA_R + 18.0:
				k["omur"] = 0.0
				var zayif: Dictionary = lambalar[0]
				for l: Dictionary in lambalar:
					if int(l["can"]) < int(zayif["can"]):
						zayif = l
				if int(zayif["can"]) < lamba_can():
					zayif["can"] = mini(lamba_can(), int(zayif["can"]) + 5)
				else:
					puan += 50
				olaylar.append({"tur": "tamir", "p": k["p"]})
	kitler = kitler.filter(func(k: Dictionary) -> bool: return float(k["omur"]) > 0.0)


func kalan_robot() -> int:
	return robotlar.size() + _sira.size()


# ---------------------------------------------------------------- sürücüler

## Tek kişide yardımcı: oyuncunun yanında, halat gerilecek kadar uzakta koşar; halat arada kanat gibi süpürür.
static func kanat_girdi(d: Mesai, i: int) -> Dictionary:
	var a: Dictionary = d.arabalar[i]
	var o: Dictionary = d.arabalar[1 - i]
	var p: Vector2 = a["p"]
	var op: Vector2 = o["p"]
	var ov: Vector2 = o["v"]
	var yon := ov.normalized() if ov.length() > 40.0 else Vector2.from_angle(o["a"])
	var yan := yon.orthogonal()
	if yan.dot(p - op) < 0.0:
		yan = -yan
	var hedef := op + yan * (Veri.HALAT_BOY - 14.0) + ov * 0.35
	# Alan dışına taşan hedefi öteki yana al.
	var ic := Rect2(Vector2(50, 50), ALAN - Vector2(100, 100))
	if not ic.has_point(hedef):
		hedef = hedef.clamp(ic.position, ic.end)
	for k: Array in d.bolum["direkler"]:
		var dp := Vector2(k[0], k[1])
		var q := Geometry2D.get_closest_point_to_segment(dp, p, hedef)
		if q.distance_to(dp) < 48.0 and p.distance_to(dp) < 150.0:
			hedef = dp + ((q - dp).normalized() if q.distance_to(dp) > 1.0 else yan) * 75.0
	var uzak := p.distance_to(hedef)
	var g := Bot.sur(a, hedef, clampf(uzak / 90.0, 0.0, 1.0))
	if uzak < 26.0 and ov.length() < 40.0:
		g = {"gaz": 0.0, "don": 0.0, "fren": true}
	if d.uzama > 22.0:
		g = _gevset(a, op)
	return _kurtul(a, g)


## Burnunu duvara dayayıp kaldıysa kısa süre direksiyonu kırıp geri çıkar.
static func _kurtul(a: Dictionary, g: Dictionary) -> Dictionary:
	var dt := 1.0 / 60.0
	var geri := float(a.get("geri_t", 0.0))
	if geri > 0.0:
		a["geri_t"] = geri - dt
		return {"gaz": -1.0, "don": float(a["geri_don"]), "fren": false}
	var takili := absf(float(g["gaz"])) > 0.2 and (a["v"] as Vector2).length() < 22.0
	a["takili_t"] = float(a.get("takili_t", 0.0)) + dt if takili else 0.0
	if float(a["takili_t"]) > 0.4:
		a["takili_t"] = 0.0
		a["geri_t"] = 0.6
		a["geri_don"] = -1.0 if float(g["don"]) > 0.0 else 1.0
	return g


## Halat çok gerildi: arkadaşa doğru gel; ona arkası dönükse geri vites (duran araba direksiyonla dönemez).
static func _gevset(a: Dictionary, op: Vector2) -> Dictionary:
	if Vector2.from_angle(a["a"]).dot((op - (a["p"] as Vector2)).normalized()) < 0.0:
		return {"gaz": -0.8, "don": 0.0, "fren": false}
	return Bot.sur(a, op, 0.9)


## Test oyuncusu: tehlikeli robotu seçer, yanından geçip gider; halat arkasından süpürür. dikkat 0..1.
## Seçtiği geçişi bitirmeden hedef değiştirmez (insan gibi; yoksa robotun çevresinde döner durur).
static func avci_girdi(d: Mesai, i: int, dikkat: float, r2: RandomNumberGenerator) -> Dictionary:
	var a: Dictionary = d.arabalar[i]
	var op: Vector2 = d.arabalar[1 - i]["p"]
	var p: Vector2 = a["p"]
	if d.uzama > 34.0:
		return _gevset(a, op)
	var hedef: Vector2 = a.get("av", p)
	var kalan := float(a.get("av_t", 0.0)) - 1.0 / 60.0
	if kalan <= 0.0 or p.distance_to(hedef) < 45.0:
		kalan = 2.2 - dikkat * 0.7
		var en := INF
		var hp := ALAN * 0.5 + Vector2(cos(d.t * 0.8), sin(d.t * 0.8)) * Vector2(330, 190)
		for r: Dictionary in d.robotlar:
			var rp: Vector2 = r["p"]
			var lamba: float = rp.distance_to(d._yakin_lamba(rp)["p"])
			var dd := p.distance_to(rp) + lamba * dikkat * 0.9 + (0.0 if p.distance_to(rp) > 110.0 else 160.0)
			if dd < en:
				en = dd
				hp = rp
		for k: Dictionary in d.kitler:
			if p.distance_to(k["p"]) < 200.0 + 400.0 * dikkat:
				hp = k["p"]
				en = -1.0
		var ileri := (hp - p).normalized()
		var yan := ileri.orthogonal()
		if yan.dot(op - p) > 0.0:
			yan = -yan
		hedef = hp if en < 0.0 or en == INF else hp + yan * (75.0 + r2.randf_range(-60, 60) * (1.0 - dikkat)) + ileri * 90.0
		a["av"] = hedef.clamp(Vector2(60, 60), ALAN - Vector2(60, 60))
	a["av_t"] = kalan
	var g := Bot.sur(a, a["av"], 0.6 + 0.4 * dikkat)
	# Lambanın içinden geçmeye çalışma.
	for l: Dictionary in d.lambalar:
		var f: Vector2 = (l["p"] as Vector2) - p
		if f.length() < 85.0 and Vector2.from_angle(a["a"]).dot(f.normalized()) > 0.5:
			g["don"] = -signf(Vector2.from_angle(a["a"]).cross(f))
	return _kurtul(a, g)
