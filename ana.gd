extends Node2D
## Oyun döngüsü: tuşları araba girdisine çevirir, Dunya'yı adımlar, olayları görünüme ve sese aktarır.
## Oyun durumu (Dunya) girdiden ayrıdır: her araba için {"gaz","don","fren"} sözlüğü verilir.

const KAYIT := "user://kopmasin_kayit.json"
const DENEME := "user://kopmasin_deneme.json"   # denemeler oyuncunun kaydına yazmaz

var dunya: Dunya
var sahne: Node2D
var arayuz: Control
var ses: Node
var mod := "menu" # menu, secim, oyun, duraklat, son
var oyuncu_sayisi := 1
var aktif := 0 # tek kişide oyuncunun sürdüğü araba
var yardimci: Bot
var _menu_botlar: Array = []
var _oto_botlar: Array = []
var _tuslar: Dictionary = {}
var _kol_basili: Dictionary = {} # basılı kol düğmesi -> klavye tuşu
var _bekle_t := 0.0 # kopma/düşme sonrası kısa duraklama
var _dayanma := [0.0, 0.0] # araç kaç saniyedir duvara gaz veriyor; eksiyken ipucu yinelenmez
var _kamera_t := -1.0
var _son_t := -1.0 # bitişten sonra panel gecikmesi
var yildizlar: Dictionary = {}
var sureler: Dictionary = {}
var acik_bolum := 0
var mesai_rekor: Dictionary = {} # "1"/"2" kişi -> [puan, dalga]
var _oto_r := RandomNumberGenerator.new()
var _args: Dictionary = {}
var _oto := false
var dokun: CanvasLayer             # telefon tuşları
var ortak: CanvasLayer             # dil, ses seviyesi, paylaşma
var ara: CanvasLayer               # ara sahne bantları ve yazısı
var market: CanvasLayer            # cıvatayla alışveriş
var sahneler


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").split("=", true, 1)
		_args[k[0]] = k[1] if k.size() > 1 else "1"
	sahne = preload("res://gorunum/sahne.gd").new()
	add_child(sahne)
	var ust := CanvasLayer.new()
	ust.layer = 10
	add_child(ust)
	arayuz = preload("res://gorunum/arayuz.gd").new()
	ust.add_child(arayuz)
	arayuz.istek.connect(_istek)
	arayuz.web = OS.has_feature("web") or OS.has_feature("android")   # çıkış düğmesi yok
	ses = preload("res://gorunum/ses.gd").new()
	add_child(ses)
	dokun = preload("res://gorunum/dokunmatik.gd").new()
	dokun.duzen = _dokun_duzen
	dokun.tiklanir = func(p: Vector2) -> bool: return arayuz._dugmeler.any(func(d: Array) -> bool: return (d[0] as Rect2).has_point(p))
	dokun.durak_kay = Vector2(215, 36)          # halat göstergesinin yanında
	dokun.iki_cubuk = func() -> bool: return oyuncu_sayisi == 2
	add_child(dokun)
	arayuz.engeller = func() -> Array:
		return dokun._dugmeler.map(func(d: Dictionary) -> Array: return [d["p"], d["r"]]) + dokun._cubuklar.map(func(c: Dictionary) -> Array: return [c["merkez"] if c["parmak"] >= 0 else c["taban"], dokun.R])
	ortak = preload("res://gorunum/ortak.gd").new()
	ortak.taban = 0.8
	ortak.adres = "https://furkiozknn.github.io/kopmasin/"
	ortak.kaynak = ["Abstraction · FREE Music Loop Bundle · tallbeard.itch.io · CC0", "Kenney · Top-down Tanks Redux · kenney-assets.itch.io · CC0",
		"The Soundrack · Archery Sound Pack · thesoundrack.itch.io · CC BY 4.0",
		"Work With Sounds (Museum of Municipal Engineering) · Wikimedia Commons · CC BY 4.0",
		"Ci · 400 Sounds Pack · ci.itch.io · CC0", "Nox Sound · Essentials Series · nox-sound-design.itch.io · CC0", "Anthousai, newagesoup · Freesound · CC0"]
	ortak.menude = func() -> bool:
		ortak.kose.y = 1.0 if mod == "duraklat" else 0.0   # duraklatınca süreyi örtmesin
		return mod in ["menu", "secim", "duraklat"] and not market.acik
	ortak.alt_ekran = func() -> bool: return mod == "secim" or market.acik
	ortak.ana_menude = func() -> bool: return mod == "menu" and not market.acik
	ortak.paylas = _paylas_metni
	add_child(ortak)
	_market_kur()
	ara = preload("res://gorunum/ara_sahne.gd").new()
	add_child(ara)
	sahneler = preload("res://gorunum/ara_sahneler.gd").new(self)
	_yukle()
	if _args.has("boyut"):
		var b: PackedStringArray = str(_args["boyut"]).split("x")
		get_window().size = Vector2i(int(b[0]), int(b[1]))
	_menuye_don()
	if _args.has("ikon"):
		_ikon_ciz()
	elif _args.has("ekran") or _args.has("olc"):
		_otomatik_baslat()
	elif _args.has("tikla"):
		_tikla_testi()


# ---------------------------------------------------------------- market

func _market_kur() -> void:
	market = preload("res://gorunum/market.gd").new()
	market.urunler = Veri.MARKET
	market.para_adi = "cıvata"
	market.esikler = Veri.MARKET_ESIK
	market.puan = func() -> int: return int(market.depo.get("puan", 0))
	market.basari = func(id: String) -> bool: return Veri.market_basari(id, acik_bolum, mesai_rekor)
	market.para_yolu = "Cıvata bölümlerde, yeni yıldızla ve Gece Mesaisi'nde kazanılır."
	market.puan_yolu = "Yeni yıldız 10, biten bölüm 3, mesaide her dalga 2 puan. Seviye yükseldikçe yeni ürün açılır."
	market.kaydet = _kaydet
	market.yazi = ThemeDB.fallback_font
	market.renk = {"zemin": Color("2b2831"), "kart": Color("3a3642"), "kenar": Color("6a6472"), "yazi": Renk.YAZI, "soluk": Color("cbc5bd"), "vurgu": Renk.ALTIN, "uyari": Color("ff8f7d")}
	market.ses = func(ad: String) -> void: ses.cal("civata" if ad == "al" else "tik", 0.6 if ad == "olmaz" else 1.0)
	market.simge = sahne.get_script().urun_ciz
	market.kapaninca = func() -> void:
		_tuslar = {}
		_giydir()
	add_child(market)


