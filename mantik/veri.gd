class_name Veri
## Bütün sayılar tek yerde.

# Araba
const ARABA_R := 17.0 # çarpışma yarıçapı
const IVME := 720.0 # px/s² gaz
const GERI_IVME := 420.0
const AZAMI_HIZ := 270.0
const AZAMI_GERI := 140.0
const SURTUNME := 1.25 # ileri yönde hız sönümü (1/s)
const YANAL_TUTUS := 9.0 # yanal kaymanın sönümü (1/s); düşük = drift
const DONUS := 3.4 # rad/s, tam hızda
const DUVAR_DONUS := 0.35 # burnu duvara dayalı araç gazla ve direksiyonla yerinde döner (DONUS çarpanı)
const FREN := 9.0
const FREN_KUTLE := 5.0 # frendeki araba halatta bu kadar ağır sayılır

# Halat
const HALAT_BOY := 170.0 # bu uzunluğa kadar gevşek
const HALAT_K := 14.0 # gerilince yay katsayısı (1/s²)
const HALAT_SONUM := 3.0
const KOPMA_FARK := 46.0 # bu kadar uzarsa gerilim birikir
const KOPMA_SURE := 0.45 # o gerilim bu kadar sürerse kopar
const ANINDA_KOPMA := 92.0

# Çukur
const DUSME_SURE := 0.35 # halat tutmazsa düşmeden önceki süre
const SARKMA_CEKIS := 200.0 # sarkan arabayı çukura (arkadaşından uzağa) çeken kuvvet
const SARKIK_GUC := 0.35 # sarkarken gaz gücü

# Kasa
const KASA_R := 21.0
const KASA_SURTUNME := 4.0

# Döner kol
const KOL_ITIS := 260.0

# Bant
const BANT_HIZ := 120.0

# Buz: teker tutmaz, halatla dönülür
const BUZ_TUTUS := 1.3 # yanal kaymanın sönümü (normalde 9)
const BUZ_IVME := 0.55
const BUZ_FREN := 0.3
const BUZ_KASA := 0.8 # kasa buzda uzun kayar

# ---------------------------------------------------------------- market
# Para cıvatadır: bölümlerde toplanır, yeni yıldız ve Gece Mesaisi de verir. Seviye puanı yıldızla ve mesaiyle artar.

