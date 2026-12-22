extends SceneTree
## Mantık testleri: godot --headless --path . -s res://testler/calistir.gd

var gecen := 0
var kalan := 0


func dogru(k: bool, ad: String) -> void:
	if k:
		gecen += 1
	else:
		kalan += 1
		print("KALDI: ", ad)


## Deneme alanı: 2000x1200, kenar duvarları.
func _alan(ek: Dictionary = {}) -> Dictionary:
	var b := {"boyut": [2000, 1200], "baslangic": [[400, 600, 0.0], [300, 600, 0.0]],
		"duvarlar": [[0, 0, 2000, 20], [0, 1180, 2000, 20], [0, 0, 20, 1200], [1980, 0, 20, 1200]],
		"bitis": [1800, 1000, 150, 150]}
	b.merge(ek, true)
	return b


func _yeni(ek: Dictionary = {}) -> Dunya:
	var d := Dunya.new()
	d.kur(_alan(ek))
	return d


func _sur(d: Dunya, sn: float, g0: Dictionary, g1: Dictionary) -> Array:
	var olay: Array = []
	for i in int(sn * 60.0):
		d.adim(1.0 / 60.0, [g0, g1])
		for o: Dictionary in d.olaylar:
			olay.append(o["tur"])
	return olay


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	_surus()
	_halat()
	_cukur()
	_kasa_plaka()
	_kol_bant_bitis()
	_buz_lazer()
	_bolumler()
	_mesai()
	print("SONUÇ: %d doğrulama geçti, %d kaldı (%d ms)" % [gecen, kalan, Time.get_ticks_msec() - t0])
	quit(1 if kalan > 0 else 0)