## Takılan görünüşleri sahneye ve menüye, cıvata sayısını arayüze verir.
func _giydir() -> void:
	sahne.gorunus = {"halat": market.secili("halat"), "sus": market.secili("sus"), "duman": market.secili("duman")}
	arayuz.gorunus = sahne.gorunus
	arayuz.para = market.para()
	if arayuz._son.has("para"):
		arayuz._son["para"] = market.para()
	arayuz.yeni_urun = market.alinir_var()


## Kazanılan cıvata ve puanı yazar, bölüm sonu ekranının satırlarını döndürür.
func _odul(k: Array) -> Dictionary:
	var once: int = market.puan.call()
	market.para_ekle(int(k[0]))
	market.depo["puan"] = once + int(k[1])
	var acilan: Array = market.acilanlar(once, market.puan.call()).slice(0, 3).map(func(a: String) -> String: return tr(a))
	_giydir()
	return {"odul": k[0], "para": market.para(), "puan_ek": k[1], "sev": market.sev(), "acilan": ", ".join(acilan)}


# ---------------------------------------------------------------- akış

func _menuye_don() -> void:
	mod = "menu"
	arayuz.mod = "menu"
	_giydir()
	_menu_dunyasi()


func _menu_dunyasi() -> void:
	dunya = Dunya.new()
	var b: Dictionary = Bolumler.liste()[0]
	dunya.kur(b, 0)
	var on := Bot.new(0.7, 1.0)
	on.rota = b["rota"]
	_menu_botlar = [on, Bot.new(0.7, 1.0)]
	sahne.etiketler = ["", ""]
	sahne.kur(dunya)
	arayuz.dunya = dunya


func mesai_ac(tohum: int = -1) -> void:
	var m := Mesai.new()
	m.guc = _guc()
	m.basla(tohum if tohum >= 0 else randi())
	dunya = m
	_oyuna_gir()


func bolum_ac(no: int) -> void:
	var liste := Bolumler.liste()
	no = clampi(no, 0, liste.size() - 1)
	dunya = Dunya.new()
	dunya.guc = _guc()
	dunya.kur(liste[no], no)
	_oyuna_gir()


func _guc() -> Dictionary:
	return Veri.market_guc(market.adet)


func _oyuna_gir() -> void:
	aktif = 0
	yardimci = Bot.new(0.85, 1.0)
	_tuslar = {}
	_bekle_t = 0.0
	_son_t = -1.0
	_etiketler()
	sahne.kur(dunya)
	arayuz.dunya = dunya
	arayuz.oyuncu_sayisi = oyuncu_sayisi
	arayuz.mod = "oyun"
	mod = "oyun"
	var canta: Array = []
	for id: String in ["yedek", "emniyet", "fis"] if not (dunya is Mesai) else ["yedek", "kit"]:
		if market.adet(id) > 0:
			canta.append("%s x%d" % [tr(market.urun(id)["ad"]), market.adet(id)])
	if not canta.is_empty():
		arayuz.bildir("Çantada: %s" % ", ".join(canta), Renk.IYI, 3.2)


func _etiketler() -> void:
	if oyuncu_sayisi == 2:
		sahne.etiketler = ["1", "2"]
	else:
		sahne.etiketler = ["SEN", ""] if aktif == 0 else ["", "SEN"]


func _secime_git() -> void:
	mod = "secim"
	arayuz.mod = "secim"
	arayuz.oyuncu_sayisi = oyuncu_sayisi
	arayuz.yildizlar = yildizlar
	arayuz.acik_bolum = acik_bolum
	arayuz.mesai_rekor = mesai_rekor
	arayuz.kart_ayarla(mini(acik_bolum, Bolumler.liste().size() - 1))
	if dunya == null or dunya is Mesai or dunya.bolum_no != 0 or _menu_botlar.is_empty():
		_menu_dunyasi()


func _istek(eylem: String, veri: Variant) -> void:
	ses.cal("tik")
	if _son_t >= 0.0 and mod in ["oyun", "duraklat"] and eylem in ["menu", "secim", "tekrar"]:
		_son_t = -1.0      # bölüm bitti, sonuç paneli bekleniyordu: önce sonuç yazılır ve gösterilir
		_bolum_sonu()
		return
	match eylem:
		"kisi":
			oyuncu_sayisi = int(veri)
			_secime_git()
		"kisi_degistir":
			oyuncu_sayisi = 3 - oyuncu_sayisi
			arayuz.oyuncu_sayisi = oyuncu_sayisi
		"bolum":
			if _args.is_empty() and ara.ilk("giris"):
				sahneler.giris(_bolum_istegi.bind(int(veri)))
			else:
				_bolum_istegi(int(veri))
		"hikaye":
			sahneler.giris(Callable())
		"ses":
			ses.acik = not ses.acik
			arayuz.ses_acik = ses.acik
			_kaydet()
		"muzik":
			ses.muzik_acik = not ses.muzik_acik
			arayuz.muzik_acik = ses.muzik_acik
			_kaydet()
		"market":
			market.ac()
		"cikis":
			get_tree().quit()
		"menu":
			_menuye_don()
		"secim":
			_secime_git()
		"surdur":
			mod = "oyun"
			arayuz.mod = "oyun"
		"tekrar":
			if dunya is Mesai:
				mesai_ac()
			else:
				bolum_ac(dunya.bolum_no)
		"sonraki":
			_bolum_istegi(dunya.bolum_no + 1)


## Bölümü ya da Gece Mesaisi'ni açar; buzlu yarıdan ve ilk mesaiden önce bir kez ara sahne oynar.
func _bolum_istegi(no: int) -> void:
	if no == arayuz.MESAI_KART:
		if _args.is_empty() and ara.ilk("mesai"):
			sahneler.mesai(mesai_ac)
		else:
			mesai_ac()
	elif no == 9 and _args.is_empty() and ara.ilk("buz"):
		sahneler.buz(bolum_ac.bind(no))
	else:
		bolum_ac(no)


