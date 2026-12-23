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
	_market_etki()
	_market_kural()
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
	# Burnu duvarda: gazsız direksiyon döndürmez, gazla direksiyon yerinde döndürür ve araç kurtulur.
	var d3 := _yeni({"baslangic": [[600.0 - Veri.ARABA_R, 600, 0.0], [500, 600, 0.0]], "duvarlar": [[600, 0, 40, 1200]]})
	dogru(d3.onu_kapali(d3.arabalar[0]) and not d3.onu_kapali(d3.arabalar[1]), "burnu duvardaki araç bilinir")
	_sur(d3, 0.5, {"don": 1.0}, {})
	dogru(absf(float(d3.arabalar[0]["a"])) < 0.01, "gazsız direksiyon döndürmez")
	_sur(d3, 1.5, {"gaz": 1.0, "don": 1.0}, {})
	dogru(float(d3.arabalar[0]["a"]) > 1.2 and (d3.arabalar[0]["p"] as Vector2).y > 640.0, "duvara dayanan araç dönüp kurtulur (%.1f, %.0f)" % [d3.arabalar[0]["a"], d3.arabalar[0]["p"].y])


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


# ---------------------------------------------------------------- market

func _guc(al: Dictionary) -> Dictionary:
	return Veri.market_guc(func(id: String) -> int: return int(al.get(id, 0)))


## Her üründen sınırına kadar.
func _dolu() -> Dictionary:
	var al := {}
	for u: Dictionary in Veri.MARKET:
		al[u["id"]] = u["sinir"]
	return al


