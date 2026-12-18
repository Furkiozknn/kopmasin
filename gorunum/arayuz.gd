extends Control
## Bütün arayüz: menü, bölüm seçimi, oyun içi gösterge, duraklatma, bölüm sonu, geçiş perdesi.
## Fare tıklaması event.position ile çözülür; düğme alanları her çizimde yeniden kurulur.

signal istek(eylem: String, veri: Variant)

var mod := "menu" # menu, secim, oyun, duraklat, son
var dunya: Dunya
var ses_acik := true
var web := false
var oyuncu_sayisi := 1
var aktif := 0 # tek kişide sürülen araba
var yildizlar: Dictionary = {} # bölüm no -> en iyi yıldız
var acik_bolum := 0 # açılmış son bölüm
var zaman := 0.0
var _dugmeler: Array = [] # [Rect2, eylem, veri]
var _fare := Vector2(-1, -1)
var _bildirim: Array = [] # {metin, omur, renk}
var _son: Dictionary = {}
var _son_t := 0.0
var _font: Font
var _perde := 0.0
var _gosterilen_gerilim := 0.0
var _kb_sec := 0 # klavyeyle seçili kart


func _ready() -> void:
	_font = ThemeDB.fallback_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(dt: float) -> void:
	zaman += dt
	_son_t += dt
	_perde = maxf(0.0, _perde - dt)
	for b: Dictionary in _bildirim:
		b["omur"] -= dt
	_bildirim = _bildirim.filter(func(b: Dictionary) -> bool: return b["omur"] > 0.0)
	if dunya != null:
		_gosterilen_gerilim = lerpf(_gosterilen_gerilim, dunya.gerilim, 1.0 - exp(-14.0 * dt))
	queue_redraw()


func bildir(metin: String, renk: Color = Renk.YAZI, omur: float = 2.6) -> void:
	for b: Dictionary in _bildirim:
		if b["metin"] == metin:
			b["omur"] = omur
			return
	_bildirim.append({"metin": metin, "omur": omur, "renk": renk})
	if _bildirim.size() > 3:
		_bildirim.pop_front()


func perde() -> void:
	_perde = 0.7


func bolum_sonu(ozet: Dictionary) -> void:
	_son = ozet
	_son_t = 0.0
	mod = "son"


func kart_sec(yon: int) -> void:
	var n := Bolumler.liste().size()
	_kb_sec = clampi(_kb_sec + yon, 0, mini(acik_bolum, n - 1))


func kart_ayarla(no: int) -> void:
	_kb_sec = clampi(no, 0, mini(acik_bolum, Bolumler.liste().size() - 1))


func secili_kart() -> int:
	return _kb_sec


# ---------------------------------------------------------------- girdi

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_fare = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_fare = e.position
		for d: Array in _dugmeler:
			if (d[0] as Rect2).has_point(e.position):
				istek.emit(d[1], d[2])
				accept_event()
				return