# ---------------------------------------------------------------- girdi

func _tus_kodu(e: InputEventKey) -> int:
	return int(e.physical_keycode if e.physical_keycode != 0 else e.keycode)


## Oyun kolu düğmesi klavye tuşu gibi işlenir; menüde B geri, X iki kişi.
func _kol_dugmesi(d: int) -> int:
	match d:
		JOY_BUTTON_A:
			return KEY_ESCAPE if mod == "duraklat" else KEY_SPACE
		JOY_BUTTON_B:
			return KEY_ESCAPE if mod != "oyun" else 0
		JOY_BUTTON_X:
			return KEY_2 if mod == "menu" else 0
		JOY_BUTTON_Y:
			return KEY_TAB
		JOY_BUTTON_START:
			return KEY_ESCAPE if mod in ["oyun", "duraklat"] else KEY_ENTER
		JOY_BUTTON_BACK:
			return KEY_R
		JOY_BUTTON_DPAD_LEFT:
			return KEY_LEFT
		JOY_BUTTON_DPAD_RIGHT:
			return KEY_RIGHT
		JOY_BUTTON_DPAD_UP:
			return KEY_UP
		JOY_BUTTON_DPAD_DOWN:
			return KEY_DOWN
	return 0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton:
		if not e.pressed:
			_kol_basili.erase(e.device * 100 + e.button_index)
			return
		var kk := _kol_dugmesi(e.button_index)
		if kk == 0:
			return
		_kol_basili[e.device * 100 + e.button_index] = kk
		_tus_eylemi(kk)
		return
	if not (e is InputEventKey):
		return
	var k := _tus_kodu(e)
	if e.pressed and not e.echo:
		_tuslar[k] = true
		_tus_eylemi(k)
	elif not e.pressed:
		_tuslar.erase(k)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_tuslar = {}
		if mod == "oyun" and not _oto:
			mod = "duraklat"
			arayuz.mod = "duraklat"


func _tus_eylemi(k: int) -> void:
	if market.acik:
		return
	if k == KEY_M and mod in ["menu", "secim", "son"]:
		_istek("market", null)
		return
	match mod:
		"menu":
			if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_istek("kisi", 1)
			elif k == KEY_2:
				_istek("kisi", 2)
		"secim":
			if k == KEY_ESCAPE:
				_istek("menu", null)
			elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_istek("bolum", arayuz.secili_kart())
			elif k in [KEY_LEFT, KEY_A]:
				arayuz.kart_sec(-1)
			elif k in [KEY_RIGHT, KEY_D]:
				arayuz.kart_sec(1)
			elif k in [KEY_UP, KEY_W]:
				arayuz.kart_sec(-arayuz.SUTUN)
			elif k in [KEY_DOWN, KEY_S]:
				arayuz.kart_sec(arayuz.SUTUN)
		"oyun":
			if k == KEY_ESCAPE:
				mod = "duraklat"
				arayuz.mod = "duraklat"
			elif k == KEY_R:
				_istek("tekrar", null)
			elif k == KEY_TAB and oyuncu_sayisi == 1 and not _oto:
				aktif = 1 - aktif
				yardimci.iz = []
				_etiketler()
				arayuz.bildir("Şimdi %s arabadasın." % Renk.ARABA_AD[aktif].to_lower(), Renk.ARABA[aktif], 1.4)
		"duraklat":
			if k == KEY_ESCAPE:
				_istek("surdur", null)
			elif k == KEY_R:
				_istek("tekrar", null)
		"son":
			if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				if dunya is Mesai:
					_istek("tekrar", null)
				elif arayuz._son.get("son_bolum", false):
					_istek("secim", null)
				else:
					_istek("sonraki", null)
			elif k == KEY_R:
				_istek("tekrar", null)
			elif k == KEY_ESCAPE:
				_istek("secim", null)


## Oyun sonunda paylaşılacak cümle.
func _paylas_metni() -> String:
	if mod != "son" or _oto or market.acik:
		return ""
	if dunya is Mesai:
		return "Kopmasın! Gece Mesaisi'nde %d puan yaptım. Sen kaç yaparsın?" % int((dunya as Mesai).puan)
	return "Kopmasın! oyununda %d. bölümü %s sürede geçtim. Sen dene!" % [dunya.bolum_no + 1, arayuz.sure_yazi(dunya.t)]

## Telefonda ekranda görünecek tuşlar.
func _dokun_duzen() -> Array:
	if mod != "oyun" or _oto:
		return []
	return [{"ad": "Çapa", "tus": KEY_SPACE}, {"ad": "Araba", "tus": KEY_TAB}]


func _basili(kodlar: Array) -> bool:
	for k: int in kodlar:
		if _tuslar.has(k) or (k == KEY_SPACE and k in _kol_basili.values()):
			return true
	return false


func _sema(sol: Array, sag: Array, ileri: Array, geri: Array) -> Dictionary:
	return {"gaz": float(_basili(ileri)) - float(_basili(geri)), "don": float(_basili(sag)) - float(_basili(sol)), "fren": false}


## Telefonda araba çubuğun gösterdiği yöne gider; hedef arkada kalıyorsa geri geri yanaşır.
func _cubukla(g: Dictionary, cubuk: int, araba: int) -> Dictionary:
	var y: Vector2 = dokun.yon(cubuk) if dokun != null else Vector2.ZERO
	if y == Vector2.ZERO:
		y = _kol_yonu(cubuk)
	if y == Vector2.ZERO:
		return g
	var fark := angle_difference(float(dunya.arabalar[araba]["a"]), y.angle())
	if absf(fark) < 2.4:
		return {"gaz": 1.0, "don": clampf(fark * 2.6, -1.0, 1.0), "fren": false}
	return {"gaz": -1.0, "don": clampf(-angle_difference(PI, fark) * 2.6, -1.0, 1.0), "fren": false}


