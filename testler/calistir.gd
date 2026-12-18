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
	_bolumler()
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


func _bolumler() -> void:
	var sim: GDScript = load("res://testler/sim.gd")
	var liste := Bolumler.liste()
	dogru(liste.size() >= 8, "en az 8 bölüm")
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
