# Kopmasın!: değerlendirme (18.12.2026, sürüm 0.1)

**Genel puan: 6,5/10.**

- **Çalışanlar:** halat kuralı (çeker, kopar, sarkanı tutar, kasa süpürür) çalışıyor. 9 kısa bölümün hepsi botla bitiyor. Aynı klavyede iki kişi ve yardımcılı tek kişi var.
- **Eksikler:** bölüm sayısı az. İnsanla oynanmadı. Müzik yok. Halat duvara sarılmıyor.

## Nasıl ölçüldü

- **Mantık testleri:** `testler/calistir.gd`, 172 doğrulama, 0 kalan. Bunlara her bölümün botla bitmesi, başlangıcın güvenli olması ve cıvataların ulaşılabilir olması dahil.
- **Gerçek girdi testi:** `ana.gd --tikla`, 14/14. Fare tıklaması ve tuşlar `push_input` ile verildi.
- **Profiller:** `testler/profiller.gd`, 8 profil + 2b. Her biri 3 tohumla 9 bölümün hepsini oynadı: profil başına 27 bölüm, toplam 243.
  - Öndeki araba "oyuncu" botudur: cesaret, direksiyon gürültüsü ve ara sıra savrulma, cıvata toplama ayarları var.
  - Arkadaki araba yardımcıdır, 2b'de ikinci oyuncu.
  - Her bölüm en çok 300 sn.
- **Bot ile insan farkı:** bot rotayı biliyor. İnsan için süreleri ~2-3 ile çarp. Bu, toplamda 10-15 dakikalık bir ilk oynayış eder.
- **Kare hızı:** 960x540, vsync kapalı. En yoğun bölümde ort. 95 fps (en kötü %1: 53), sade bölümde ort. 205 fps.
- **Sınırlar:** ses kulakla dinlenmedi. Tarayıcıda denenmedi.

## Profiller (son ölçüm, 3 tohum)

| Profil | Biten | Süre (dk) | Kopma | Düşme | Yıldız (27) | Cıvata | En uzun yenisiz (sn) | Komik an/dk | Puan |
|---|---|---|---|---|---|---|---|---|---|
| Sıradan | 27/27 | 4,4-5,3 | 0-1 | 0-4 | 17-18 | %42 | 48 | 5,3 | 7 |
| Acemi | 26/27 | 5,3-10,7 | 1-2 | 0-4 | 15-18 | %45 | 291* | 5,4 | 6 |
| Hırslı | 27/27 | 4,5-7,4 | 0 | 2-4 | 18-22 | %76 | 141 | 11,4 | 6 |
| Hikâye | 27/27 | 4,3-4,9 | 0 | 0-4 | 17-19 | %45 | 26 | 6,7 | 4 |
| Keşifçi | 27/27 | 5,6-6,2 | 0-1 | 2-4 | 20-21 | %77 | 48 | 8,5 | 6 |
| Harcayan (varsayımsal) | 27/27 | 5,9-6,9 | 0 | 3-11 | 18-19 | %78 | 118 | 12,5 | 6 |
| İdareli | 27/27 | 4,9-5,9 | 0-1 | 0-5 | 16-18 | %43 | 65 | 8,1 | 7 |
| Yayıncı | 27/27 | 5,8-9,6 | 0-2 | 4-6 | 16-19 | %77 | 137 | 9,4 | 8 |
| 2b iki kişi | 27/27 | 6,3-7,4 | 0-1 | 3-9 | 17-20 | %80 | 38 | 12,3 | 8 |

\* Acemi'nin bir koşusu, savruk botun Vinç sahasında kasayı duvar köşesinden itememesiyle 300 sn'de kesildi.

**Profil notları:**

- **Sıradan / İdareli:** bölümler kısa, her biri yeni bir öğe getiriyor. Kopma çok seyrek; ceza son kontrol noktasına 0,5 sn'lik dönüş.
- **Acemi:** tam gaz ve savruk direksiyon en çok Çukur yolu'nda düşürüyor; yine de 27 bölümün 26'sını bitirdi. Sarkma ve "kurtuldum" anları acemiye ikinci şans veriyor.
- **Hırslı:** üç yıldız için cıvata ve süre birlikte zorluyor (22/27 yıldıza kadar). Süre hedefleri bot hızına göre gevşek; insan için uygun.
- **Hikâye:** hikâye yok, yalnız bölüm ipuçları var. Bu profile en zayıf hitap eden yan bu.
- **Keşifçi:** cıvataların %77'sini topladı. Boşluğun üstündeki cıvatalar sarkarken alınıyor; bu, keşfe ödül veren tek özgün an.
- **Yayıncı ve 2b:** komik an yoğunluğu en yüksek gruplarda (dakikada 9-12 kopma, düşme, kol çarpması ya da sarkma). Suçlu etiketi ("Halatı en çok Turkuaz çekti") arkadaşla oynamanın tuzu.

## Varsayımsal harcama (2b bölümü)

Oyunda mağaza yok, eklenmedi. Test tarafında, satılsa en akla yatkın kolaylık olan "sağlam halat" (kopma eşiği x1,5) denendi:

- **Harcayan** (sağlam halat, cıvata toplar): kopma 0. Ama düşme 3-11'e çıktı. Halat sağlamlaşınca oyuncu daha gevşek sürüyor ve köprüden çıkıyor. Yıldız 18-19.
- **İdareli** (normal halat): kopma 0-1, yıldız 16-18.

**Okuma:** sağlam halat oyunu belirgin kolaylaştırmıyor; kopma zaten seyrek, asıl zorluk düşmek. Satılabilecek bir avantaj, çekirdek kuralı (halatı gergin ama koparmadan tutmak) bozmadan anlamlı olmuyor. Bu yüzden harcama yeri eklemek önerilmez.

## İlk ve son ölçüm

| Profil | İlk | Son |
|---|---|---|
| Sıradan | kopma 6-10 | kopma 0-1 |
| Acemi | 25/27 bitti | 26/27 |
| Keşifçi | 25/27 bitti, bir koşuda 56 düşme | 27/27, düşme 2-4 |
| Yayıncı | 25/27 bitti, kopma 17'ye kadar | 27/27, kopma 0-2 |
| 2b | 26/27 bitti | 27/27 |

**Arada yapılan düzeltmeler:**

1. **Kol çarpması halatı koparıyordu.** Haksız ölüm; araştırmadaki en sık şikâyetlerden. Kol itişi sınırlandı ve çarpmadan sonra 0,8 sn kopma affı eklendi.
2. **Gergin halat plakadaki kasayı süpürüp düşürüyordu.** Plakaya giren kasa artık oturup kilitleniyor ("Tık!").
3. **Halat son kasayı başka çukura süpürünce oyun kilitleniyordu.** Plakalar için kasa kalmayacaksa kasa başladığı yere dönüyor.
4. **Vinç sahasındaki boşluk kapıya çok yakındı.** Halatı germek için yer kalmıyordu; boşluk ileri alındı.
5. **Yardımcı köşelerde takılıyordu.** Yardımcı izden kopunca en yakın iz noktasına dönüyor, halat gerginken geri gitmiyor. Önde giden, arkadaşı takılınca geri gelip halatı gevşetiyor.
6. **Kasa itmek kayıyordu.** Araba artık kasayı kepçe gibi itiyor; kasa arabanın gidişine uyuyor. Oyuncu için de daha öngörülebilir.

## Rakiplerle karşılaştırma (10 ölçüt)

| Ölçüt | Kopmasın! | Chained Together | Heave Ho | Pico Park | Tether (tarayıcı) |
|---|---|---|---|---|---|
| Başlama | menüden 2 tık, ilk cıvata 5 sn | kurulum, uzun tırmanış | kurulum | kurulum | anında |
| Kural açıklığı | her bölümde tek satır ipucu | az | az | az | tek tuş |
| Bağ hissi | gerilim çubuğu, kızaran ve titreyen halat | zincir "öngörülemez" şikâyeti | sallanma övülüyor | bağ yok | ip gevşekken görünmüyor |
| Ceza | 0,5 sn, son kontrol noktası | çok sert (aşağı düşüş) | bölüm baştan | bölüm baştan | oyun biter |
| Suçlu gösterme | var (kopmada ve bölüm sonunda) | en çok istenen, yok | yok | yok | yok |
| Tek kişi | yardımcı + çapa + araba değiştirme | var | zayıf | yok | yok |
| İçerik | 9 bölüm, 10-15 dk | saatler | ~1-2 saat | 48 bölüm | sonsuz arena |
| Kamera | ikisini ve halatı hep gösterir | şikâyet var | tek ekran | tek ekran | tek ekran |
| Görünüm | düz renk, kontur, oyuncak şantiye | 3B | çizgi film | sade | sade |
| Erişim | tarayıcı, kurulumsuz | Steam | Steam | Steam | tarayıcı |

**Önde olduklarımız:**

- Halatla bağlı araba türünde tarayıcıda rakip yok.
- Hızlı başlangıç ve hafif ceza.
- Suçlu etiketi.
- Görünür gerilim.
- Tek kişide gerçek bir yardımcı.

**Geride olduklarımız:**

- İçerik miktarı.
- Halat fiziği basit: duvara sarılmıyor, sallanma yok.
- Müzik yok.
- Çevrimiçi yok.

## Ne eklenir, ne çıkarılır

- **Eklenir (önem sırasıyla):**
  1. 6-8 bölüm daha. Özellikle iki boşluk arka arkaya ve bant üstünde sarkma.
  2. Halatın direğe sarılması (direği makara gibi kullanma).
  3. Kısa döngülü müzik.
  4. Bölüm sonunda kopmanın 2 sn'lik tekrarı (rakip yorumlarındaki en çok istenen şey).
- **Çıkarılmaz ama izlenir:** döner kollar. Af kuralıyla adil, ama insanla denenmeli.
- **Eklenmez:** mağaza, sağlam halat gibi kolaylık satışı (2b ölçümüne göre anlamsız).