## Oyun kolu: tek kişide sol çubuk. İki kişide her oyuncuya bir kol; tek kol varsa sol ve sağ çubuk paylaşılır.
func _kol_yonu(no: int) -> Vector2:
	var kollar := Input.get_connected_joypads()
	if kollar.is_empty():
		return Vector2.ZERO
	var sag := no == 1 and kollar.size() < 2
	var kol: int = kollar[no] if no < kollar.size() else kollar[0]
	var v := Vector2(Input.get_joy_axis(kol, JOY_AXIS_RIGHT_X if sag else JOY_AXIS_LEFT_X), Input.get_joy_axis(kol, JOY_AXIS_RIGHT_Y if sag else JOY_AXIS_LEFT_Y))
	if v.length() > 0.3:
		return v
	for d: Array in [[JOY_BUTTON_DPAD_LEFT, Vector2.LEFT], [JOY_BUTTON_DPAD_RIGHT, Vector2.RIGHT], [JOY_BUTTON_DPAD_UP, Vector2.UP], [JOY_BUTTON_DPAD_DOWN, Vector2.DOWN]]:
		if not sag and Input.is_joy_button_pressed(kol, d[0]):
			return d[1]
	return Vector2.ZERO


func _girdiler(dt: float) -> Array:
	var wasd := [[KEY_A], [KEY_D], [KEY_W], [KEY_S]]
	var oklar := [[KEY_LEFT], [KEY_RIGHT], [KEY_UP], [KEY_DOWN]]
	if oyuncu_sayisi == 2:
		return [_cubukla(_sema(wasd[0], wasd[1], wasd[2], wasd[3]), 0, 0), _cubukla(_sema(oklar[0], oklar[1], oklar[2], oklar[3]), 1, 1)]
	var ben := _cubukla(_sema(wasd[0] + oklar[0], wasd[1] + oklar[1], wasd[2] + oklar[2], wasd[3] + oklar[3]), 0, aktif)
	var o: Dictionary
	if dunya is Mesai:
		o = {"gaz": 0.0, "don": 0.0, "fren": true} if _basili([KEY_SPACE]) else Mesai.kanat_girdi(dunya, 1 - aktif)
	elif _basili([KEY_SPACE]):
		o = {"gaz": 0.0, "don": 0.0, "fren": true}
		yardimci.takip_girdi(dunya, 1 - aktif, 0.0) # izi güncel tut
		o = {"gaz": 0.0, "don": 0.0, "fren": true}
	else:
		o = yardimci.takip_girdi(dunya, 1 - aktif, dt)
	return [ben, o] if aktif == 0 else [o, ben]


## Duvara gaz veren oyuncuya nasıl çıkacağını söyler.
func _dayandi(dt: float, g: Array) -> void:
	for i in 2:
		if oyuncu_sayisi == 1 and i != aktif:
			continue
		var a: Dictionary = dunya.arabalar[i]
		var takili: bool = a["durum"] == "yol" and float(g[i]["gaz"]) > 0.0 and (a["v"] as Vector2).length() < 30.0 and dunya.onu_kapali(a)
		_dayanma[i] = float(_dayanma[i]) + dt if takili or _dayanma[i] < 0.0 else 0.0
		if _dayanma[i] > 0.8:
			_dayanma[i] = -8.0
			arayuz.bildir("Duvar! A ya da D ile dön, S ile geri git." if i == 0 or oyuncu_sayisi == 1 else "Duvar! Sağ ve sol okla dön, aşağı okla geri git.", Renk.ALTIN, 3.0)


# ---------------------------------------------------------------- döngü

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	arayuz.dokunmatik = dokun.aktif
	arayuz.parmak = ortak.dokunma
	if mod == "sahne":                        # dünyayı ve kamerayı sahnenin karesi yürütür
		sahne.guncelle(dt * sahneler.hiz)
		ses.surekli(sahne.dunya, dt, sahneler.motor)
		ses.muzik(false, false, dt)
		return
	if mod in ["menu", "secim"]:
		var g0: Dictionary = _menu_botlar[0].rota_girdi(dunya, 0, dt)
		var g1: Dictionary = _menu_botlar[1].takip_girdi(dunya, 1, dt)
		dunya.adim(dt, [g0, g1])
		for o: Dictionary in dunya.olaylar:
			if o["tur"] in ["civata", "kontrol"]:
				sahne.olay(o)
		if dunya.bitti or dunya.t > 120.0:
			_menu_dunyasi()
	elif mod == "oyun":
		if _bekle_t > 0.0:
			_bekle_t -= dt
		else:
			var g: Array
			if _oto and dunya is Mesai:
				g = [Mesai.avci_girdi(dunya, 0, 0.9, _oto_r), Mesai.kanat_girdi(dunya, 1)]
			elif _oto:
				g = [_oto_botlar[0].rota_girdi(dunya, 0, dt), _oto_botlar[1].takip_girdi(dunya, 1, dt)]
			else:
				g = _girdiler(dt)
				_dayandi(dt, g)
			dunya.adim(dt, g)
			_olaylari_isle()
		if _kamera_t >= 0.0:
			_kamera_t -= dt
			if _kamera_t < 0.0:
				sahne.ani_kamera()
		if _son_t >= 0.0:
			_son_t -= dt
			if _son_t < 0.0:
				_bolum_sonu()
	sahne.guncelle(dt)
	arayuz.bitis_yon = sahne.bitis_yonu() if mod == "oyun" else Vector2.ZERO
	ses.surekli(dunya, dt, mod == "oyun" and _bekle_t <= 0.0)
	ses.muzik(mod == "oyun", dunya is Mesai, dt)


