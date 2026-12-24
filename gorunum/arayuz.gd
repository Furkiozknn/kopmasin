extends Control
## Bütün arayüz: menü, bölüm seçimi, oyun içi gösterge, duraklatma, bölüm sonu, geçiş perdesi.
## Fare tıklaması event.position ile çözülür; düğme alanları her çizimde yeniden kurulur.

const Kayit = preload("res://gorunum/kayit.gd")      # tek çizimde toplama
signal istek(eylem: String, veri: Variant)

var mod := "menu" # menu, secim, oyun, duraklat, son
var dunya: Dunya
var ses_acik := true
var muzik_acik := true
var web := false
var dokunmatik := false # ekran tuşları açık: ipucu şeridi üste çıkar, düğmelerin altında kalmasın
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
static var _kutular := {}
var _cubuk := Node2D.new() # halat gerilimi
var _imza: Array = []
var _cizim_t := 0.0
var _arac := Node2D.new() # menüdeki iki çekici: kabartmalı cisim gölgelendiricisiyle
var _kb_sec := 0 # klavyeyle seçili kart
var mesai_rekor: Dictionary = {} # "1"/"2" kişi -> [puan, dalga]
var gorunus := {} # marketten takılanlar (menüdeki araçlar da giyer)
var para := 0 # cıvata
var yeni_urun := false # alınabilecek ürün var
var bitis_yon := Vector2.ZERO # bitiş ekranın dışındayken ona doğru yön
var _ok := Node2D.new() # kenardaki bitiş oku: her kare, yazısız
var engeller := Callable() # () -> [[merkez, yarıçap]]: ekran tuşları, bitiş oku altlarına girmez
var parmak := false # dokunarak oynanıyor (menüde de): alt satırlar büyük ve koyu şeritte
var _ipucu_alt := 0.0 # üstteki ipucu şeridinin alt kenarı, yoksa 0
const SUTUN := 6
const MESAI_KART := 15 # bölümlerden sonraki kart: Gece Mesaisi, hep açık


func _ready() -> void:
	_font = ThemeDB.fallback_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var m := ShaderMaterial.new()
	m.shader = preload("res://gorunum/cisim.gdshader")
	m.set_shader_parameter("yonler", preload("res://gorunum/parca.gd").YONLER)
	_arac.material = m
	_arac.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_arac.draw.connect(_arac_ciz)
	add_child(_arac)
	_cubuk.show_behind_parent = true
	_cubuk.draw.connect(_cubuk_ciz)
	add_child(_cubuk)
	_ok.show_behind_parent = true
	_ok.draw.connect(_ok_ciz)
	add_child(_ok)


func _process(dt: float) -> void:
	zaman += dt
	_son_t += dt
	_perde = maxf(0.0, _perde - dt)
	for b: Dictionary in _bildirim:
		b["omur"] -= dt
	_bildirim = _bildirim.filter(func(b: Dictionary) -> bool: return b["omur"] > 0.0)
	if dunya != null:
		_gosterilen_gerilim = lerpf(_gosterilen_gerilim, dunya.gerilim, 1.0 - exp(-14.0 * dt))
	_yenile(dt)
	_arac.visible = mod == "menu"
	if _arac.visible:
		_arac.queue_redraw()


func _ustunde() -> int:
	for i in _dugmeler.size():
		if (_dugmeler[i][0] as Rect2).has_point(_fare):
			return i
	return -1


