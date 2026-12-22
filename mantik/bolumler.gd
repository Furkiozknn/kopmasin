class_name Bolumler
## Bölüm verileri. Dikdörtgenler [x, y, g, y]; direk [x, y, r]; kol [x, y, yarı uzunluk, hız rad/s];
## bant [[dikdörtgen], yön x, yön y]; plaka/kapı [[dikdörtgen], kimlik].
## buz [dikdörtgen]; lazer [x1, y1, x2, y2, yanık sn, sönük sn, faz]: yanarken halatı keser.
## rota: test botunun öndeki arabayla izlediği yol (oyuncuya gösterilmez).


static func liste() -> Array:
	return [_santiye(), _direkler(), _cukur_yolu(), _sarkma(), _kasa_koprusu(), _plaka_kapisi(), _bant_kollar(), _supurge(), _vinc_sahasi(),
		_buz_pisti(), _kesik_isik(), _kaygan_kasa(), _paketleme(), _isikli_kopru(), _son_vardiya()]


static func _cerceve(g: float, y: float) -> Array:
	return [[0, 0, g, 20], [0, y - 20, g, 20], [0, 0, 20, y], [g - 20, 0, 20, y]]


static func _santiye() -> Dictionary:
	return {
		"ad": "Şantiye kapısı", "ipucu": "İkiniz de bitiş bayrağına girin. Halat gevşekse serbest, gerilirse çeker.",
		"boyut": [2300, 1000], "baslangic": [[300, 300, 0.0], [190, 300, 0.0]],
		"duvarlar": _cerceve(2300, 1000) + [[640, 20, 60, 600], [1140, 380, 60, 600], [1640, 20, 60, 600]],
		"civatalar": [[420, 300], [670, 820], [1170, 200], [1670, 800], [2000, 300]],
		"kontroller": [[900, 640, 220, 320]],
		"bitis": [2040, 640, 220, 300], "hedef_sn": 40,
		"rota": [[450, 330], [560, 760], [700, 820], [900, 800], [1060, 300], [1170, 200], [1360, 240], [1560, 760], [1700, 820], [1900, 800], [2140, 790]],
	}


static func _direkler() -> Dictionary:
	var direk: Array = []
	for i in 8:
		var x := 560 + i * 230
		var kay := 100 if i % 2 == 0 else 0
		for y in [210, 410, 610, 810]:
			if y + kay < 900:
				direk.append([x, y + kay, 20])
	return {
		"ad": "Direk ormanı", "ipucu": "Halat direklerden geçer, arabalar geçemez. Direğe çarpmadan çekin.",
		"boyut": [2600, 1000], "baslangic": [[300, 500, 0.0], [190, 500, 0.0]],
		"duvarlar": _cerceve(2600, 1000),
		"direkler": direk,
		"kollar": [[2300, 500, 150, 1.2]],
		"civatalar": [[675, 410], [905, 510], [1365, 310], [1595, 710], [2055, 410]],
		"kontroller": [[1250, 360, 220, 300]],
		"bitis": [2420, 160, 160, 680], "hedef_sn": 40,
		"rota": [[450, 500], [675, 410], [905, 510], [1135, 410], [1365, 310], [1480, 500], [1595, 710], [1825, 610], [2055, 410], [2160, 300], [2300, 250], [2500, 250]],
	}


static func _cukur_yolu() -> Dictionary:
	return {
		"ad": "Çukur yolu", "ipucu": "Köprüden çıkan sarkar. Arkadaşın dursun, halat tutar; geri çekip kurtarın.",
		"boyut": [2500, 1100], "baslangic": [[330, 510, 0.0], [220, 510, 0.0]],
		"duvarlar": _cerceve(2500, 1100),
		"cukurlar": [[620, 20, 260, 1060], [1180, 20, 560, 1060]],
		"kopruler": [[600, 420, 300, 180], [1160, 420, 400, 180], [1380, 160, 180, 440], [1380, 160, 380, 180]],
		"civatalar": [[750, 510], [1030, 300], [1300, 510], [1470, 380], [1650, 250], [2100, 800]],
		"kontroller": [[930, 380, 220, 260]],
		"bitis": [2200, 620, 240, 260], "hedef_sn": 40,
		"rota": [[450, 510], [1040, 510], [1470, 510], [1470, 250], [1820, 250], [2000, 500], [2320, 750]],
	}