func _dugme(r: Rect2, metin: String, eylem: String, veri: Variant = null, boy: int = 24, vurgu: bool = false) -> void:
	_dugmeler.append([r, eylem, veri])
	var ust := r.has_point(_fare)
	var taban := Renk.ALTIN if vurgu else Renk.DUVAR_UST
	var kalk := -3.0 if ust else 0.0
	draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(r.position + Vector2(0, 6), r.size), taban.darkened(0.35))
	var rr := Rect2(r.position + Vector2(0, kalk), r.size)
	draw_rect(rr, taban.lightened(0.1) if ust else taban)
	draw_rect(Rect2(r.position + Vector2(0, kalk), r.size + Vector2(0, 6 - kalk)), Renk.MUREKKEP, false, 3.0)
	_yazi(rr.position + Vector2(0, rr.size.y * 0.5 + boy * 0.36), metin, boy, Renk.MUREKKEP, rr.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _yazi(p: Vector2, metin: String, boy: int, renk: Color, gen: float = -1.0, hiza := HORIZONTAL_ALIGNMENT_LEFT, kenar := 0) -> void:
	if kenar > 0:
		draw_string_outline(_font, p, metin, hiza, gen, boy, kenar, Color(Renk.MUREKKEP, renk.a))
	draw_string(_font, p, metin, hiza, gen, boy, renk)


func _panel(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, Renk.PANEL)
	draw_rect(r, Renk.MUREKKEP, false, 4.0)
	draw_rect(r.grow(-6), Color(Renk.PANEL_KENAR, 0.7), false, 2.0)


func _yildiz(m: Vector2, r: float, dolu: bool, olcek: float = 1.0) -> void:
	var poli := PackedVector2Array()
	for k in 10:
		var rr := r * olcek * (1.0 if k % 2 == 0 else 0.45)
		poli.append(m + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * rr)
	var golge := PackedVector2Array()
	for q: Vector2 in poli:
		golge.append(q + Vector2(3, 4))
	draw_colored_polygon(golge, Color(0, 0, 0, 0.3))
	draw_colored_polygon(poli, Renk.ALTIN if dolu else Color(Renk.MUREKKEP, 0.6))
	poli.append(poli[0])
	draw_polyline(poli, Renk.MUREKKEP, 2.5)


static func sure_yazi(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


# ---------------------------------------------------------------- çizim

func _draw() -> void:
	_dugmeler = []
	var ekran := size
	match mod:
		"menu":
			_menu(ekran)
		"secim":
			_secim(ekran)
		"oyun":
			_hud(ekran)
		"duraklat":
			_hud(ekran)
			_duraklat(ekran)
		"son":
			_hud(ekran)
			_son_panel(ekran)
	if _perde > 0.0:
		var a := clampf(_perde / 0.35, 0.0, 1.0) if _perde < 0.35 else clampf((0.7 - _perde) / 0.12, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, ekran), Color(Renk.MUREKKEP, a * 0.85))


func _baslik(m: Vector2, boy: int) -> void:
	var metin := "Kopmasın!"
	var gen := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var p := m - Vector2(gen * 0.5, 0)
	draw_string_outline(_font, p + Vector2(6, 8), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 18, Color(0, 0, 0, 0.35))
	draw_string_outline(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 18, Renk.MUREKKEP)
	draw_string(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Renk.ALTIN)


func _menu(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.35))
	var m := Vector2(e.x * 0.5, e.y * 0.28)
	_baslik(m, 104)
	# Başlığın altında halatla bağlı iki çekici.
	var a := m + Vector2(-150, 62)
	var b := m + Vector2(150, 62)
	var nokta := PackedVector2Array()
	for k in 17:
		var t := float(k) / 16.0
		nokta.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * (14.0 + sin(zaman * 2.0) * 6.0)))
	draw_polyline(nokta, Renk.MUREKKEP, 9.0)
	draw_polyline(nokta, Renk.HALAT, 5.0)
	var sahne_s: GDScript = preload("res://gorunum/sahne.gd")
	sahne_s.araba(self, a, PI, 0, 1.6, 0.0, sin(zaman * 3.0))
	sahne_s.araba(self, b, 0.0, 1, 1.6, 0.0, -sin(zaman * 3.0))
	_yazi(Vector2(0, m.y + 128), "İki küçük çekici, bir halat. Halat koparsa baştan.", 24, Renk.YAZI, e.x, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var g := 340.0
	var y := m.y + 168
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y, g, 56), "Tek kişi", "kisi", 1, 28, true)
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y + 72, g, 56), "İki kişi (aynı klavye)", "kisi", 2, 26, true)
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y + 144, g * 0.48, 48), "Ses: " + ("Açık" if ses_acik else "Kapalı"), "ses", null, 22)
	if not web:
		_dugme(Rect2(e.x * 0.5 + g * 0.02, y + 144, g * 0.48, 48), "Çıkış", "cikis", null, 22)
	_yazi(Vector2(0, e.y - 54), "1. oyuncu: W A S D      2. oyuncu: yön tuşları", 21, Renk.YAZI, e.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	_yazi(Vector2(0, e.y - 24), "Tek kişide: yön tuşları ya da WASD, Boşluk yardımcıyı durdurur, Tab araba değiştirir", 19, Renk.SOLUK, e.x, HORIZONTAL_ALIGNMENT_CENTER, 5)


func _secim(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.55))
	_yazi(Vector2(0, 70), "Bölümler", 46, Renk.ALTIN, e.x, HORIZONTAL_ALIGNMENT_CENTER, 12)
	_dugme(Rect2(e.x * 0.5 - 170, 92, 340, 44), ("Tek kişi" if oyuncu_sayisi == 1 else "İki kişi") + "  (değiştir)", "kisi_degistir", null, 21)
	var liste := Bolumler.liste()
	var sutun := 5
	var kg := minf(230.0, (e.x - 100.0) / sutun - 20.0)
	var kh := 150.0
	var bas := Vector2(e.x * 0.5 - (kg + 20.0) * sutun * 0.5 + 10.0, 168)
	for i in liste.size():
		var r := Rect2(bas + Vector2((i % sutun) * (kg + 20.0), (i / sutun) * (kh + 22.0)), Vector2(kg, kh))
		var kilitli := i > acik_bolum
		var secili := i == _kb_sec
		if not kilitli:
			_dugmeler.append([r, "bolum", i])
		var ust := r.has_point(_fare) and not kilitli
		draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.35))
		var renk := Renk.DUVAR_YAN.darkened(0.4) if kilitli else (Renk.DUVAR_UST.lightened(0.08) if ust else Renk.DUVAR_UST)
		draw_rect(r, renk)
		draw_rect(r, Renk.ALTIN if secili and not kilitli else Renk.MUREKKEP, false, 6.0 if secili else 3.0)
		_yazi(r.position + Vector2(16, 50), str(i + 1), 44, Renk.MUREKKEP if not kilitli else Renk.SOLUK)
		_yazi(r.position + Vector2(62, 40), liste[i]["ad"], 20, Renk.MUREKKEP if not kilitli else Renk.SOLUK, kg - 80)
		if kilitli:
			_yazi(r.position + Vector2(62, 72), "Kilitli", 19, Renk.SOLUK)
		else:
			var y: int = int(yildizlar.get(str(i), 0))
			for k in 3:
				_yildiz(r.position + Vector2(kg * 0.5 - 46 + k * 46, 110), 17.0, k < y)
	_dugme(Rect2(40, e.y - 80, 160, 50), "Geri", "menu", null, 22)
	_yazi(Vector2(0, e.y - 40), "Enter: seçili bölüm      Esc: geri", 19, Renk.SOLUK, e.x, HORIZONTAL_ALIGNMENT_CENTER, 4)


