extends SceneTree
## Gece Mesaisi'ni farklı dikkat seviyelerinde botla oynatır.
## godot --headless --path . -s res://testler/mesai_sim.gd [-- 0.8]   (yalnız bir seviye; seviyeler yan yana koşabilir)


static func oyna(tohum: int, dikkat: float, en_cok: float = 900.0, guc := {}) -> Mesai:
	var d := Mesai.new()
	d.guc = guc.duplicate()
	d.basla(tohum)
	var r2 := RandomNumberGenerator.new()
	r2.seed = tohum * 7 + 1
	var dt := 1.0 / 60.0
	while not d.bitti and d.t < en_cok:
		d.adim(dt, [Mesai.avci_girdi(d, 0, dikkat, r2), Mesai.kanat_girdi(d, 1)])
	return d


func _init() -> void:
	var ist := OS.get_cmdline_user_args()
	for dk: float in ([float(ist[0])] if not ist.is_empty() else [0.2, 0.5, 0.8, 1.0]):
		var satir := ""
		for s in 8:
			var d := oyna(s + 1, dk)
			satir += "  %d.dalga %dsn %dp %db k%d x%d" % [d.dalga, int(d.t), d.puan, d.bicilen, d.kopma_sayisi, d.en_kombo]
		print("dikkat %.1f:%s" % [dk, satir])
	quit()