static func _sarkma() -> Dictionary:
	return {
		"ad": "Sarkma geçidi", "ipucu": "Boşluğa halat gerginken girin: biri geri çeksin, öteki sarkarak geçsin.",
		"boyut": [2300, 900], "baslangic": [[380, 450, 0.0], [270, 450, 0.0]],
		"duvarlar": _cerceve(2300, 900) + [[20, 20, 2260, 230], [20, 670, 2260, 210]],
		"cukurlar": [[640, 250, 100, 420], [1240, 250, 120, 420], [1700, 250, 300, 420]],
		"kopruler": [[1700, 400, 300, 100]],
		"civatalar": [[520, 320], [690, 450], [1000, 580], [1300, 450], [1850, 450]],
		"kontroller": [[800, 260, 200, 400], [1400, 260, 200, 400]],
		"bitis": [2060, 340, 200, 220], "hedef_sn": 60,
		"rota": [[600, 450], [800, 450], [1200, 450], [1420, 450], [1650, 450], [2000, 450], [2160, 450]],
	}


static func _kasa_koprusu() -> Dictionary:
	return {
		"ad": "Kasa köprüsü", "ipucu": "Kasayı çukura itin: kasa çukuru doldurur, üstünden geçersiniz.",
		"boyut": [2000, 1000], "baslangic": [[420, 500, 0.0], [310, 500, 0.0]],
		"duvarlar": _cerceve(2000, 1000) + [[20, 20, 1960, 280], [20, 700, 1960, 280]],
		"cukurlar": [[1000, 300, 50, 400], [1450, 300, 50, 400]],
		"kasalar": [[800, 500], [1250, 500], [800, 640]],
		"civatalar": [[650, 360], [1200, 650], [1650, 360]],
		"kontroller": [[1150, 320, 200, 360]],
		"bitis": [1760, 400, 200, 200], "hedef_sn": 40,
		"rota": [["kasa", 0, 1025, 500], [1060, 500], ["kasa", 1, 1475, 500], [1500, 500], [1850, 500]],
	}


static func _plaka_kapisi() -> Dictionary:
	return {
		"ad": "Plaka kapısı", "ipucu": "Kasayı plakaya itin: plakaya oturan kasa kapıyı açık tutar.",
		"boyut": [2200, 1000], "baslangic": [[360, 220, 0.0], [250, 220, 0.0]],
		"duvarlar": _cerceve(2200, 1000) + [[1300, 20, 40, 380], [1300, 600, 40, 380]],
		"kapilar": [[[1300, 400, 40, 200], 1]],
		"plakalar": [[[1000, 420, 120, 160], 1]],
		"kasalar": [[700, 300]],
		"civatalar": [[500, 700], [900, 800], [1600, 250], [1700, 750]],
		"kontroller": [[1450, 300, 200, 400]],
		"bitis": [1900, 380, 200, 240], "hedef_sn": 45,
		"rota": [["kasa", 0, 1060, 500], [960, 360], [1200, 360], [1240, 500], [1400, 500], [1980, 500]],
	}


static func _bant_kollar() -> Dictionary:
	return {
		"ad": "Bant ve kollar", "ipucu": "Bantlar çukura taşır, kollar iter. Biri savrulunca öteki tutsun.",
		"boyut": [2500, 1000], "baslangic": [[300, 400, 0.0], [190, 400, 0.0]],
		"duvarlar": _cerceve(2500, 1000) + [[20, 20, 2460, 230]],
		"cukurlar": [[480, 760, 1780, 220]],
		"bantlar": [[[620, 250, 260, 510], 0, 1], [[1460, 250, 260, 510], 0, 1]],
		"kollar": [[1150, 480, 210, 1.3], [1950, 480, 210, -1.5]],
		"civatalar": [[750, 330], [1150, 330], [1590, 600], [1950, 330], [2300, 700]],
		"kontroller": [[1300, 300, 140, 420]],
		"bitis": [2260, 300, 220, 420], "hedef_sn": 45,
		"rota": [[420, 380], [600, 320], [900, 320], [1150, 320], [1380, 330], [1750, 320], [1950, 320], [2150, 400], [2370, 500]],
	}


static func _supurge() -> Dictionary:
	return {
		"ad": "Süpürge", "ipucu": "Kapı iki plakaya da kasa ister. Gergin halatla kasaları süpürebilirsiniz.",
		"boyut": [2300, 1000], "baslangic": [[300, 500, 0.0], [190, 500, 0.0]],
		"duvarlar": _cerceve(2300, 1000) + [[1400, 20, 50, 400], [1400, 600, 50, 380]],
		"kapilar": [[[1400, 420, 50, 180], 1]],
		"plakalar": [[[1000, 230, 120, 120], 1], [[1000, 650, 120, 120], 1]],
		"kasalar": [[650, 330], [650, 670]],
		"civatalar": [[500, 160], [500, 840], [1200, 500], [1700, 300], [1900, 700]],
		"kontroller": [[1500, 340, 220, 320]],
		"bitis": [2040, 380, 220, 240], "hedef_sn": 50,
		"rota": [["kasa", 0, 1060, 290], [940, 470], ["kasa", 1, 1060, 710], [950, 540], [1250, 540], [1350, 510], [1600, 500], [2150, 500]],
	}