## Oyunda gösterge yalnız içeriği değişince çizilir (yazılar web'de pahalı); halat çubuğu ayrı düğümde her kare.
func _yenile(dt: float) -> void:
	_cubuk.visible = mod in ["oyun", "duraklat", "son"] and dunya != null
	if _cubuk.visible:
		_cubuk.queue_redraw()
	_ok.visible = mod == "oyun" and bitis_yon != Vector2.ZERO
	if _ok.visible:
		_ok.queue_redraw()
	if mod == "son" or _perde > 0.0 or dunya == null:
		_imza = []
		queue_redraw()
		return
	_cizim_t -= dt
	if _cizim_t > 0.0:
		return
	_cizim_t = 0.05
	var im := [size, mod, dunya.bolum_no, sure_yazi(dunya.t) if mod in ["oyun", "duraklat"] else "", parmak, dokunmatik, dunya.alinan_civata() if mod == "oyun" else 0, oyuncu_sayisi, TranslationServer.get_locale(), int(clampf((9.0 - dunya.t) * 0.8, 0.0, 1.0) * 10.0)]
	if dunya is Mesai:
		var m: Mesai = dunya
		im.append_array([m.puan, m.kombo, m.dalga, m.kalan_robot()])
	if mod != "oyun":
		im.append_array([_ustunde(), ses_acik, muzik_acik, _kb_sec, acik_bolum, yildizlar.hash(), mesai_rekor.hash(), web, para, yeni_urun])
	for b: Dictionary in _bildirim:
		im.append_array([b["metin"], int(minf(float(b["omur"]), 0.5) * 20.0)])
	if im != _imza:
		_imza = im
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
	var son := mini(acik_bolum, Bolumler.liste().size() - 1)
	var h := _kb_sec + yon
	_kb_sec = MESAI_KART if h > son and yon > 0 else clampi(h, 0, son)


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
	var kalk := -2.0 if ust else 0.0
	var rr := Rect2(r.position + Vector2(0, kalk), r.size)
	_kutu(Rect2(rr.position, r.size + Vector2(0, 6 - kalk)).grow(2.5), Renk.MUREKKEP, Color(0, 0, 0, 0), 0, 12, 9)
	_kutu(Rect2(rr.position + Vector2(0, 10), r.size + Vector2(0, -4 - kalk)), taban.darkened(0.38), Color(0, 0, 0, 0), 0, 10)
	_kutu(rr, taban.lightened(0.12) if ust else taban, taban.lightened(0.42), 2, 10)
	_yazi(rr.position + Vector2(0, rr.size.y * 0.5 + boy * 0.36), metin, boy, Renk.MUREKKEP, rr.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _yazi(p: Vector2, metin: String, boy: int, renk: Color, gen: float = -1.0, hiza := HORIZONTAL_ALIGNMENT_LEFT, kenar := 0) -> void:
	metin = tr(metin)
	if kenar > 0:
		draw_string_outline(_font, p, metin, hiza, gen, boy, kenar, Color(Renk.MUREKKEP, renk.a))
	draw_string(_font, p, metin, hiza, gen, boy, renk)


## Yuvarlak köşeli kutu; aynı biçim bir kez kurulur.
func _kutu(r: Rect2, renk: Color, kenar := Color(0, 0, 0, 0), kal := 0, yc := 8, golge := 0, c: CanvasItem = self) -> void:
	var ad := [renk, kenar, kal, yc, golge]
	if not _kutular.has(ad):
		var k := StyleBoxFlat.new()
		k.bg_color = renk
		k.border_color = kenar
		k.set_border_width_all(kal)
		k.set_corner_radius_all(yc)
		k.corner_detail = 5
		if golge > 0:
			k.shadow_color = Color(0, 0, 0, 0.4)
			k.shadow_size = golge
			k.shadow_offset = Vector2(0, golge * 0.5)
		if _kutular.size() > 90:
			_kutular.clear()
		_kutular[ad] = k
	c.draw_style_box(_kutular[ad], r)


func _panel(r: Rect2) -> void:
	_kutu(r, Renk.PANEL, Color(Renk.PANEL_KENAR, 0.8), 3, 16, 16)


func _yildiz(m: Vector2, r: float, dolu: bool, olcek: float = 1.0) -> void:
	var _k := Kayit.new(self)
	var poli := PackedVector2Array()
	for k in 10:
		var rr := r * olcek * (1.0 if k % 2 == 0 else 0.45)
		poli.append(m + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * rr)
	var golge := PackedVector2Array()
	for q: Vector2 in poli:
		golge.append(q + Vector2(3, 4))
	_k.draw_colored_polygon(golge, Color(0, 0, 0, 0.3))
	_k.draw_colored_polygon(poli, Renk.ALTIN if dolu else Color(Renk.MUREKKEP, 0.6))
	poli.append(poli[0])
	_k.draw_polyline(poli, Renk.MUREKKEP, 2.5)
	_k.bas(self)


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


## Başlığın altında halatla bağlı iki çekici.
func _arac_ciz() -> void:
	var m := Vector2(size.x * 0.5, size.y * 0.28)
	var a := m + Vector2(-160, 64)
	var b := m + Vector2(160, 64)
	var nokta := PackedVector2Array()
	for k in 25:
		var t := float(k) / 24.0
		nokta.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * (14.0 + sin(zaman * 2.0) * 6.0)))
	var sahne_s: GDScript = preload("res://gorunum/sahne.gd")
	for p: Vector2 in [a, b]:
		sahne_s.parca(_arac, "g_araba", p + Vector2(8, 12), 0.0, Vector2.ONE * 1.9, Color(0, 0, 0, 0.5))
	_arac.draw_set_transform(Vector2.ZERO)
	var kc := Kayit.new()
	var ozel: String = gorunus.get("halat", "")
	kc.draw_polyline(Transform2D(0.0, Vector2(6, 10)) * nokta, Color(0, 0, 0, 0.3), 11.0)
	if ozel != "":
		sahne_s.ozel_halat(kc, nokta, 9.5, 0.0, ozel, zaman)
		kc.bas(_arac)
		_arac_ikili(sahne_s, a, b)
		return
	kc.draw_polyline(nokta, Renk.MUREKKEP, 14.0)
	kc.draw_polyline(nokta, Renk.HALAT_KOYU, 9.5)
	kc.draw_polyline(Transform2D(0.0, Vector2(-1, -1.6)) * nokta, Renk.HALAT.lightened(0.15), 5.0)
	for k in range(4, 46):
		var u := k / 50.0 * 24.0
		var p := nokta[int(u)].lerp(nokta[int(u) + 1], u - int(u))
		kc.draw_line(p + Vector2(-3, -4.4), p + Vector2(3, 4.4), Renk.HALAT_KOYU.darkened(0.45), 1.8)
	kc.bas(_arac)
	_arac_ikili(sahne_s, a, b)