func _olaylari_isle() -> void:
	for o: Dictionary in dunya.olaylar:
		sahne.olay(o)
		match o["tur"]:
			"koptu":
				ses.cal("koptu")
				if o.has("lazer"):
					arayuz.bildir("Işın halatı kesti! Sönmesini bekleyin.", Renk.LAZER, 2.2)
					_sifirlandi()
					continue
				var s: int = o["suclu"]
				var kim := Renk.ARABA_AD[s]
				if oyuncu_sayisi == 1:
					kim = "Yardımcı"
				arayuz.bildir("Halat koptu! Sen çektin." if oyuncu_sayisi == 1 and s == aktif else "Halat koptu! %s çekti." % kim, Renk.ARABA[s])
				if not (dunya is Mesai):
					_sifirlandi()
			"dustu":
				ses.cal("dustu")
				var i: int = o["i"]
				arayuz.bildir("%s araba düştü!" % Renk.ARABA_AD[i], Renk.ARABA[i])
				_sifirlandi()
			"civata":
				ses.cal("civata")
			"kontrol":
				ses.cal("kontrol")
			"plaka", "oturdu":
				ses.cal("plaka")
			"kapi_acildi", "kapi_kapandi":
				ses.cal("kapi" if o["tur"] == "kapi_acildi" else "kapi_kapa")
			"dolgu":
				ses.cal("dolgu")
			"kol":
				ses.cal("kol")
			"carpti":
				ses.cal("carpti", 0.8 + randf() * 0.3)
			"sarkti":
				ses.cal("sarkti")
			"harcandi":
				ses.cal("kontrol")
				if not _oto:
					market.kullan(o["ad"], 1)
					_kaydet()
			"sok":
				ses.cal("sarsildi")
			"bitti":
				ses.cal("bitti")
				_son_t = 1.1
			"bicildi":
				ses.cal("bicti", 0.85 + 0.08 * mini(int(o["kombo"]), 8))
			"robot_sarsildi":
				ses.cal("sarsildi")
			"makas_tuttu":
				ses.cal("makas")
			"makas_kesti":
				ses.cal("koptu")
				arayuz.bildir("Makas halatı kesti!", Renk.KOTU, 1.8)
			"kemirdi":
				ses.cal("kemir")
			"lamba_sondu":
				ses.cal("sondu")
			"tamir":
				ses.cal("kontrol")
			"dalga":
				ses.cal("dalga")
				var yeni: Dictionary = {2: "Makaslar halatı keser: ezin ya da hızla savurun!", 3: "Kovalar iki vuruşta düşer."}
				arayuz.bildir("%d. dalga" % int(o["n"]), Renk.LAMBA_ISIK, 2.0)
				if yeni.has(int(o["n"])):
					arayuz.bildir(yeni[int(o["n"])], Renk.YAZI, 4.0)
			"mesai_bitti":
				ses.cal("mesai_bitti")
				_son_t = 1.4


func _sifirlandi() -> void:
	_bekle_t = 0.5
	_kamera_t = 0.2
	arayuz.perde()
	if yardimci != null:
		yardimci.iz = []
	for b: Bot in _oto_botlar:
		b.iz = []
	if _oto and _oto_botlar.size() > 0:
		_oto_botlar[0].sira = Bot.rota_bas(dunya.bolum, dunya.kontrol)


func _mesai_sonu(m: Mesai) -> void:
	var anahtar := str(oyuncu_sayisi)
	var eski: int = int((mesai_rekor.get(anahtar, [0, 0]) as Array)[0])
	if m.puan > eski:
		mesai_rekor[anahtar] = [m.puan, m.dalga]
	var odul := _odul(Veri.mesai_kazanc(m.dalga, m.bicilen))
	_kaydet()
	mod = "son"
	arayuz.bolum_sonu(odul.merged({"mesai": true, "puan": m.puan, "rekor": eski, "yeni_rekor": m.puan > eski, "dalga": m.dalga, "t": m.t,
		"bicilen": m.bicilen, "kombo": m.en_kombo, "kopma": m.kopma_sayisi}))
	if _args.is_empty() and ara.ilk("karanlik"):
		sahneler.karanlik(func() -> void: arayuz._son_t = 0.0)


func _bolum_sonu() -> void:
	if dunya is Mesai:
		_mesai_sonu(dunya)
		return
	var no := dunya.bolum_no
	var y := dunya.yildiz()
	var anahtar := str(no)
	var yeni_yildiz := maxi(0, y - int(yildizlar.get(anahtar, 0)))
	if y > int(yildizlar.get(anahtar, 0)):
		yildizlar[anahtar] = y
	if not sureler.has(anahtar) or dunya.t < float(sureler[anahtar]):
		sureler[anahtar] = dunya.t
	acik_bolum = maxi(acik_bolum, no + 1)
	if dunya.t > float(dunya.bolum.get("hedef_sn", 60.0)) and dunya.t <= dunya.hedef() and yeni_yildiz > 0 and not _oto:
		market.kullan("fis", 1)
	var odul := _odul(Veri.bolum_kazanc(dunya.alinan_civata(), yeni_yildiz))
	_kaydet()
	mod = "son"
	arayuz.bolum_sonu(odul.merged({"yildiz": y, "t": dunya.t, "hedef": dunya.hedef(), "civata": dunya.alinan_civata(),
		"toplam": dunya.civatalar.size(), "kopma_kim": dunya.kopma_kim, "dusme": dunya.dusme_sayisi,
		"son_bolum": no >= Bolumler.liste().size() - 1}))
	if no >= Bolumler.liste().size() - 1 and _args.is_empty() and ara.ilk("son"):
		sahneler.son(func() -> void: arayuz._son_t = 0.0)


# ---------------------------------------------------------------- kayıt

func _kaydet() -> void:
	if _oto:
		return
	var f := FileAccess.open(KAYIT if _args.is_empty() else DENEME, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"yildiz": yildizlar, "sure": sureler, "acik": acik_bolum, "ses": ses.acik, "muzik": ses.muzik_acik, "mesai": mesai_rekor, "market": market.depo}))


func _yukle() -> void:
	if not FileAccess.file_exists(KAYIT) or not _args.is_empty():
		market.depo["puan"] = 0
		return
	var f := FileAccess.open(KAYIT, FileAccess.READ)
	if f == null:
		return
	var v: Variant = JSON.parse_string(f.get_as_text())
	if not (v is Dictionary):
		return
	var d: Dictionary = v
	if d.get("yildiz") is Dictionary:
		yildizlar = d["yildiz"]
	if d.get("sure") is Dictionary:
		sureler = d["sure"]
	if d.get("acik") is float:
		acik_bolum = int(d["acik"])
	if d.get("mesai") is Dictionary:
		mesai_rekor = d["mesai"]
	if d.get("market") is Dictionary:
		market.depo.merge(d["market"], true)
	if not market.depo.has("puan"):
		# Marketten önceki kayıt: yıldızlar seviyeye ve yıldız başına 2 cıvataya çevrilir.
		market.depo["puan"] = Veri.market_eski_puan(yildizlar, mesai_rekor)
		market.depo["para"] = 2 * int(yildizlar.values().reduce(func(t: float, y: Variant) -> float: return t + float(y), 0.0))
	ses.acik = bool(d.get("ses", true))
	arayuz.ses_acik = ses.acik
	ses.muzik_acik = bool(d.get("muzik", true))
	arayuz.muzik_acik = ses.muzik_acik