func _market_etki() -> void:
	# Ürünsüz oyun eskisiyle aynı: aynı girdi, aynı sonuç.
	var sim: GDScript = load("res://testler/sim.gd")
	var e: Dictionary = sim.oyna(0, 100.0)
	var y: Dictionary = sim.oyna(0, 100.0, 0.8, 1.0, false, _guc({}))
	dogru(e["t"] == y["t"] and e["p0"] == y["p0"], "ürünsüz market oyunu değiştirmez")
	# Yedek halat bir kez bağlanır, ikincide bölüm başa döner.
	var alan := {"baslangic": [[900, 600, PI], [1000, 600, 0.0]]}
	var d := _yeni(alan)
	d.guc = _guc({"yedek": 1})
	var olay := _sur(d, 4.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru("harcandi" in olay and olay.find("harcandi") < olay.find("koptu"), "yedek halat önce kendisi harcanır")
	dogru(int(d.guc["yedek"]) == 0 and d.kopma_sayisi >= 1, "yedek bitince halat kopar")
	var bos := _yeni(alan)
	var once := _sur(bos, 4.0, {"gaz": 1.0}, {"gaz": 1.0})
	dogru("koptu" in once and not ("harcandi" in once), "yedeksiz halat hemen kopar")
	# Emniyet kancası düşen aracı kenara alır.
	var cukur := {"baslangic": [[500, 600, 0.0], [440, 600, 0.0]], "cukurlar": [[600, 0, 400, 1200]]}
	d = _yeni(cukur)
	d.guc = _guc({"emniyet": 1})
	olay = _sur(d, 1.6, {"gaz": 1.0}, {"gaz": 1.0})
	dogru("harcandi" in olay, "emniyet kancası tuttu")
	d = _yeni(cukur)
	d.guc = _guc({"emniyet": 1})
	for i in 200:
		d.adim(1.0 / 60.0, [{"gaz": 1.0}, {"gaz": 1.0}])
		if d.olaylar.any(func(o: Dictionary) -> bool: return o["tur"] == "harcandi"):
			break
	dogru(d.dusme_sayisi == 0 and not d.cukurda(d.arabalar[0]["p"]) and d.arabalar[0]["durum"] == "yol", "kurtulan araç kenarda, düşme sayılmaz")
	# Mıknatıs, motor, fazla mesai fişi.
	d = _yeni({"civatalar": [[400, 645]]})
	_sur(d, 0.1, {}, {})
	var uzak := d.alinan_civata()
	d = _yeni({"civatalar": [[400, 645]]})
	d.guc = _guc({"miknatis": 1})
	_sur(d, 0.1, {}, {})
	dogru(uzak == 0 and d.alinan_civata() == 1, "mıknatıs uzaktaki cıvatayı alır")
	d = _yeni()
	d.guc = _guc({"motor": 3})
	_sur(d, 2.0, {"gaz": 1.0}, {"gaz": 1.0})
	var hiz: float = (d.arabalar[0]["v"] as Vector2).length()
	dogru(hiz > Veri.AZAMI_HIZ and hiz <= Veri.AZAMI_HIZ * 1.091, "motor bakımı hızlandırır (%.0f)" % hiz)
	d = _yeni({"hedef_sn": 10.0})
	d.t = 15.0
	var yildizsiz := d.yildiz()
	d.guc = _guc({"fis": 1})
	dogru(d.yildiz() == yildizsiz + 1 and d.hedef() == 20.0, "fiş süre hedefini uzatır")
	# Mesai: lamba, ampul, kıvılcım, yaylı kanca, dikenli halat.
	var m := Mesai.new()
	m.guc = _guc({"lamba": 2, "kit": 1, "sok": 1, "yayli": 1})
	m.basla(1)
	m._ara_t = 9999.0
	dogru(int(m.lambalar[0]["can"]) == 14 and is_equal_approx(m.isik(), 1.0), "kalın cam lambayı güçlendirir")
	m.lambalar[0]["can"] = 1
	var r := m.dogur("kacak", (m.lambalar[0]["p"] as Vector2) + Vector2(0, 32))
	r["dogus"] = 0.0
	var ol: Array = []
	for i in 240:
		m.adim(1.0 / 60.0, [{}, {}])
		for o: Dictionary in m.olaylar:
			ol.append(o["tur"])
		if "kemirdi" in ol:
			break
	dogru("harcandi" in ol and not ("lamba_sondu" in ol) and int(m.lambalar[0]["can"]) == 5, "yedek ampul sönen lambayı yakar")
	dogru("sok" in ol and (r["v"] as Vector2).length() > 300.0, "kıvılcım robotu iter")
	m.kombo = 4
	m._geri_don()
	dogru(m.kombo == 4 and is_equal_approx(m.halatsiz_t, Mesai.BAGLANMA * 0.5), "yaylı kanca komboyu korur, çabuk bağlanır")
	m = _bos_mesai()
	m.guc = _guc({"bicer": 1})
	dogru("bicildi" in _supur(m, "kacak", 160.0, 110.0) and not ("bicildi" in _supur(_bos_mesai(), "kacak", 160.0, 110.0)), "dikenli halat yavaşken de biçer")
	m = _bos_mesai()
	m.guc = _guc({"yedek": 1})
	ol = _supur(m, "makas", 150.0, 0.0, 2.5)
	dogru("harcandi" in ol and not ("makas_kesti" in ol) and m.halatsiz_t <= 0.0, "yedek halat makasa da yarar")
	# Bütün ürünlerle: her bölüm hâlâ biter, mesai uzar ama bitmez değildir.
	var dolu := _guc(_dolu())
	for no in Bolumler.liste().size():
		var s: Dictionary = sim.oyna(no, 200.0, 0.8, 1.0, false, dolu)
		dogru(s["bitti"], "%d. bölüm bütün ürünlerle bitiyor (%.0f sn)" % [no, s["t"]])
	var ms: GDScript = load("res://testler/mesai_sim.gd")
	for dk: float in [0.2, 0.9]:
		var g0: Mesai = ms.oyna(2, dk)
		var g1: Mesai = ms.oyna(2, dk, 900.0, dolu)
		dogru(g1.bitti and g1.t < 800.0, "ürünlerle mesai biter (dikkat %.1f: %.0f sn, ürünsüz %.0f)" % [dk, g1.t, g0.t])


func _market_kural() -> void:
	var mk: CanvasLayer = load("res://gorunum/market.gd").new()
	mk.urunler = Veri.MARKET
	mk.esikler = Veri.MARKET_ESIK
	mk.puan = func() -> int: return int(mk.depo.get("puan", 0))
	var kimlik := {}
	for u: Dictionary in Veri.MARKET:
		dogru(not kimlik.has(u["id"]), "%s tek" % u["id"])
		kimlik[u["id"]] = true
		var kademe: int = 1 if u.get("tek", false) else int(u["sinir"])
		dogru((u["fiyat"] as Array).size() == kademe and (u["sev"] as Array).size() == kademe if u["fiyat"] is Array else kademe == 1, "%s kademe sayısı" % u["id"])
	mk.depo = {"para": 100, "puan": 0}
	dogru(mk.engel(mk.urun("motor")) == "sev" and not mk.al("motor"), "seviye kilidi para yetse de durdurur")
	dogru(mk.al("yedek") and mk.al("yedek") and not mk.al("yedek") and mk.para() == 92, "sınır: iki yedek halat")
	dogru(mk.al("halat") and mk.engel(mk.urun("halat")) == "sev" and mk.para() == 80, "ikinci kademe daha yüksek seviye ister")
	mk.depo["puan"] = 700
	mk.depo["para"] = 5
	dogru(mk.sev() == 7 and mk.engel(mk.urun("halat")) == "para", "seviye yetse de para gerekir")
	mk.depo["para"] = 500
	dogru(mk.al("halat_seker") and mk.al("halat_isik") and mk.secili("halat") == "halat_isik", "son alınan halat takılı")
	mk.tak("halat_seker")
	dogru(mk.secili("halat") == "halat_seker", "takılan halat değişir")
	mk.kullan("yedek", 1)
	dogru(mk.adet("yedek") == 1, "bir yedek halat harcandı")
	# Efsane ürün parayla alınmaz; başarı gelince parasız açılır.
	var para_once: int = mk.para()
	dogru(mk.engel(mk.urun("sus_altin")) == "kosul" and not mk.al("sus_altin"), "efsane ürün başarı ister")
	mk.basari = func(id: String) -> bool: return Veri.market_basari(id, 15, {"1": [900.0, 7.0]})
	dogru(mk.al("sus_altin") and mk.para() == para_once and mk.secili("sus") == "sus_altin", "15 bölümü bitirene altın kaplama parasız")
	dogru(not mk.al("duman_renkli") and Veri.market_basari("duman_renkli", 0, {"2": [900.0, 8.0]}), "renkli duman 8. dalgayı ister")
	for u: Dictionary in Veri.MARKET:
		dogru(u.has("kd") == u.get("ozel", false) and (u.get("kd", "") == "e") == u.has("kosul"), "%s kademesi" % u["id"])
	mk.free()
	dogru(Veri.market_eski_puan({"0": 3.0, "1": 2.0}, {"1": [900.0, 7.0]}) == 78, "eski kayıt puana çevrilir")
	dogru(Veri.bolum_kazanc(5, 3) == [19, 33] and Veri.bolum_kazanc(5, 0) == [7, 3], "bölüm kazancı")
	dogru(Veri.mesai_kazanc(6, 48) == [10, 16] and Veri.mesai_kazanc(1, 1) == [1, 2], "mesai kazancı")
	dogru(Veri.mesai_kazanc(1, 0) == [0, 0], "robot biçilmeyen mesai cıvata vermez")