func _arac_ikili(sahne_s: GDScript, a: Vector2, b: Vector2) -> void:
	sahne_s.araba(_arac, a, PI, 0, 1.9, 0.0, sin(zaman * 3.0))
	sahne_s.araba(_arac, b, 0.0, 1, 1.9, 0.0, -sin(zaman * 3.0))
	var k := Kayit.new(_arac)
	sahne_s.sus(k, a, PI, 1.9, gorunus.get("sus", ""), zaman)
	sahne_s.sus(k, b, 0.0, 1.9, gorunus.get("sus", ""), zaman + 0.7)
	k.bas(_arac)


func _menu(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.35))
	var m := Vector2(e.x * 0.5, e.y * 0.28)
	_baslik(m, 104)
	_yazi(Vector2(0, m.y + 128), "İki küçük çekici, bir halat. Halat koparsa baştan.", 24, Renk.YAZI, e.x, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var g := 340.0
	var y := m.y + 168
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y, g, 56), "Tek kişi", "kisi", 1, 28, true)
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y + 72, g, 56), "İki kişi (aynı klavye)", "kisi", 2, 26, true)
	_market_dugme(Rect2(e.x * 0.5 - g * 0.5, y + 144, g, 52), 24)
	var alt := [["Hikâye", "hikaye", 112.0], ["Ses: " + ("Açık" if ses_acik else "Kapalı"), "ses", 163.0], ["Müzik: " + ("Açık" if muzik_acik else "Kapalı"), "muzik", 163.0]]
	if not web:
		alt.append(["Çıkış", "cikis", 102.0])
	var x: float = (e.x - alt.reduce(func(t: float, d: Array) -> float: return t + d[2] + 13.0, -13.0)) * 0.5
	for d: Array in alt:
		_dugme(Rect2(x, y + 212, d[2], 46), d[0], d[1], null, 20)
		x += d[2] + 13.0
	_alt_satir(e.y - 54, "1. oyuncu: W A S D      2. oyuncu: yön tuşları", 21, Renk.YAZI, 5)
	_alt_satir(e.y - 20 if parmak else e.y - 24, "Tek kişide: yön tuşları ya da WASD, Boşluk yardımcıyı durdurur, Tab araba değiştirir", 19, Renk.SOLUK, 5)