# ---------------------------------------------------------------- otomasyon (ekran görüntüsü, ölçüm, gerçek girdi testi)

func _otomatik_baslat() -> void:
	ses.acik = false
	var m: String = _args.get("mod", "oyun")
	if m == "menu":
		await _bekle(float(_args.get("bekle", "1.5")))
		_ekran_al()
		return
	for id: String in str(_args.get("giy", "")).split(",", false):   # --giy=halat_isik,sus_ordek
		market.depo.merge({"al": {}, "sec": {}})
		market.depo["al"][id] = 1
		market.tak(id)
	_giydir()
	if m == "market":                      # --mod=market [--sekme=1]
		market.depo.merge({"para": 31, "puan": 292, "gor": 4, "al": {"yedek": 1, "halat": 1, "miknatis": 1, "halat_seker": 1, "sus_ordek": 1}, "sec": {"sus": "sus_ordek"}}, true)
		_giydir()
		market.ac(int(_args.get("sekme", "0")))
		await _bekle(float(_args.get("bekle", "1.0")))
		_ekran_al()
		return
	if m == "secim":
		acik_bolum = int(_args.get("acik", "4"))
		yildizlar = {"0": 3, "1": 2, "2": 3, "3": 1}
		_istek("kisi", int(_args.get("kisi", "2")))
		await _bekle(float(_args.get("bekle", "1.0")))
		_ekran_al()
		return
	oyuncu_sayisi = int(_args.get("kisi", "2"))
	if str(_args.get("bolum", "")) == "mesai":
		_oto = true
		mesai_ac(int(_args.get("tohum", "3")))
		while dunya.t < float(_args.get("sn", "0")) and not dunya.bitti:
			dunya.adim(1.0 / 60.0, [Mesai.avci_girdi(dunya, 0, 0.9, _oto_r), Mesai.kanat_girdi(dunya, 1)])
		dunya.olaylar = []
		if m == "son":
			_bolum_sonu()
			arayuz._son_t = 5.0
		if _args.has("olc"):
			await _olc(float(_args["olc"]))
			return
		await _bekle(float(_args.get("bekle", "1.5")))
		_ekran_al()
		return
	bolum_ac(int(_args.get("bolum", "0")))
	_oto = true
	var b := dunya.bolum
	var on := Bot.new(0.8, 1.0)
	on.rota = b["rota"]
	_oto_botlar = [on, Bot.new(0.8, 1.0)]
	var hedef := float(_args.get("sn", "0"))
	var dt := 1.0 / 60.0
	while dunya.t < hedef and not dunya.bitti:
		dunya.adim(dt, [_oto_botlar[0].rota_girdi(dunya, 0, dt), _oto_botlar[1].takip_girdi(dunya, 1, dt)])
		for o: Dictionary in dunya.olaylar:
			if o["tur"] == "basa_don":
				_oto_botlar[0].sira = Bot.rota_bas(b, dunya.kontrol)
				_oto_botlar[1].iz = []
	dunya.olaylar = []
	sahne.kur(dunya)
	if _args.has("temiz"):
		arayuz.visible = false
		sahne.yazilar_acik = false
	if _args.has("zoom"):
		sahne.sabit_zoom = float(_args["zoom"])
		sahne.kamera.zoom = Vector2.ONE * sahne.sabit_zoom
	if m == "son":
		_bolum_sonu()
		arayuz._son_t = 5.0
	if _args.has("olc"):
		await _olc(float(_args["olc"]))
		return
	await _bekle(float(_args.get("bekle", "1.5")))
	_ekran_al()


## Tanıtım ikonu: halatla bağlı iki çekici (ekranın ortasında 512x512).
func _ikon_ciz() -> void:
	ses.acik = false
	sahne.visible = false
	arayuz.visible = false
	var ust := CanvasLayer.new()
	ust.layer = 20
	add_child(ust)
	var n := Node2D.new()
	ust.add_child(n)
	var merkez := get_viewport().get_visible_rect().size * 0.5
	n.draw.connect(func() -> void:
		var o := merkez
		n.draw_rect(Rect2(o - Vector2(256, 256), Vector2(512, 512)), Renk.ZEMIN)
		for k in 4:
			n.draw_line(o + Vector2(-256 + k * 160, -256), o + Vector2(-256 + k * 160, 256), Renk.DERZ, 3.0)
			n.draw_line(o + Vector2(-256, -256 + k * 160), o + Vector2(256, -256 + k * 160), Renk.DERZ, 3.0)
		# Çukur ve ikaz şeridi.
		var c := Rect2(o + Vector2(-60, -256), Vector2(120, 512))
		n.draw_rect(c.grow_individual(10, 0, 10, 0), Renk.IKAZ)
		n.draw_rect(c, Renk.CUKUR)
		n.draw_rect(Rect2(c.position, Vector2(16, c.size.y)), Renk.CUKUR_KENAR)
		var a := o + Vector2(-140, 74)
		var b := o + Vector2(96, -62)
		var nokta := PackedVector2Array([a, b])
		n.draw_polyline(nokta, Renk.MUREKKEP, 22.0)
		n.draw_polyline(nokta, Renk.GERGIN.lerp(Renk.HALAT, 0.4), 14.0)
		n.draw_rect(Rect2(o - Vector2(256, 256), Vector2(512, 512)), Renk.MUREKKEP, false, 10.0)
	)
	var ar := Node2D.new()                      # çekiciler kabartmalı cisim gölgelendiricisiyle
	ar.material = arayuz._arac.material
	ar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ust.add_child(ar)
	ar.draw.connect(func() -> void:
		var a := merkez + Vector2(-140, 74)
		var b := merkez + Vector2(96, -62)
		var sahne_s: GDScript = preload("res://gorunum/sahne.gd")
		for p: Vector2 in [a, b]:
			sahne_s.parca(ar, "g_araba", p + Vector2(14, 20), (a - b).angle(), Vector2.ONE * 4.1, Color(0, 0, 0, 0.5))
		sahne_s.araba(ar, a, (a - b).angle(), 0, 4.0, 0.0, 0.0)
		sahne_s.araba(ar, b, (a - b).angle() + PI, 1, 4.0, 0.0, 0.0)
	)
	n.queue_redraw()
	await _bekle(0.6)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var kirp := img.get_region(Rect2i(Vector2i(merkez) - Vector2i(256, 256), Vector2i(512, 512)))
	kirp.save_png(str(_args["ikon"]))
	printerr("IKON ", _args["ikon"])
	get_tree().quit()


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _ekran_al() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(str(_args["ekran"]))
	printerr("EKRAN ", _args["ekran"], " ", img.get_size())
	get_tree().quit()