static func _vinc_sahasi() -> Dictionary:
	return {
		"ad": "Vinç sahası", "ipucu": "Hepsi bir arada: bir kasa çukura, öbürü plakaya. Sonra boşluk.",
		"boyut": [2600, 1200], "baslangic": [[300, 600, 0.0], [190, 600, 0.0]],
		"duvarlar": _cerceve(2600, 1200) + [[20, 20, 2560, 300], [20, 900, 2560, 280], [1700, 320, 40, 180], [1700, 700, 40, 200]],
		"cukurlar": [[900, 320, 50, 580], [1980, 320, 90, 580]],
		"kasalar": [[700, 600], [1300, 450]],
		"plakalar": [[[1500, 520, 110, 160], 2]],
		"kapilar": [[[1700, 500, 40, 200], 2]],
		"kollar": [[2260, 640, 110, 1.7]],
		"civatalar": [[500, 420], [1100, 780], [1450, 380], [2300, 450]],
		"kontroller": [[1000, 340, 200, 540], [1760, 330, 190, 560]],
		"bitis": [2390, 480, 180, 260], "hedef_sn": 70,
		"rota": [["kasa", 0, 925, 600], [980, 600], ["kasa", 1, 1555, 600], [1640, 450], [1660, 600], [1860, 600], [1950, 520], [2150, 440], [2320, 420], [2480, 600]],
	}


static func _buz_pisti() -> Dictionary:
	return {
		"ad": "Buz pisti", "ipucu": "Buzda teker tutmaz. Biriniz dursun, öteki halatın ucunda dönsün.",
		"boyut": [2400, 1000], "baslangic": [[300, 500, 0.0], [190, 500, 0.0]],
		"duvarlar": _cerceve(2400, 1000) + [[980, 160, 60, 340], [1380, 500, 60, 340]],
		"buzlar": [[620, 160, 1080, 680]],
		"cukurlar": [[620, 20, 1080, 140], [620, 840, 1080, 140]],
		"civatalar": [[480, 200], [800, 330], [1010, 680], [1210, 500], [1410, 330], [1850, 780]],
		"kontroller": [[1120, 300, 180, 400]],
		"bitis": [2100, 360, 220, 280], "hedef_sn": 40,
		"rota": [[520, 540], [780, 640], [1010, 670], [1180, 560], [1410, 330], [1600, 380], [1800, 480], [2210, 500]],
	}


static func _kesik_isik() -> Dictionary:
	return {
		"ad": "Kesik ışık", "ipucu": "Kızıl ışın halatı keser, arabaya bir şey yapmaz. Sönünce ikiniz birden geçin.",
		"boyut": [2400, 900], "baslangic": [[340, 450, 0.0], [230, 450, 0.0]],
		"duvarlar": _cerceve(2400, 900) + [[780, 20, 60, 300], [780, 580, 60, 300], [1280, 20, 60, 180], [1280, 440, 60, 440], [1780, 20, 60, 420], [1780, 680, 60, 200]],
		"lazerler": [[810, 320, 810, 580, 1.4, 3.4, 0.0], [1310, 200, 1310, 440, 1.6, 3.2, 1.0], [1810, 440, 1810, 680, 1.8, 3.0, 2.0]],
		"civatalar": [[500, 160], [1050, 760], [1080, 200], [1560, 200], [1560, 720], [2050, 200]],
		"kontroller": [[930, 260, 230, 380], [1430, 220, 230, 460]],
		"bitis": [2100, 420, 220, 280], "hedef_sn": 45,
		"rota": [[640, 450], [960, 450], [1160, 320], [1460, 320], [1640, 560], [1960, 560], [2210, 560]],
	}


static func _kaygan_kasa() -> Dictionary:
	return {
		"ad": "Kaygan kasa", "ipucu": "Kasa buzda durmaz: hafif dokunun, yönünü halatla düzeltin.",
		"boyut": [2300, 1000], "baslangic": [[400, 500, 0.0], [290, 500, 0.0]],
		"duvarlar": _cerceve(2300, 1000) + [[20, 20, 2260, 260], [20, 720, 2260, 260], [1840, 280, 40, 140], [1840, 580, 40, 140]],
		"buzlar": [[680, 280, 420, 440], [1420, 280, 200, 440]],
		"cukurlar": [[1100, 280, 50, 440]],
		"kasalar": [[600, 500], [1360, 500], [600, 640]],
		"plakalar": [[[1620, 430, 120, 140], 1]],
		"kapilar": [[[1840, 420, 40, 160], 1]],
		"civatalar": [[880, 340], [880, 660], [1300, 340], [1520, 660], [2000, 340]],
		"kontroller": [[1155, 300, 180, 400]],
		"bitis": [2030, 400, 200, 200], "hedef_sn": 50,
		"rota": [["kasa", 0, 1125, 500], [1160, 500], [1250, 500], ["kasa", 1, 1680, 500], [1660, 350], [1790, 380], [1800, 500], [1950, 500], [2130, 500]],
	}


