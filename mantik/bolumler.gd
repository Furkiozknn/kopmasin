class_name Bolumler
## Bölüm verileri. Dikdörtgenler [x, y, g, y]; direk [x, y, r]; kol [x, y, yarı uzunluk, hız rad/s];
## bant [[dikdörtgen], yön x, yön y]; plaka/kapı [[dikdörtgen], kimlik].
## rota: test botunun öndeki arabayla izlediği yol (oyuncuya gösterilmez).


static func liste() -> Array:
	return [_santiye(), _direkler(), _cukur_yolu(), _sarkma(), _kasa_koprusu(), _plaka_kapisi(), _bant_kollar(), _supurge(), _vinc_sahasi()]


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