## Ekranın altındaki açıklama. Parmakla büyük ve koyu şeritte: küçük, soluk yazı telefonda zeminden seçilmiyordu.
func _alt_satir(y: float, metin: String, boy: int, renk: Color, kenar: int) -> void:
	if parmak:
		boy = 22
		renk = Renk.YAZI
		kenar = 0
		var gen := _font.get_string_size(tr(metin), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 36.0
		_kutu(Rect2((size.x - gen) * 0.5, y - 23, gen, 31), Color(Renk.MUREKKEP, 0.74), Color(0, 0, 0, 0), 0, 10)
	_yazi(Vector2(0, y), metin, boy, renk, size.x, HORIZONTAL_ALIGNMENT_CENTER, kenar)


## Üstünde cıvata sayısı; alınabilecek ürün varsa köşesinde nokta yanar.
func _market_dugme(r: Rect2, boy: int) -> void:
	_dugme(r, "Market · %d cıvata" % para, "market", null, boy)
	if yeni_urun:
		draw_circle(r.position + Vector2(r.size.x - 8, 6), 10.0, Renk.MUREKKEP)
		draw_circle(r.position + Vector2(r.size.x - 8, 6), 7.5, Renk.IYI)


func _secim(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.55))
	_yazi(Vector2(0, 70), "Bölümler", 46, Renk.ALTIN, e.x, HORIZONTAL_ALIGNMENT_CENTER, 12)
	_dugme(Rect2(e.x * 0.5 - 170, 92, 340, 44), ("Tek kişi" if oyuncu_sayisi == 1 else "İki kişi") + "  (değiştir)", "kisi_degistir", null, 21)
	var liste := Bolumler.liste()
	var sutun := SUTUN
	var kg := minf(230.0, (e.x - 100.0) / sutun - 20.0)
	var kh := 128.0
	var bas := Vector2(e.x * 0.5 - (kg + 20.0) * sutun * 0.5 + 10.0, 156)
	for i in liste.size():
		var r := Rect2(bas + Vector2((i % sutun) * (kg + 20.0), (i / sutun) * (kh + 16.0)), Vector2(kg, kh))
		var kilitli := i > acik_bolum
		var secili := i == _kb_sec
		if not kilitli:
			_dugmeler.append([r, "bolum", i])
		var ust := r.has_point(_fare) and not kilitli
		var renk := Renk.DUVAR_YAN.darkened(0.4) if kilitli else (Renk.DUVAR_UST.lightened(0.08) if ust else Renk.DUVAR_UST)
		_kutu(r.grow(3), Renk.ALTIN if secili and not kilitli else Renk.MUREKKEP, Color(0, 0, 0, 0), 0, 13, 9)
		_kutu(r, renk, renk.lightened(0.3), 2, 10)
		_yazi(r.position + Vector2(12, 42), str(i + 1), 34, Renk.MUREKKEP if not kilitli else Renk.SOLUK)
		# Ad karta sığana kadar küçülür.
		var boy := 20
		while boy > 12 and _font.get_string_size(tr(liste[i]["ad"]), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > kg - 64.0:
			boy -= 1
		_yazi(r.position + Vector2(58, 38), liste[i]["ad"], boy, Renk.MUREKKEP if not kilitli else Renk.SOLUK)
		if kilitli:
			_yazi(r.position + Vector2(58, 72), "Kilitli", 19, Renk.SOLUK)
		else:
			var y: int = int(yildizlar.get(str(i), 0))
			for k in 3:
				_yildiz(r.position + Vector2(kg * 0.5 - 42 + k * 42, 100), 14.0, k < y)
	var mr := Rect2(bas + Vector2((MESAI_KART % sutun) * (kg + 20.0), (MESAI_KART / sutun) * (kh + 16.0)), Vector2(kg, kh))
	_mesai_kart(mr)
	_dugme(Rect2(40, e.y - 80, 130, 50), "Geri", "menu", null, 22)
	_market_dugme(Rect2(186, e.y - 80, 270, 50), 21)
	_alt_satir(e.y - 40, "Enter: seçili bölüm      Esc: geri", 19, Renk.SOLUK, 4)


func _mesai_kart(r: Rect2) -> void:
	_dugmeler.append([r, "bolum", MESAI_KART])
	var secili := _kb_sec == MESAI_KART
	_kutu(r.grow(3), Renk.ALTIN if secili else Renk.MUREKKEP, Color(0, 0, 0, 0), 0, 13, 9)
	_kutu(r, Color(0.2, 0.2, 0.34).lightened(0.08 if r.has_point(_fare) else 0.0), Color(0.42, 0.42, 0.62), 2, 10)
	var l := r.position + r.size - Vector2(36, 38)
	for k in 8:
		draw_circle(l, 34.0 - k * 3.6, Color(Renk.LAMBA_ISIK, 0.055))
	draw_circle(l, 9.0, Renk.LAMBA_ISIK)
	_yazi(r.position + Vector2(16, 42), "Gece Mesaisi", 23, Renk.LAMBA_ISIK)
	_yazi(r.position + Vector2(16, 70), "Halatla robot biç", 17, Renk.YAZI)
	var rk: Array = mesai_rekor.get(str(oyuncu_sayisi), [])
	if rk.size() == 2:
		_yazi(r.position + Vector2(16, 97), "Rekor %d" % int(rk[0]), 20, Renk.ALTIN)
		_yazi(r.position + Vector2(16, 119), "%d. dalga" % int(rk[1]), 18, Renk.SOLUK)
	else:
		_yazi(r.position + Vector2(16, 106), "Hep açık", 18, Renk.SOLUK)


## Orta üst: halat gerilimi.
func _cubuk_ciz() -> void:
	var yok := Color(0, 0, 0, 0)
	var g := _gosterilen_gerilim
	var bar := Rect2(size.x * 0.5 - 160, 18, 320, 26)
	_kutu(bar.grow(1), Color(0.10, 0.09, 0.12, 0.94), Color(1, 1, 1, 0.22), 2, 13, 7, _cubuk)
	var gk := snappedf(g, 0.05) # renk basamaklı: kutu biçimleri yeniden kullanılsın
	var renk := Renk.IYI.lerp(Renk.ALTIN, clampf(gk * 2.0, 0.0, 1.0)).lerp(Renk.KOTU, clampf(gk * 2.0 - 1.0, 0.0, 1.0))
	if g > 0.7 and fmod(zaman, 0.2) < 0.1:
		renk = Renk.YAZI
	if g > 0.02:
		var dolu := Rect2(bar.position + Vector2(4, 4), Vector2(maxf(18.0, (bar.size.x - 8) * clampf(g, 0.0, 1.0)), bar.size.y - 8))
		_kutu(dolu, renk, yok, 0, 9, 0, _cubuk)
		_kutu(Rect2(dolu.position + Vector2(6, 3), Vector2(maxf(6.0, dolu.size.x - 12), 4)), Color(1, 1, 1, 0.32), yok, 0, 2, 0, _cubuk)
	for k in 3: # çeyrek çizgileri
		_cubuk.draw_rect(Rect2(bar.position.x + bar.size.x * (k + 1) / 4.0 - 1, bar.position.y + 5, 2, bar.size.y - 10), Color(0, 0, 0, 0.35))


## Bitiş okunun yeri: ekran kenarı, telefonda ekran tuşlarının önü. Yönü değişmez, yalnız ortaya yaklaşır.
func _ok_yeri() -> Vector2:
	var orta := size * 0.5
	var y := bitis_yon.normalized()
	var ust := maxf(140.0, _ipucu_alt + 66.0)
	var ic := Rect2(78, ust, size.x - 156, size.y - 130 - ust) # üst gösterge, alt ipucu ve kenar boşluğu dışında
	var tx := ((ic.end.x if y.x > 0.0 else ic.position.x) - orta.x) / y.x if absf(y.x) > 0.001 else INF
	var ty := ((ic.end.y if y.y > 0.0 else ic.position.y) - orta.y) / y.y if absf(y.y) > 0.001 else INF
	var uzak := minf(tx, ty)
	if dokunmatik and engeller.is_valid():
		var daire: Array = engeller.call()
		for tur in 3: # birinin önüne çekilince ötekinin altına girebilir
			for d: Array in daire:
				var c := (d[0] as Vector2) - orta
				var yari := pow(d[1] + 37.0, 2.0) - pow(c.cross(y), 2.0)
				if yari > 0.0 and uzak + 30.0 > c.dot(y) - sqrt(yari) and uzak < c.dot(y) + sqrt(yari):
					uzak = c.dot(y) - sqrt(yari) - 30.0
	return orta + y * maxf(uzak, 80.0)


## Bitiş ekranın dışındayken ona bakan ok ve damalı bayrak.
func _ok_ciz() -> void:
	var y := bitis_yon.normalized()
	var p := _ok_yeri()
	var yan := y.orthogonal()
	var uc := 46.0 + 4.0 * sin(zaman * 5.0)
	_ok.draw_colored_polygon(PackedVector2Array([p + y * (uc + 6.0), p + y * 22.0 + yan * 22.0, p + y * 22.0 - yan * 22.0]), Renk.MUREKKEP)
	_ok.draw_colored_polygon(PackedVector2Array([p + y * uc, p + y * 25.0 + yan * 16.0, p + y * 25.0 - yan * 16.0]), Renk.ALTIN)
	_ok.draw_circle(p, 29.0, Renk.MUREKKEP)
	_ok.draw_circle(p, 26.0, Renk.ALTIN)
	_ok.draw_circle(p, 22.0, Renk.MUREKKEP)
	for i in 4:
		for j in 3:
			_ok.draw_rect(Rect2(p + Vector2(i * 7 - 14, j * 7 - 10.5), Vector2(7, 7)), Renk.BAYRAK_A if (i + j) % 2 == 0 else Renk.MUREKKEP.lightened(0.12))


func _hud(e: Vector2) -> void:
	if dunya == null:
		return
	var mesai := dunya as Mesai
	var b := dunya.bolum
	# Sol üst: bölüm adı.
	var ad: String = "%d. %s" % [dunya.bolum_no + 1, b["ad"]] if mesai == null else ("Dalga %d" % mesai.dalga if mesai.dalga > 0 else "Gece Mesaisi")
	if mesai != null and mesai.dalga > 0:
		_yazi(Vector2(150, 40), "Kalan robot %d" % mesai.kalan_robot(), 20, Renk.SOLUK, -1, HORIZONTAL_ALIGNMENT_LEFT, 6)
	_yazi(Vector2(22, 40), ad, 26, Renk.YAZI, -1, HORIZONTAL_ALIGNMENT_LEFT, 7)
	var bar := Rect2(e.x * 0.5 - 160, 18, 320, 26)
	_yazi(Vector2(bar.position.x, bar.end.y + 22), "HALAT", 18, Renk.YAZI, bar.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	if mesai != null:
		_mesai_puan(e, mesai)
	else:
		_sure_civata(e, b)
	# Bildirimler.
	var ilk := mesai == null and dunya.bolum_no == 0 # ilk bölüm tuşları da yazar
	var ip_sn := 14.0 if ilk else 9.0
	var y := 120.0 if not dokunmatik or dunya.t >= ip_sn else (204.0 if ilk else 172.0)
	for n: Dictionary in _bildirim:
		var al := clampf(float(n["omur"]) * 2.0, 0.0, 1.0)
		_yazi(Vector2(0, y), n["metin"], 26, Color(n["renk"], al), e.x, HORIZONTAL_ALIGNMENT_CENTER, 7)
		y += 34.0
	# İpucu: bölümün ilk saniyeleri.
	_ipucu_alt = 0.0
	if dunya.t < ip_sn and mod == "oyun":
		var al2 := clampf((ip_sn - dunya.t) * 0.8, 0.0, 1.0)
		var ip: String = b.get("ipucu", "")
		var r := Rect2(e.x * 0.5 - 430, 84.0 if dokunmatik else e.y - (124 if ilk else 92), 860, 84 if ilk else 52)
		_ipucu_alt = r.end.y if dokunmatik else 0.0
		var ak := snappedf(al2, 0.1)
		_kutu(r, Color(Renk.PANEL, 0.88 * ak), Color(Renk.PANEL_KENAR, ak), 2, 14)
		_yazi(Vector2(r.position.x, r.position.y + 34), ip, 22, Color(Renk.YAZI, al2), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if ilk:
			_yazi(Vector2(r.position.x, r.position.y + 66), "W: gaz    A D: direksiyon    S: geri" if oyuncu_sayisi == 1 else "1. oyuncu: W gaz, A D direksiyon, S geri    2. oyuncu: yön tuşları", 22, Color(Renk.ALTIN, al2), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# Alt satır: tuşlar.
	var tus := "R: baştan    Esc: duraklat"
	if oyuncu_sayisi == 1:
		tus = "Boşluk: yardımcı dursun    Tab: araba değiştir    " + tus
	_alt_satir(e.y - 14, tus, 17, Renk.YAZI, 7)


func _sure_civata(e: Vector2, b: Dictionary) -> void:
	# Sağ üst: süre ve cıvata.
	var hedef := dunya.hedef()
	var sure_renk := Renk.YAZI if dunya.t <= hedef else Renk.SOLUK
	_yazi(Vector2(e.x - 260, 40), sure_yazi(dunya.t) + "  /  " + sure_yazi(hedef), 26, sure_renk, 240, HORIZONTAL_ALIGNMENT_RIGHT, 7)
	var cv := "Cıvata %d/%d" % [dunya.alinan_civata(), dunya.civatalar.size()]
	_yazi(Vector2(e.x - 260, 72), cv, 22, Renk.CIVATA, 240, HORIZONTAL_ALIGNMENT_RIGHT, 6)


func _mesai_puan(e: Vector2, m: Mesai) -> void:
	_yazi(Vector2(e.x - 260, 42), str(m.puan), 32, Renk.ALTIN, 240, HORIZONTAL_ALIGNMENT_RIGHT, 8)
	if m.kombo > 1:
		_yazi(Vector2(e.x - 420, 40), "x%d" % mini(m.kombo, 8), 26 + mini(m.kombo, 8), Renk.CIVATA, 240, HORIZONTAL_ALIGNMENT_RIGHT, 7)


func _duraklat(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.5))
	var r := Rect2(e.x * 0.5 - 200, e.y * 0.5 - 170, 400, 340)
	_panel(r)
	_yazi(Vector2(r.position.x, r.position.y + 56), "Duraklatıldı", 34, Renk.ALTIN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var x := r.position.x + 60
	var g := r.size.x - 120
	_dugme(Rect2(x, r.position.y + 90, g, 48), "Devam", "surdur", null, 24, true)
	_dugme(Rect2(x, r.position.y + 150, g, 48), "Baştan" if dunya is Mesai else "Bölümü baştan", "tekrar", null, 22)
	_dugme(Rect2(x, r.position.y + 210, g, 48), "Bölümler", "secim", null, 22)
	_dugme(Rect2(x - 30, r.position.y + 270, 84, 40), "Menü", "menu", null, 18)
	_dugme(Rect2(x + 62, r.position.y + 270, 114, 40), "Ses: " + ("Açık" if ses_acik else "Kapalı"), "ses", null, 15)
	_dugme(Rect2(x + 184, r.position.y + 270, 126, 40), "Müzik: " + ("Açık" if muzik_acik else "Kapalı"), "muzik", null, 15)


func _son_panel(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.MUREKKEP, 0.45))
	var r := Rect2(e.x * 0.5 - 285, e.y * 0.5 - 250, 570, 500)
	_panel(r)
	if _son.has("mesai"):
		_mesai_son(r)
		return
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
	_odul_yaz(r)
	if kim[0] != kim[1]:
		var suclu := 0 if kim[0] > kim[1] else 1
		_yazi(Vector2(r.position.x, satir + 150), "Halatı en çok %s çekti." % Renk.ARABA_AD[suclu], 20, Renk.ARABA[suclu], r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	var by := r.end.y - 72
	var x := r.position.x + 22
	if son_bolum:
		_dugme(Rect2(x, by, 200, 50), "Bölümler", "secim", null, 21, true)
	else:
		_dugme(Rect2(x, by, 200, 50), "Sonraki (Enter)", "sonraki", null, 21, true)
	_dugme(Rect2(x + 212, by, 100, 50), "Tekrar", "tekrar", null, 20)
	_dugme(Rect2(x + 324, by, 84, 50), "Liste", "secim", null, 20)
	_dugme(Rect2(x + 420, by, 106, 50), "Market", "market", null, 20)


## Bölüm sonunda kazanılan cıvata, seviye ve markette açılan ürünler.
func _odul_yaz(r: Rect2) -> void:
	var y := r.end.y - 122
	var acilan: String = _son.get("acilan", "")
	_kutu(Rect2(r.position.x + 22, y - 25, r.size.x - 44, 62 if acilan != "" else 36), Color(Renk.MUREKKEP, 0.55), Color(Renk.CIVATA, 0.35), 1, 9)
	_yazi(Vector2(r.position.x, y), "+%d cıvata (toplam %d)  ·  Seviye %d, +%d puan" % [_son["odul"], _son["para"], _son["sev"], _son["puan_ek"]], 19, Renk.CIVATA, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	if acilan != "":
		_yazi(Vector2(r.position.x + 30, y + 25), "Markette açıldı: %s" % acilan, 16, Renk.IYI, r.size.x - 60, HORIZONTAL_ALIGNMENT_CENTER, 3)


func _satir(r: Rect2, y: float, ad: String, deger: String, renk: Color) -> void:
	_yazi(Vector2(r.position.x + 60, y), ad, 22, Renk.SOLUK)
	_yazi(Vector2(r.position.x + 180, y), deger, 22, renk)


func _mesai_son(r: Rect2) -> void:
	_yazi(Vector2(r.position.x, r.position.y + 58), "Şantiye karardı", 38, Renk.ALTIN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
	var sayi := int(float(_son["puan"]) * clampf(_son_t / 0.8, 0.0, 1.0))
	_yazi(Vector2(r.position.x, r.position.y + 128), str(sayi), 58, Renk.YAZI, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
	var rekor: bool = _son["yeni_rekor"]
	_yazi(Vector2(r.position.x, r.position.y + 160), "Yeni rekor!" if rekor else "Rekor %d" % int(_son["rekor"]), 22, Renk.IYI if rekor else Renk.SOLUK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	var y := r.position.y + 204
	_satir(r, y, "Dayanma", "%d. dalga, %s" % [_son["dalga"], sure_yazi(_son["t"])], Renk.YAZI)
	_satir(r, y + 34, "Biçilen", "%d robot" % _son["bicilen"], Renk.YAZI)
	_satir(r, y + 68, "En kombo", "x%d" % _son["kombo"], Renk.YAZI)
	_satir(r, y + 102, "Kopma", "hiç kopmadı" if _son["kopma"] == 0 else str(_son["kopma"]), Renk.IYI if _son["kopma"] == 0 else Renk.YAZI)
	_odul_yaz(r)
	var x := r.position.x + 22
	_dugme(Rect2(x, r.end.y - 72, 260, 50), "Yeni mesai (Enter)", "tekrar", null, 22, true)
	_dugme(Rect2(x + 274, r.end.y - 72, 116, 50), "Liste", "secim", null, 21)
	_dugme(Rect2(x + 404, r.end.y - 72, 122, 50), "Market", "market", null, 21)