static func _paketleme() -> Dictionary:
	return {
		"ad": "Paketleme hattı", "ipucu": "İlk bant geri taşır: hızlanıp girin. Işın sönmeden bandı bitirmeyin.",
		"boyut": [2700, 1000], "baslangic": [[320, 480, 0.0], [210, 480, 0.0]],
		"duvarlar": _cerceve(2700, 1000) + [[20, 20, 2660, 230]],
		"cukurlar": [[560, 740, 1900, 240]],
		"bantlar": [[[600, 250, 340, 490], -1, 0], [[1700, 250, 260, 490], 0, 1]],
		"lazerler": [[1120, 250, 1120, 740, 1.4, 3.4, 0.5], [2200, 250, 2200, 740, 1.6, 3.4, 0.0]],
		"kollar": [[1460, 500, 180, 1.3]],
		"civatalar": [[450, 850], [770, 330], [1240, 660], [1460, 290], [1830, 600], [2080, 320]],
		"kontroller": [[1135, 280, 210, 440], [1970, 280, 215, 440]],
		"bitis": [2420, 300, 220, 420], "hedef_sn": 55,
		"rota": [[540, 420], [980, 400], [1230, 380], [1330, 310], [1600, 300], [1980, 330], [2090, 400], [2330, 440], [2530, 510]],
	}


static func _isikli_kopru() -> Dictionary:
	return {
		"ad": "Işıklı köprü", "ipucu": "Köprü dar, ışın tam ortada. Sırada bekleyen frende dursun.",
		"boyut": [2500, 1000], "baslangic": [[340, 500, 0.0], [230, 500, 0.0]],
		"duvarlar": _cerceve(2500, 1000),
		"cukurlar": [[600, 20, 520, 960], [1400, 20, 560, 960]],
		"kopruler": [[580, 410, 560, 180], [1380, 410, 400, 180], [1600, 150, 180, 440], [1600, 150, 380, 180]],
		"lazerler": [[860, 400, 860, 600, 1.4, 3.6, 0.0], [1890, 140, 1890, 340, 1.6, 3.6, 1.5]],
		"civatalar": [[480, 200], [740, 500], [1250, 800], [1470, 500], [1690, 300], [2150, 750]],
		"kontroller": [[1160, 380, 200, 240]],
		"bitis": [2200, 560, 230, 260], "hedef_sn": 45,
		"rota": [[540, 500], [960, 500], [1260, 500], [1690, 500], [1690, 240], [2040, 240], [2160, 520], [2310, 690]],
	}


static func _son_vardiya() -> Dictionary:
	return {
		"ad": "Son vardiya", "ipucu": "Buz, ışın, kasa, boşluk ve kol. Halat sağ kalırsa siz de kalırsınız.",
		"boyut": [3000, 1200], "baslangic": [[320, 600, 0.0], [210, 600, 0.0]],
		"duvarlar": _cerceve(3000, 1200) + [[20, 20, 2960, 280], [20, 900, 2960, 280], [660, 300, 50, 260]],
		"buzlar": [[480, 300, 420, 600]],
		"lazerler": [[980, 300, 980, 900, 1.5, 3.5, 0.0], [2620, 300, 2620, 900, 1.5, 3.5, 1.0]],
		"cukurlar": [[1420, 300, 50, 600], [1820, 300, 90, 600]],
		"kasalar": [[1220, 600], [1220, 780]],
		"bantlar": [[[2130, 300, 150, 600], 0, -1]],
		"kollar": [[2430, 560, 130, 1.5]],
		"civatalar": [[420, 380], [800, 400], [1100, 820], [1640, 380], [1860, 600], [2430, 820]],
		"kontroller": [[995, 320, 195, 560], [1520, 320, 220, 560], [1915, 320, 200, 560]],
		"bitis": [2760, 460, 180, 280], "hedef_sn": 75,
		"rota": [[440, 660], [700, 730], [860, 680], [1110, 640], ["kasa", 0, 1445, 600], [1500, 600], [1640, 600], [1780, 600], [1990, 600], [2270, 700], [2430, 780], [2560, 700], [2740, 600], [2850, 600]],
	}