func _olc(sn: float) -> void:
	var kareler: Array = []
	var bas := Time.get_ticks_usec()
	var son := bas
	while (Time.get_ticks_usec() - bas) < sn * 1000000.0:
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		kareler.append((simdi - son) / 1000.0)
		son = simdi
	kareler.sort()
	var ort := 0.0
	for k: float in kareler:
		ort += k
	ort /= kareler.size()
	var yuzde1: float = kareler[int(kareler.size() * 0.99)]
	printerr("OLCUM pencere=%s kare=%d ort_fps=%.1f en_kotu_%%1_fps=%.1f" % [str(get_window().size), kareler.size(), 1000.0 / ort, 1000.0 / yuzde1])
	get_tree().quit()


## Gerçek girdi testi: menüye tıklar, bölüm seçer, tuşlarla sürer, duraklatır, bölüm sonu düğmeleri.
func _tikla_testi() -> void:
	ses.acik = false
	var sonuc: Array = []
	await _bekle(0.4)
	var h := await _dugme_bul("kisi", 1)
	sonuc.append(["menüde Tek kişi düğmesi", h.x > 0])
	await _tikla(h)
	sonuc.append(["tıklayınca bölüm seçimi", mod == "secim"])
	await _tikla(await _dugme_bul("bolum", 0))
	sonuc.append(["1. bölüm kartı oyunu açtı", mod == "oyun" and dunya.bolum_no == 0])
	var p0: Vector2 = dunya.arabalar[0]["p"]
	await _tus(KEY_W, 0.7)
	sonuc.append(["W ile ileri gitti", (dunya.arabalar[0]["p"] as Vector2).x > p0.x + 40.0])
	var a0: float = dunya.arabalar[0]["a"]
	await _tus_iki(KEY_UP, KEY_RIGHT, 0.5)
	sonuc.append(["tek kişide oklarla da sürülür, sağa döner", float(dunya.arabalar[0]["a"]) > a0 + 0.3])
	await _tus(KEY_TAB, 0.05)
	sonuc.append(["Tab araba değiştirdi", aktif == 1])
	var q0: Vector2 = dunya.arabalar[1]["p"]
	await _tus(KEY_W, 0.5)
	sonuc.append(["ikinci araba sürüldü", (dunya.arabalar[1]["p"] as Vector2).distance_to(q0) > 30.0])
	await _tus(KEY_TAB, 0.05)
	await _tus(KEY_ESCAPE, 0.05)
	sonuc.append(["Esc duraklattı", mod == "duraklat"])
	await _tikla(await _dugme_bul("surdur", null))
	sonuc.append(["Devam düğmesi sürdürdü", mod == "oyun"])
	await _tus(KEY_R, 0.05)
	sonuc.append(["R bölümü baştan açtı", dunya.t < 0.2])
	await _bekle(0.1)
	sonuc.append(["bitiş ekranın dışında, ok sağı gösterdi", arayuz._ok.visible and arayuz.bitis_yon.x > 0.0])
	# Burnu duvarda: gaz ipucunu çıkarır, gazla direksiyon aracı kurtarır.
	dunya.arabalar[0]["p"] = Vector2(640.0 - Veri.ARABA_R, 300)
	dunya.arabalar[1]["p"] = Vector2(530, 300)
	await _tus(KEY_W, 1.1)
	sonuc.append(["duvarda nasıl çıkılacağı yazdı", arayuz._bildirim.any(func(n: Dictionary) -> bool: return str(n["metin"]).begins_with("Duvar!"))])
	var w0: Vector2 = dunya.arabalar[0]["p"]
	await _tus_iki(KEY_W, KEY_D, 1.4)
	sonuc.append(["duvara dayanan araç dönüp kurtuldu", (dunya.arabalar[0]["p"] as Vector2).distance_to(w0) > 40.0])
	# İki kişi: arabalar ayrı tuşlarla.
	_istek("menu", null)
	await _tikla(await _dugme_bul("kisi", 2))
	await _tikla(await _dugme_bul("bolum", 0))
	sonuc.append(["iki kişilik bölüm açıldı", mod == "oyun" and oyuncu_sayisi == 2])
	var b0: Vector2 = dunya.arabalar[0]["p"]
	var b1: Vector2 = dunya.arabalar[1]["p"]
	await _tus(KEY_UP, 0.5)
	sonuc.append(["ok tuşu yalnız 2. arabayı sürer", (dunya.arabalar[1]["p"] as Vector2).distance_to(b1) > 30.0 and (dunya.arabalar[0]["p"] as Vector2).distance_to(b0) < 25.0])
	# Bölüm sonu: arabaları bitişe koy.
	var bit := Dunya._rect(dunya.bolum["bitis"]).get_center()
	dunya.arabalar[0]["p"] = bit
	dunya.arabalar[1]["p"] = bit + Vector2(-40, 0)
	await _bekle(0.05)
	sahne.ani_kamera()
	await _bekle(0.1)
	sonuc.append(["bitiş görününce ok kalktı", not arayuz._ok.visible])
	await _bekle(1.5)
	sonuc.append(["bitişte bölüm sonu paneli", mod == "son"])
	await _tikla(await _dugme_bul("sonraki", null))
	sonuc.append(["Sonraki düğmesi 2. bölümü açtı", mod == "oyun" and dunya.bolum_no == 1])
	# Gece Mesaisi: kilitsiz kart, sürüş, R, lambalar sönünce panel ve tekrar.
	_istek("menu", null)
	await _tikla(await _dugme_bul("kisi", 1))
	await _tikla(await _dugme_bul("bolum", arayuz.MESAI_KART))
	sonuc.append(["Gece Mesaisi kartı kipi açtı", mod == "oyun" and dunya is Mesai])
	var m0: Vector2 = dunya.arabalar[0]["p"]
	await _tus(KEY_W, 0.6)
	sonuc.append(["mesaide W ile sürülür", (dunya.arabalar[0]["p"] as Vector2).distance_to(m0) > 40.0])
	await _tus(KEY_R, 0.05)
	sonuc.append(["R yeni mesai açtı", dunya is Mesai and dunya.t < 0.2])
	if not dunya is Mesai: # kart açılmadıysa sonraki adımlar anlamsız: buraya kadarkini yazıp çık
		for s: Array in sonuc:
			printerr(("GECTI " if s[1] else "KALDI ") + str(s[0]))
		get_tree().quit(1)
		return
	var ms: Mesai = dunya
	for l: Dictionary in ms.lambalar:
		l["can"] = 1
		var rb := ms.dogur("kacak", (l["p"] as Vector2) + Vector2(0, 30))
		rb["dogus"] = 0.0
		rb["kemir_t"] = Mesai.KEMIRME
	var cv0: int = market.para()
	await _bekle(2.2)
	sonuc.append(["lambalar sönünce mesai paneli", mod == "son" and arayuz._son.has("mesai")])
	sonuc.append(["robot biçilmeyen mesai cıvata vermedi", ms.bicilen == 0 and int(arayuz._son["odul"]) == 0 and market.para() == cv0])
	await _tikla(await _dugme_bul("tekrar", null))
	sonuc.append(["Yeni mesai düğmesi", mod == "oyun" and dunya is Mesai and not dunya.bitti])
	# Market: yeterli cıvatayla alınır, tek seferlik ürün yeni oyuna gider, kilitli ürün alınmaz.
	_istek("menu", null)
	market.depo.merge({"para": 40, "puan": 0}, true)
	await _tikla(await _dugme_bul("market", null))
	sonuc.append(["Market düğmesi marketi açtı", market.acik])
	var kart := func(id: String) -> Vector2: return market._kartlar.filter(func(k: Dictionary) -> bool: return k["u"]["id"] == id)[0]["dugme"].get_global_rect().get_center()
	await _tikla(kart.call("yedek"))
	sonuc.append(["yedek halat alındı", market.adet("yedek") == 1 and market.para() == 36])
	await _tikla(kart.call("emniyet"))
	sonuc.append(["seviyesi yetmeyen ürün alınmadı", market.adet("emniyet") == 0 and market.para() == 36])
	await _tus(KEY_ESCAPE, 0.05)
	sonuc.append(["Esc marketi kapattı, menü durdu", not market.acik and mod == "menu"])
	bolum_ac(0)
	sonuc.append(["alınan ürün bölüme geldi", int(dunya.guc.get("yedek", 0)) == 1])
	# Parmakla: ekran tuşları açılır, bitiş oku hiçbir yönde onların altında kalmaz.
	for bas: bool in [true, false]:
		var dk := InputEventScreenTouch.new()
		dk.position = arayuz.size * Vector2(0.5, 0.6)
		dk.pressed = bas
		get_viewport().push_input(dk, true)
		await _bekle(0.1)
	var ortulen := 0
	for a in 180:
		arayuz.bitis_yon = Vector2.from_angle(a * TAU / 180.0)
		var yer: Vector2 = arayuz._ok_yeri()
		for d: Array in arayuz.engeller.call():
			for ileri: float in [0.0, 24.0]:
				ortulen += int((yer + arayuz.bitis_yon * ileri).distance_to(d[0]) < d[1] + 29.0)
	sonuc.append(["bitiş oku ekran tuşlarının altında kalmadı (%d)" % ortulen, dokun.aktif and arayuz.parmak and arayuz.engeller.call().size() == 4 and ortulen == 0])
	# Parmak daha kalkmadan başlayan oyun geri tuşuyla durunca Devam ilk dokunuşta çalışır.
	for i in 2:
		await _tus(KEY_ESCAPE, 0.05)
		await _bekle(0.2)
		await _dokun(await _dugme_bul("surdur", null))
	sonuc.append(["geri tuşundan sonra Devam ilk dokunuşta sürdürdü", mod == "oyun"])
	if FileAccess.file_exists(DENEME):
		DirAccess.remove_absolute(DENEME)
	var gecen := 0
	for s: Array in sonuc:
		printerr(("GECTI " if s[1] else "KALDI ") + str(s[0]))
		if s[1]:
			gecen += 1
	printerr("TIKLA SONUC %d/%d" % [gecen, sonuc.size()])
	get_tree().quit(0 if gecen == sonuc.size() else 1)