func _surus() -> void:
	var d := _yeni({"baslangic": [[400, 600, 0.0], [400, 800, 0.0]]})
	var olay := _sur(d, 1.0, {"gaz": 1.0}, {})
	var a: Dictionary = d.arabalar[0]
	dogru((a["p"] as Vector2).x > 520.0, "gaz ileri götürür (%.0f)" % a["p"].x)
	dogru((a["v"] as Vector2).length() <= Veri.AZAMI_HIZ + 1.0, "azami hız")
	var a0: float = a["a"]
	_sur(d, 0.5, {"gaz": 1.0, "don": 1.0}, {})
	dogru(float(a["a"]) > a0 + 0.8, "direksiyon döndürür")
	# Duvar
	var d2 := _yeni({"baslangic": [[400, 600, 0.0], [300, 600, 0.0]], "duvarlar": [[600, 0, 40, 1200], [0, 0, 20, 1200]]})
	olay = _sur(d2, 2.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru((d2.arabalar[0]["p"] as Vector2).x <= 600.0 - Veri.ARABA_R + 1.0, "duvar geçilmez")
	dogru("carpti" in olay, "çarpma olayı")


func _halat() -> void:
	# Biri çeker, öteki boşta: kopmaz, sürüklenir.
	var d := _yeni()
	var olay := _sur(d, 3.0, {"gaz": 1.0}, {})
	dogru(not ("koptu" in olay), "tek araba ötekini çeker, kopmaz")
	dogru((d.arabalar[1]["p"] as Vector2).x > 600.0, "çekilen araba sürüklendi (%.0f)" % d.arabalar[1]["p"].x)
	# Zıt yöne tam gaz: kopar, başa döner.
	var d2 := _yeni({"baslangic": [[500, 600, 0.0], [400, 600, PI]]})
	olay = _sur(d2, 3.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru("koptu" in olay and d2.kopma_sayisi >= 1, "zıt yöne çekince kopar")
	dogru("basa_don" in olay, "kopunca başa döner")
	var d3 := _yeni({"baslangic": [[500, 600, 0.0], [400, 600, PI]]})
	var en := 0.0
	for i in 120:
		d3.adim(1.0 / 60.0, [{"gaz": 1.0}, {"gaz": 1.0}])
		en = maxf(en, d3.gerilim)
		if d3.kopma_sayisi > 0:
			break
	dogru(en > 0.6, "kopmadan önce gerilim yükselir (%.2f)" % en)
	# Gevşekken kuvvet yok.
	var d4 := _yeni({"baslangic": [[400, 600, 0.0], [300, 600, 0.0]]})
	_sur(d4, 0.5, {}, {})
	dogru((d4.arabalar[1]["v"] as Vector2).length() < 1.0, "gevşek halat çekmez")


func _cukur() -> void:
	# Halat gevşekken çukura giren düşer.
	var ek := {"baslangic": [[500, 600, 0.0], [430, 600, 0.0]], "cukurlar": [[600, 400, 200, 400]]}
	var d := _yeni(ek)
	var olay := _sur(d, 2.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru("dustu" in olay, "ikisi birden çukura girerse düşer")
	# Arkadaşı kenarda dururken halat tutar: sarkar.
	var ek2 := {"baslangic": [[560, 600, 0.0], [420, 600, 0.0]], "cukurlar": [[600, 400, 300, 400]]}
	var d2 := _yeni(ek2)
	olay = _sur(d2, 1.2, {"gaz": 1.0}, {"fren": true})
	dogru("sarkti" in olay and not ("dustu" in olay), "halat tutar, araba sarkar")
	dogru(d2.arabalar[0]["durum"] == "sarkik", "sarkık durumda")
	# Arkadaşı geri çekince kurtulur.
	d2.arabalar[1]["a"] = PI
	olay = _sur(d2, 2.5, {}, {"gaz": 1.0})
	dogru("kurtuldu" in olay and d2.arabalar[0]["durum"] == "yol", "arkadaşı çekip kurtardı")
	dogru(d2.dusme_sayisi == 0, "düşmedi")
	# Köprüden geçilir.
	var d3 := _yeni({"baslangic": [[500, 600, 0.0], [400, 600, 0.0]], "cukurlar": [[600, 400, 200, 400]], "kopruler": [[600, 560, 200, 80]]})
	olay = _sur(d3, 2.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru(not ("dustu" in olay) and (d3.arabalar[1]["p"] as Vector2).x > 800.0, "köprüden geçildi")


func _kasa_plaka() -> void:
	# Araba kasayı iter; kasa plakaya gelince kapı açılır.
	var ek := {"baslangic": [[400, 600, 0.0], [300, 600, 0.0]], "kasalar": [[460, 600]],
		"plakalar": [[[640, 560, 80, 80], 1]], "kapilar": [[[1000, 20, 40, 1160], 1]]}
	var d := _yeni(ek)
	var olay := _sur(d, 2.5, {"gaz": 0.6}, {"gaz": 0.6})
	dogru((d.kasalar[0]["p"] as Vector2).x > 520.0, "araba kasayı itti")
	var d2 := _yeni(ek)
	d2.kasalar[0]["p"] = Vector2(680, 600)
	d2.adim(1.0 / 60.0, [{}, {}])
	dogru(d2.kapilar[0]["acik"], "kasa plakada: kapı açık")
	d2.kasalar[0]["p"] = Vector2(900, 900)
	d2.adim(1.0 / 60.0, [{}, {}])
	dogru(not d2.kapilar[0]["acik"], "plaka boş: kapı kapalı")
	# Kapalı kapı duvardır.
	var d3 := _yeni(ek)
	d3.kasalar = []
	_sur(d3, 4.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru((d3.arabalar[0]["p"] as Vector2).x < 1000.0, "kapalı kapıdan geçilmez")
	# Gergin halat kasayı süpürür.
	var d4 := _yeni({"baslangic": [[500, 500, 0.0], [500, 700, 0.0]], "kasalar": [[560, 600]]})
	olay = _sur(d4, 1.5, {"gaz": 1.0}, {"gaz": 1.0})
	dogru((d4.kasalar[0]["p"] as Vector2).x > 700.0, "halat kasayı sürükledi (%.0f)" % d4.kasalar[0]["p"].x)
	# Kasa çukura düşerse doldurur.
	var d5 := _yeni({"baslangic": [[400, 600, 0.0], [300, 600, 0.0]], "kasalar": [[470, 600]], "cukurlar": [[540, 560, 60, 80]]})
	olay = _sur(d5, 3.0, {"gaz": 0.7}, {"gaz": 0.7})
	dogru("dolgu" in olay and not ("dustu" in olay), "kasa çukuru doldurdu, üstünden geçildi")
	# Plakaya gereken son kasa çukura düşerse başladığı yere döner.
	var d6 := _yeni({"kasalar": [[470, 600]], "cukurlar": [[540, 560, 60, 80]], "plakalar": [[[1500, 900, 80, 80], 1]], "kapilar": [[[1700, 20, 40, 400], 1]]})
	olay = _sur(d6, 3.0, {"gaz": 0.7}, {"gaz": 0.7})
	dogru("kasa_dondu" in olay and not d6.kasalar[0].get("dolgu", false), "plakanın tek kasası çukura düşünce geri geldi")


func _kol_bant_bitis() -> void:
	var d := _yeni({"baslangic": [[400, 600, 0.0], [300, 600, 0.0]], "kollar": [[520, 600, 90, 3.0]]})
	var olay := _sur(d, 1.0, {"gaz": 1.0}, {})
	dogru("kol" in olay, "döner kol iter")
	var d2 := _yeni({"bantlar": [[[200, 500, 600, 200], 1, 0]]})
	_sur(d2, 1.0, {}, {})
	dogru((d2.arabalar[0]["p"] as Vector2).x > 480.0, "bant taşır")
	var d3 := _yeni({"baslangic": [[1860, 1060, 0.0], [1880, 1100, 0.0]], "civatalar": [[1000, 300]], "hedef_sn": 30})
	olay = _sur(d3, 0.1, {}, {})
	dogru(d3.bitti and "bitti" in olay, "ikisi bitişte: bölüm biter")
	dogru(d3.yildiz() == 2, "yıldız: bitiş + süre, cıvata eksik")
	var d4 := _yeni({"civatalar": [[460, 600]], "kontroller": [[600, 400, 200, 400]]})
	olay = _sur(d4, 2.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru("civata" in olay and d4.alinan_civata() == 1, "cıvata alındı")
	dogru("kontrol" in olay and d4.kontrol == 0, "kontrol noktası")


func _buz_lazer() -> void:
	# Buzda yanal kayma uzun sürer.
	var kay := func(ek: Dictionary) -> float:
		var d := _yeni(ek)
		d.arabalar[0]["v"] = Vector2(0, 150)
		for k in 20:
			d.adim(1.0 / 60.0, [{}, {}])
		return absf((d.arabalar[0]["v"] as Vector2).y)
	var kuru: float = kay.call({})
	var buzlu: float = kay.call({"buzlar": [[0, 0, 2000, 2000]]})
	dogru(buzlu > kuru * 3.0, "buzda araba kayar (%.0f / %.0f)" % [buzlu, kuru])
	# Yanan lazer halatı keser, sönükken kesmez, araba tek başına geçer.
	var bas: Array = [[400, 600, 0.0], [300, 600, 0.0]]
	var d1 := _yeni({"baslangic": bas, "lazerler": [[350, 400, 350, 800, 5.0, 1.0, 0.0]]})
	d1.adim(1.0 / 60.0, [{}, {}])
	dogru(d1.kopma_sayisi == 1 and d1.olaylar.any(func(o: Dictionary) -> bool: return o.has("lazer")), "yanan ışın halatı keser")
	var d2 := _yeni({"baslangic": bas, "lazerler": [[350, 400, 350, 800, 1.0, 5.0, 1.5]]})
	d2.adim(1.0 / 60.0, [{}, {}])
	dogru(d2.kopma_sayisi == 0, "sönük ışın kesmez")
	var s: Array = d2.lazer_durum(d2.bolum["lazerler"][0])
	dogru(not s[0] and absf(float(s[1]) - 4.48) < 0.05, "lazer kalan süresi (%s)" % str(s))


func _bolumler() -> void:
	var sim: GDScript = load("res://testler/sim.gd")
	var liste := Bolumler.liste()
	dogru(liste.size() == 15, "15 bölüm")
	for no in liste.size():
		var b: Dictionary = liste[no]
		for anahtar: String in ["ad", "ipucu", "boyut", "baslangic", "bitis", "rota", "hedef_sn"]:
			dogru(b.has(anahtar), "%d. bölümde %s var" % [no, anahtar])
		var r: Dictionary = sim.oyna(no, 200.0)
		dogru(r["bitti"], "%d. bölüm botla bitiyor (%.0f sn)" % [no, r["t"]])
		dogru(r["kopma"] + r["dusme"] <= 2, "%d. bölümde bot az hata yapıyor (%d)" % [no, r["kopma"] + r["dusme"]])
		# Başlangıçta iki araba duvar ve çukur dışında, halat gevşek.
		var d := Dunya.new()
		d.kur(b, no)
		dogru(not d.cukurda(d.arabalar[0]["p"]) and not d.cukurda(d.arabalar[1]["p"]), "%d. bölüm başlangıcı çukurda değil" % no)
		dogru((d.arabalar[0]["p"] as Vector2).distance_to(d.arabalar[1]["p"]) < Veri.HALAT_BOY, "%d. bölüm başlangıcında halat gevşek" % no)
		for c: Dictionary in d.civatalar:
			# Dar boşluğun üstündeki cıvata sarkarken alınır; geniş çukurun ortası olmaz.
			var ok := true
			for cr: Array in b.get("cukurlar", []):
				var cr_r := Dunya._rect(cr)
				if cr_r.has_point(c["p"]) and d.cukurda(c["p"]) and minf(cr_r.size.x, cr_r.size.y) > 130.0:
					ok = false
			for rc: Rect2 in d.duvarlar():
				if rc.grow(10).has_point(c["p"]):
					ok = false
			dogru(ok, "%d. bölüm cıvatası ulaşılabilir yerde %s" % [no, c["p"]])


# ---------------------------------------------------------------- Gece Mesaisi

func _bos_mesai() -> Mesai:
	var m := Mesai.new()
	m.basla(1)
	m._ara_t = 9999.0
	return m


## İki araba yan yana, halat yatay; ikisi de aşağı (robotlara doğru) hiz ile gider.
func _supur(m: Mesai, tur: String, ara: float, hiz: float, sn: float = 0.5) -> Array:
	m.arabalar[0]["p"] = Vector2(620 - ara * 0.5, 300)
	m.arabalar[1]["p"] = Vector2(620 + ara * 0.5, 300)
	for a: Dictionary in m.arabalar:
		a["a"] = PI / 2.0
		a["v"] = Vector2(0, hiz)
	var r := m.dogur(tur, Vector2(620, 330))
	r["dogus"] = 0.0
	var olay: Array = []
	for i in int(sn * 60.0):
		m.adim(1.0 / 60.0, [{}, {}])
		for o: Dictionary in m.olaylar:
			olay.append(o["tur"])
	return olay


func _mesai() -> void:
	var m := _bos_mesai()
	dogru("bicildi" in _supur(m, "kacak", 160.0, 220.0) and m.puan == 10 and m.robotlar.is_empty(), "hızlı gergin halat robotu biçer")
	m = _bos_mesai()
	dogru(not ("bicildi" in _supur(m, "kacak", 60.0, 220.0, 0.15)), "gevşek halat biçmez")
	m = _bos_mesai()
	dogru(not ("bicildi" in _supur(m, "kacak", 160.0, 40.0)), "yavaş halat biçmez")
	m = _bos_mesai()
	var ol := _supur(m, "kova", 160.0, 220.0, 0.12)
	dogru("robot_sarsildi" in ol and not ("bicildi" in ol), "kova ilk vuruşta sarsılır")
	# Makas durgun halata tutunur, keser; halat sonra yeniden bağlanır.
	m = _bos_mesai()
	ol = _supur(m, "makas", 150.0, 0.0, 2.5)
	dogru("makas_tuttu" in ol and "makas_kesti" in ol and m.halatsiz_t > 0.0, "makas halatı keser")
	dogru(m.kopma_sayisi == 1 and not m.bitti, "kesilen halat mesaiyi bitirmez")
	for i in 150:
		m.adim(1.0 / 60.0, [{}, {}])
	dogru(m.halatsiz_t <= 0.0, "halat yeniden bağlanır")
	# Lambalar.
	m = _bos_mesai()
	for l: Dictionary in m.lambalar:
		l["can"] = 1
		var r := m.dogur("kacak", (l["p"] as Vector2) + Vector2(0, 32))
		r["dogus"] = 0.0
	for i in 300:
		m.adim(1.0 / 60.0, [{}, {}])
	dogru(m.bitti and m.acik_lamba() == 0 and m.isik() == 0.0, "bütün lambalar sönünce mesai biter")
	m = _bos_mesai()
	m.lambalar[1]["can"] = 0
	m.kitler.append({"p": m.arabalar[0]["p"], "omur": 5.0})
	m.adim(1.0 / 60.0, [{}, {}])
	dogru(int(m.lambalar[1]["can"]) == 5 and m.kitler.is_empty(), "tamir kiti en zayıf lambayı yakar")
	for n in range(1, 12):
		dogru(Mesai.dalga_listesi(n + 1).size() > Mesai.dalga_listesi(n).size(), "%d. dalgadan sonra kalabalık artar" % n)
	dogru(not ("makas" in Mesai.dalga_listesi(1)) and "makas" in Mesai.dalga_listesi(2) and "kova" in Mesai.dalga_listesi(3), "yeni robotlar sırayla gelir")
	# Denge: acemi de bir dakikadan çok dayanır; kimse sonsuza kadar oynamaz; robot alan dışına çıkmaz.
	var sim: GDScript = load("res://testler/mesai_sim.gd")
	for dk: float in [0.2, 0.9]:
		for s in 3:
			var g: Mesai = sim.oyna(s + 1, dk)
			dogru(g.bitti and g.t > 60.0 and g.t < 600.0, "mesai süresi makul (dikkat %.1f: %.0f sn)" % [dk, g.t])
			for r: Dictionary in g.robotlar:
				dogru(Rect2(Vector2.ZERO, Mesai.ALAN).has_point(r["p"]), "robot alanda")
	var x: Mesai = sim.oyna(5, 0.6)
	var y: Mesai = sim.oyna(5, 0.6)
	dogru(x.puan == y.puan and x.t == y.t, "aynı tohum aynı mesai")
