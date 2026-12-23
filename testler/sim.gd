extends SceneTree
## Bölümleri botlarla oynatır: godot --headless --path . -s res://testler/sim.gd -- [bolum_no]
## Öndeki araba rota botu, arkadaki takipçi. Çıktı: bölüm, süre, kopma, düşme, cıvata.


static func oyna(no: int, azami_sn: float = 240.0, c: float = 0.8, dik: float = 1.0, ayrinti := false, guc := {}) -> Dictionary:
	var b: Dictionary = Bolumler.liste()[no]
	var d := Dunya.new()
	d.guc = guc.duplicate()
	d.kur(b, no)
	var on := Bot.new(c, 1.0)
	on.rota = b["rota"]
	var arka := Bot.new(c, dik)
	var dt := 1.0 / 60.0
	var son_kontrol := -1
	var gecen := 0.0
	while gecen < azami_sn and not d.bitti:
		var g0 := on.rota_girdi(d, 0, dt)
		var g1 := arka.takip_girdi(d, 1, dt)
		d.adim(dt, [g0, g1])
		gecen += dt
		for o: Dictionary in d.olaylar:
			if o["tur"] == "basa_don":
				# Rota botu kontrol noktasından devam eder.
				on.sira = Bot.rota_bas(b, d.kontrol)
				arka.iz = []
			if ayrinti and o["tur"] in ["koptu", "dustu", "kontrol", "dolgu", "kapi_acildi"]:
				print("  %.1f %s %s" % [gecen, o["tur"], str(o.get("p", ""))])
		if d.kontrol != son_kontrol:
			son_kontrol = d.kontrol
	return {"bitti": d.bitti, "t": gecen, "kopma": d.kopma_sayisi, "dusme": d.dusme_sayisi, "civata": d.alinan_civata(), "toplam": d.civatalar.size(),
		"p0": d.arabalar[0]["p"], "p1": d.arabalar[1]["p"], "sira": on.sira}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var liste: Array = range(Bolumler.liste().size())
	if args.size() > 0:
		liste = [int(args[0])]
	for no: int in liste:
		var r := oyna(no, 240.0, 0.8, 1.0, args.size() > 0)
		print("%d %-16s bitti=%s t=%.1f kopma=%d dusme=%d civata=%d/%d son0=%s son1=%s sira=%d" % [no, Bolumler.liste()[no]["ad"], r["bitti"], r["t"], r["kopma"], r["dusme"], r["civata"], r["toplam"], r["p0"], r["p1"], r["sira"]])
	quit()
