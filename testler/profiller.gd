extends SceneTree
## Sekiz oyuncu profili + iki kişi (2b): bütün bölümleri sırayla oynatır.
## godot --headless --path . -s res://testler/profiller.gd
## Öndeki araba rota botu (oyuncu), arkadaki takipçi (yardımcı ya da ikinci oyuncu).
## Ölçülen: biten bölüm, süre, kopma, düşme, yıldız, cıvata, en uzun "yenisiz" süre, komik an/dk.

const PROFILLER := [
	# ad, ön cesaret, ön gürültü, cıvata, arka dikkat, arka gürültü, halat çarpanı, not
	["Sıradan", 0.75, 0.15, false, 1.0, 0.0, 1.0, "tek kişi, yardımcıyla"],
	["Acemi", 1.0, 0.45, false, 1.0, 0.0, 1.0, "tam gaz, savruk direksiyon"],
	["Hırslı", 1.0, 0.05, true, 1.0, 0.0, 1.0, "üç yıldız peşinde"],
	["Hikâye", 0.6, 0.1, false, 1.0, 0.0, 1.0, "acelesiz, ipucunu okur"],
	["Keşifçi", 0.65, 0.1, true, 1.0, 0.0, 1.0, "her cıvatayı toplar"],
	["Harcayan", 0.85, 0.2, true, 1.0, 0.0, 1.5, "varsayımsal sağlam halat (x1,5)"],
	["İdareli", 0.8, 0.2, false, 1.0, 0.0, 1.0, "hiçbir yardım almaz"],
	["Yayıncı", 1.0, 0.3, true, 0.8, 0.15, 1.0, "gösteri için riskli sürer"],
	["2b iki kişi", 0.8, 0.25, true, 0.85, 0.2, 1.0, "iki insan: ikisi de kusurlu"],
]
const YENI := ["civata", "kontrol", "kapi_acildi", "dolgu", "sarkti", "kurtuldu", "oturdu", "bitti"]
const KOMIK := ["koptu", "dustu", "kol", "sarkti"]


func _init() -> void:
	var tohumlar := [11, 12, 13]
	print("| Profil | Biten | Süre (dk) | Kopma | Düşme | Yıldız | Cıvata | En uzun yenisiz (sn) | Komik an/dk |")
	print("|---|---|---|---|---|---|---|---|---|")
	for pr: Array in PROFILLER:
		var biten := 0
		var toplam := 0
		var sureler: Array = []
		var kopma: Array = []
		var dusme: Array = []
		var yildiz: Array = []
		var civ := 0
		var civ_top := 0
		var en_bos := 0.0
		var komik := 0
		var top_sure := 0.0
		for t: int in tohumlar:
			var r := _oyna(pr, t)
			biten += r["biten"]
			toplam += r["toplam"]
			sureler.append(r["sure"] / 60.0)
			kopma.append(r["kopma"])
			dusme.append(r["dusme"])
			yildiz.append(r["yildiz"])
			civ += r["civata"]
			civ_top += r["civata_top"]
			en_bos = maxf(en_bos, r["bos"])
			komik += r["komik"]
			top_sure += r["sure"]
		print("| %s | %d/%d | %s | %s | %s | %s | %%%d | %.0f | %.1f |" % [pr[0], biten, toplam, _aralik(sureler, "%.1f"), _aralik(kopma, "%d"), _aralik(dusme, "%d"), _aralik(yildiz, "%d"), int(100.0 * civ / maxf(1, civ_top)), en_bos, komik / maxf(0.1, top_sure / 60.0)])
	quit()


static func _aralik(a: Array, bicim: String) -> String:
	var mn: float = a.min()
	var mx: float = a.max()
	if is_equal_approx(mn, mx):
		return bicim % mn
	return (bicim % mn) + "-" + (bicim % mx)


static func _oyna(pr: Array, tohum: int) -> Dictionary:
	var sonuc := {"biten": 0, "toplam": 0, "sure": 0.0, "kopma": 0, "dusme": 0, "yildiz": 0, "civata": 0, "civata_top": 0, "bos": 0.0, "komik": 0}
	var liste := Bolumler.liste()
	var dt := 1.0 / 60.0
	for no in liste.size():
		var b: Dictionary = liste[no]
		var d := Dunya.new()
		d.kur(b, no)
		d.halat_carpan = pr[6]
		var on := Bot.new(pr[1], 1.0)
		on.rota = b["rota"]
		on.gurultu = pr[2]
		on.civata_topla = pr[3]
		on.rng.seed = tohum * 100 + no
		var arka := Bot.new(0.8, pr[4])
		arka.gurultu = pr[5]
		arka.rng.seed = tohum * 100 + no + 50
		var son_yeni := 0.0
		while d.t < 300.0 and not d.bitti:
			d.adim(dt, [on.rota_girdi(d, 0, dt), arka.takip_girdi(d, 1, dt)])
			for o: Dictionary in d.olaylar:
				if o["tur"] in YENI:
					sonuc["bos"] = maxf(sonuc["bos"], d.t - son_yeni)
					son_yeni = d.t
				if o["tur"] in KOMIK:
					sonuc["komik"] += 1
				if o["tur"] == "basa_don":
					on.sira = Bot.rota_bas(b, d.kontrol)
					on._civata_hedef = Vector2.INF
					arka.iz = []
		sonuc["bos"] = maxf(sonuc["bos"], d.t - son_yeni)
		sonuc["toplam"] += 1
		sonuc["sure"] += d.t
		sonuc["kopma"] += d.kopma_sayisi
		sonuc["dusme"] += d.dusme_sayisi
		sonuc["civata"] += d.alinan_civata()
		sonuc["civata_top"] += d.civatalar.size()
		if OS.get_environment("AYRINTI") != "" and (not d.bitti or d.dusme_sayisi + d.kopma_sayisi > 4):
			print("  %s tohum %d bölüm %d bitti=%s t=%.0f kopma=%d düşme=%d son=%s kasa=%s kapi=%s sira=%d" % [pr[0], tohum, no, d.bitti, d.t, d.kopma_sayisi, d.dusme_sayisi, str(d.arabalar[0]["p"].round()), str(d.kasalar.map(func(k: Dictionary) -> String: return str((k["p"] as Vector2).round()) + str(k.get("oturdu", -1)))), str(d.kapilar.map(func(k: Dictionary) -> bool: return k["acik"])), on.sira])
		if d.bitti:
			sonuc["biten"] += 1
			sonuc["yildiz"] += d.yildiz()
	return sonuc