func _hud(e: Vector2) -> void:
	if dunya == null:
		return
	var b := dunya.bolum
	# Sol üst: bölüm adı.
	var ad := "%d. %s" % [dunya.bolum_no + 1, b["ad"]]
	_yazi(Vector2(22, 40), ad, 26, Renk.YAZI, -1, HORIZONTAL_ALIGNMENT_LEFT, 7)
	# Orta üst: halat gerilimi.
	var g := _gosterilen_gerilim
	var bar := Rect2(e.x * 0.5 - 160, 18, 320, 26)
	draw_rect(Rect2(bar.position + Vector2(4, 5), bar.size), Color(0, 0, 0, 0.3))
	draw_rect(bar, Renk.MUREKKEP)
	var renk := Renk.IYI.lerp(Renk.ALTIN, clampf(g * 2.0, 0.0, 1.0)).lerp(Renk.KOTU, clampf(g * 2.0 - 1.0, 0.0, 1.0))
	if g > 0.7 and fmod(zaman, 0.2) < 0.1:
		renk = Renk.YAZI
	draw_rect(Rect2(bar.position + Vector2(4, 4), Vector2((bar.size.x - 8) * clampf(g, 0.0, 1.0), bar.size.y - 8)), renk)
	draw_rect(bar, Renk.MUREKKEP, false, 3.0)
	_yazi(Vector2(bar.position.x, bar.end.y + 22), "HALAT", 18, Renk.YAZI, bar.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	# Sağ üst: süre ve cıvata.
	var hedef: float = b.get("hedef_sn", 60.0)
	var sure_renk := Renk.YAZI if dunya.t <= hedef else Renk.SOLUK
	_yazi(Vector2(e.x - 260, 40), sure_yazi(dunya.t) + "  /  " + sure_yazi(hedef), 26, sure_renk, 240, HORIZONTAL_ALIGNMENT_RIGHT, 7)
	var cv := "Cıvata %d/%d" % [dunya.alinan_civata(), dunya.civatalar.size()]
	_yazi(Vector2(e.x - 260, 72), cv, 22, Renk.CIVATA, 240, HORIZONTAL_ALIGNMENT_RIGHT, 6)
	# Bildirimler.
	var y := 120.0
	for n: Dictionary in _bildirim:
		var al := clampf(float(n["omur"]) * 2.0, 0.0, 1.0)
		_yazi(Vector2(0, y), n["metin"], 26, Color(n["renk"], al), e.x, HORIZONTAL_ALIGNMENT_CENTER, 7)
		y += 34.0
	# İpucu: bölümün ilk saniyeleri.
	if dunya.t < 9.0 and mod == "oyun":
		var al2 := clampf((9.0 - dunya.t) * 0.8, 0.0, 1.0)
		var ip: String = b.get("ipucu", "")
		var r := Rect2(e.x * 0.5 - 430, e.y - 92, 860, 52)
		draw_rect(r, Color(Renk.PANEL, 0.85 * al2))
		draw_rect(r, Color(Renk.PANEL_KENAR, al2), false, 2.0)
		_yazi(Vector2(r.position.x, r.position.y + 34), ip, 22, Color(Renk.YAZI, al2), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# Alt satır: tuşlar.
	var tus := "R: baştan    Esc: duraklat"
	if oyuncu_sayisi == 1:
		tus = "Boşluk: yardımcı dursun    Tab: araba değiştir    " + tus
	_yazi(Vector2(0, e.y - 14), tus, 17, Color(Renk.YAZI, 0.75), e.x, HORIZONTAL_ALIGNMENT_CENTER, 4)


func _duraklat(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.5))
	var r := Rect2(e.x * 0.5 - 200, e.y * 0.5 - 170, 400, 340)
	_panel(r)
	_yazi(Vector2(r.position.x, r.position.y + 56), "Duraklatıldı", 34, Renk.ALTIN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var x := r.position.x + 60
	var g := r.size.x - 120
	_dugme(Rect2(x, r.position.y + 90, g, 48), "Devam", "surdur", null, 24, true)
	_dugme(Rect2(x, r.position.y + 150, g, 48), "Bölümü baştan", "tekrar", null, 22)
	_dugme(Rect2(x, r.position.y + 210, g, 48), "Bölümler", "secim", null, 22)
	_dugme(Rect2(x, r.position.y + 270, g * 0.48, 40), "Menü", "menu", null, 20)
	_dugme(Rect2(x + g * 0.52, r.position.y + 270, g * 0.48, 40), "Ses: " + ("Açık" if ses_acik else "Kapalı"), "ses", null, 18)


func _son_panel(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.45))
	var r := Rect2(e.x * 0.5 - 270, e.y * 0.5 - 220, 540, 440)
	_panel(r)
	var son_bolum: bool = _son.get("son_bolum", false)
	_yazi(Vector2(r.position.x, r.position.y + 58), "Hepsi bitti!" if son_bolum else "Bölüm tamam!", 38, Renk.ALTIN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
	var y: int = _son.get("yildiz", 1)
	for k in 3:
		var gecikme := 0.25 + k * 0.3
		var olcek := clampf((_son_t - gecikme) * 5.0, 0.0, 1.0)
		var dolu := k < y and _son_t > gecikme
		var buyu := 1.0 + (0.3 * sin(clampf((_son_t - gecikme) * 5.0, 0.0, 1.0) * PI) if dolu else 0.0)
		_yildiz(Vector2(r.get_center().x - 80 + k * 80, r.position.y + 112), 30.0, dolu, maxf(olcek, 0.6) * buyu)
	var satir := r.position.y + 180
	var hedef: float = _son.get("hedef", 60.0)
	var t: float = _son.get("t", 0.0)
	_satir(r, satir, "Süre", sure_yazi(t) + ("  (hedef tuttu)" if t <= hedef else "  (hedef " + sure_yazi(hedef) + ")"), Renk.IYI if t <= hedef else Renk.YAZI)
	_satir(r, satir + 36, "Cıvata", "%d / %d" % [_son.get("civata", 0), _son.get("toplam", 0)], Renk.IYI if _son.get("civata", 0) == _son.get("toplam", 0) else Renk.YAZI)
	var kim: Array = _son.get("kopma_kim", [0, 0])
	var kopma_yazi := "hiç kopmadı" if kim[0] + kim[1] == 0 else "%s %d, %s %d" % [Renk.ARABA_AD[0], kim[0], Renk.ARABA_AD[1], kim[1]]
	_satir(r, satir + 72, "Kopma", kopma_yazi, Renk.IYI if kim[0] + kim[1] == 0 else Renk.YAZI)
	_satir(r, satir + 108, "Düşme", str(_son.get("dusme", 0)), Renk.YAZI)
	if kim[0] != kim[1]:
		var suclu := 0 if kim[0] > kim[1] else 1
		_yazi(Vector2(r.position.x, satir + 150), "Halatı en çok %s çekti." % Renk.ARABA_AD[suclu], 20, Renk.ARABA[suclu], r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	var by := r.end.y - 74
	var x := r.position.x + 30
	if son_bolum:
		_dugme(Rect2(x, by, 230, 50), "Bölümler", "secim", null, 22, true)
	else:
		_dugme(Rect2(x, by, 230, 50), "Sonraki (Enter)", "sonraki", null, 22, true)
	_dugme(Rect2(x + 245, by, 120, 50), "Tekrar", "tekrar", null, 22)
	_dugme(Rect2(x + 380, by, 100, 50), "Liste", "secim", null, 20)


func _satir(r: Rect2, y: float, ad: String, deger: String, renk: Color) -> void:
	_yazi(Vector2(r.position.x + 60, y), ad, 22, Renk.SOLUK)
	_yazi(Vector2(r.position.x + 180, y), deger, 22, renk)