## Arayüz en çok 0,05 sn'de bir çizilir: düğme listeye girene kadar (en çok 1 sn) beklenir.
func _dugme_bul(eylem: String, veri: Variant) -> Vector2:
	var son := Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame
		await get_tree().process_frame
		for d: Array in arayuz._dugmeler:
			if d[1] == eylem and d[2] == veri:
				return (d[0] as Rect2).get_center()
	return Vector2(-1, -1)


func _tikla(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	get_viewport().push_input(m, true)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = true
	get_viewport().push_input(e, true)
	await get_tree().process_frame
	var b := e.duplicate()
	b.pressed = false
	get_viewport().push_input(b, true)
	await get_tree().process_frame
	await get_tree().process_frame


## Motorun kendi yolundan dokunuş: menüde işe yarayan fare taklidi de denenir.
func _dokun(p: Vector2) -> void:
	for bas: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = get_viewport().get_final_transform() * p
		e.pressed = bas
		Input.parse_input_event(e)
		await _bekle(0.1)


func _tus_olay(k: Key, basili: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = basili
	get_viewport().push_input(e, true)


func _tus(k: Key, sure: float) -> void:
	_tus_olay(k, true)
	await _bekle(sure)
	_tus_olay(k, false)
	await get_tree().process_frame


func _tus_iki(k1: Key, k2: Key, sure: float) -> void:
	_tus_olay(k1, true)
	_tus_olay(k2, true)
	await _bekle(sure)
	_tus_olay(k1, false)
	_tus_olay(k2, false)
	await get_tree().process_frame