const MARKET_ESIK := [30, 80, 160, 260, 380, 520] # 2.-7. seviye
const PUAN_YILDIZ := 10
const PUAN_BITIRME := 3
const MARKET := [
	{"id": "yedek", "ad": "Yedek halat", "acik": "Çekip koparırsan ya da makas keserse halat bir kez olduğu yerde yeniden bağlanır.", "fiyat": 4, "sev": 1, "sinir": 2, "tek": true},
	{"id": "halat", "ad": "Kalın halat", "acik": "Halat her kademede yüzde 7 daha geç kopar.", "fiyat": [12, 24, 40], "sev": [1, 3, 5], "sinir": 3},
	{"id": "emniyet", "ad": "Emniyet kancası", "acik": "Çukura düşen araç bir kez kenara geri çekilir.", "fiyat": 5, "sev": 2, "sinir": 2, "tek": true},
	{"id": "kit", "ad": "Yedek ampul", "acik": "Gece Mesaisi'nde sönen ilk lamba yarı canla yeniden yanar.", "fiyat": 6, "sev": 2, "sinir": 2, "tek": true},
	{"id": "motor", "ad": "Motor bakımı", "acik": "Araçlar her kademede yüzde 6 daha çabuk hızlanır, yüzde 3 daha hızlı gider.", "fiyat": [14, 26, 42], "sev": [2, 4, 6], "sinir": 3},
	{"id": "fis", "ad": "Fazla mesai fişi", "acik": "Yıldız için süre hedefi 10 saniye uzar. Yalnız işe yaradığı bölümde harcanır.", "fiyat": 8, "sev": 3, "sinir": 1, "tek": true},
	{"id": "lamba", "ad": "Kalın lamba camı", "acik": "Mesai lambaları her kademede 2 ısırık daha dayanır.", "fiyat": [16, 30], "sev": [2, 4], "sinir": 2},
	{"id": "lastik", "ad": "Çivili lastik", "acik": "Buzda tekerler daha iyi tutar, fren daha kısa sürer.", "fiyat": [18, 32], "sev": [3, 5], "sinir": 2},
	{"id": "miknatis", "ad": "Cıvata mıknatısı", "acik": "Cıvatalar daha uzaktan toplanır.", "fiyat": 18, "sev": 2, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "halat_seker", "ad": "Şeker halat", "acik": "Kırmızı beyaz çizgili halat.", "fiyat": 12, "sev": 2, "sinir": 1, "ozel": true, "kd": "n", "grup": "halat"},
	{"id": "sus_flama", "ad": "Damalı flama", "acik": "Araçların arkasında dalgalanır.", "fiyat": 16, "sev": 2, "sinir": 1, "ozel": true, "kd": "n", "grup": "sus"},
	{"id": "tirnak", "ad": "Kenar tırnağı", "acik": "Sarkan araç kenara daha güçlü tutunur; boşta kalınca biraz daha geç düşer.", "fiyat": 22, "sev": 3, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "capa", "ad": "Ağır çapa", "acik": "Frendeki araç halatı daha sağlam tutar.", "fiyat": 24, "sev": 3, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "duman_pembe", "ad": "Pembe duman", "acik": "Hızlanınca tekerlerden pembe duman çıkar.", "fiyat": 14, "sev": 3, "sinir": 1, "ozel": true, "kd": "n", "grup": "duman"},
	{"id": "bicer", "ad": "Dikenli halat", "acik": "Mesaide halat robotları daha yavaşken de biçer, makas onu daha geç keser.", "fiyat": 30, "sev": 4, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "halat_zincir", "ad": "Çelik zincir", "acik": "Halatın yerine kalın zincir. Yalnız görünüştür.", "fiyat": 26, "sev": 4, "sinir": 1, "ozel": true, "kd": "n", "grup": "halat"},
	{"id": "sok", "ad": "Kıvılcımlı lamba", "acik": "Kemirilen lamba 5 saniyede bir yanındaki robotları iter.", "fiyat": 36, "sev": 5, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "sus_ordek", "ad": "Tavan ördeği", "acik": "İki aracın tepesine birer lastik ördek.", "fiyat": 40, "sev": 5, "sinir": 1, "ozel": true, "kd": "a", "grup": "sus"},
	{"id": "yayli", "ad": "Yaylı kanca", "acik": "Mesaide kopan halat iki kat çabuk bağlanır, kombo bozulmaz.", "fiyat": 44, "sev": 6, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "halat_isik", "ad": "Işıklı halat", "acik": "Üstünde renkli ampuller yanar.", "fiyat": 48, "sev": 6, "sinir": 1, "ozel": true, "kd": "a", "grup": "halat"},
	{"id": "sus_altin", "ad": "Altın kaplama", "acik": "Kasa, tampon ve tavan altın olur.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "kd": "e", "kosul": "15 bölümün hepsini bitir", "grup": "sus"},
	{"id": "duman_renkli", "ad": "Renkli duman", "acik": "Duman durmadan renk değiştirir.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "kd": "e", "kosul": "Gece Mesaisi'nde 8. dalgaya ulaş", "grup": "duman"},
]


## Alınan ürünlerin oyundaki karşılığı. adet: (id) -> int. Boş sözlük marketsiz oyundur.
static func market_guc(adet: Callable) -> Dictionary:
	var g := {}
	for id: String in ["yedek", "emniyet", "kit"]:      # oyunda azalır
		if adet.call(id) > 0:
			g[id] = adet.call(id)
	if adet.call("fis") > 0:
		g["ek_sure"] = 10.0
	g["halat"] = 1.0 + 0.07 * adet.call("halat")
	g["ivme"] = 1.0 + 0.06 * adet.call("motor")
	g["hiz"] = 1.0 + 0.03 * adet.call("motor")
	g["buz_tutus"] = BUZ_TUTUS + 0.9 * adet.call("lastik")
	g["buz_fren"] = BUZ_FREN + 0.15 * adet.call("lastik")
	g["lamba"] = 2 * adet.call("lamba")
	if adet.call("miknatis") > 0:
		g["miknatis"] = 22.0
	if adet.call("tirnak") > 0:
		g["sarkik_guc"] = 0.5
		g["dusme"] = 0.5
	if adet.call("capa") > 0:
		g["capa"] = 8.0
	if adet.call("bicer") > 0:
		g["bicme"] = 0.75
		g["kesme"] = 1.5
	if adet.call("sok") > 0:
		g["sok"] = 5.0
	if adet.call("yayli") > 0:
		g["baglanma"] = 0.5
	return g


## Bölüm sonu: [cıvata, seviye puanı].
static func bolum_kazanc(civata: int, yeni_yildiz: int) -> Array:
	return [civata + 2 + 4 * yeni_yildiz, PUAN_BITIRME + PUAN_YILDIZ * yeni_yildiz]


## Gece Mesaisi sonu: [cıvata, seviye puanı]. Hiç robot biçilmeden biten mesai kazandırmaz; yoksa beklemek cıvata getirir.
static func mesai_kazanc(dalga: int, bicilen: int) -> Array:
	if bicilen <= 0:
		return [0, 0]
	return [dalga + bicilen / 10, dalga * 2 + bicilen / 10]


## Efsane ürünün koşulu tamam mı. acik: biten son bölümün numarası.
static func market_basari(id: String, acik: int, mesai_rekor: Dictionary) -> bool:
	match id:
		"sus_altin":
			return acik >= 15
		"duman_renkli":
			return mesai_rekor.values().any(func(r: Variant) -> bool: return r is Array and (r as Array).size() == 2 and int(r[1]) >= 8)
	return false


## Marketten önceki kayıt: yıldızlar ve rekor dalgalar seviye puanına sayılır.
static func market_eski_puan(yildizlar: Dictionary, mesai_rekor: Dictionary) -> int:
	var p := 0
	for y: Variant in yildizlar.values():
		p += PUAN_YILDIZ * int(y)
	for r: Variant in mesai_rekor.values():
		if r is Array and (r as Array).size() == 2:
			p += 4 * int(r[1])
	return p
