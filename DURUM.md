# Kopmasın!: durum (18.12.2026, sürüm 0.1)

Çalışma adı "Halatlı Arabalar" (Beşinci grup, 19). Son ad **Kopmasın!**. Bu adla yayımlanmış bir oyun aramada çıkmadı.

**Tek cümle:** İki küçük çekici bir halatla bağlı; halat gerilince çeker, koparsa son kontrol noktasına dönülür.

## Oynanış

- **Bölümler:** 9 kısa bölüm. Her biri yeni bir şey öğretir:
  1. sürüş ve halat
  2. direkler
  3. köprü ve sarkma
  4. boşluktan sarkarak geçme
  5. kasayla çukur doldurma
  6. plaka ve kapı
  7. bant ve döner kol
  8. iki plaka ve halatla süpürme
  9. hepsi bir arada
- **Halat kuralları:**
  - **Gevşek:** 170 px'e kadar kuvvet yok.
  - **Gergin:** yay gibi çeker.
  - **Kopma:** 46 px fazla uzama 0,45 sn sürerse, ya da tek seferde 92 px'ten fazla uzarsa kopar.
  - **Frende çapa:** frendeki araba halatta 5 kat ağır sayılır.
- **Çukur:**
  - Halat gerginken arkadaşın yoldaysa araba sarkar. Sarkan araba zayıf çekişle tırmanabilir.
  - Halat gevşekse 0,35 sn sonra düşer.
  - Böylece "biri sarkar, öteki tutar" bulmacası kurulur: çok gevşekse düşersin, çok gerilirse kopar.
- **Kasa:**
  - Araba kasayı kepçe gibi iter. Gergin halat da kasaları süpürür.
  - Çukura düşen kasa çukuru doldurur. Plakaya giren kasa oturur ve kilitlenir.
  - Plakalar için kasa kalmayacaksa çukura düşen kasa başladığı yere döner (kilitlenme önlemi).
- **Döner kol:** iter ama öldürmez. Kol çarpmasından sonraki 0,8 sn'de halat kopmaz (haksız ceza olmasın).
- **Ceza ve ödül:**
  - Kopma ya da düşmede 0,5 sn perde, son kontrol noktasından devam.
  - Kopmada suçlu yazılır ("Halat koptu! Turuncu çekti.").
  - Bölüm sonunda kim kaç kez kopardığı ve "Halatı en çok X çekti" satırı çıkar.
  - Yıldızlar: bitirmek, süre hedefi, bütün cıvatalar. Bölümler sırayla açılır; kayıt `user://kopmasin_kayit.json`.
- **İki kişi:** 1. oyuncu WASD, 2. oyuncu yön tuşları; aynı ekran, ortak kamera.
- **Tek kişi:**
  - Oyuncu WASD ya da yön tuşlarıyla bir arabayı sürer; ötekini yardımcı sürer (izini takip eder, boşluk kenarında halatı gerer, sarkanı tutar).
  - Boşluk tuşu yardımcıyı frene alır (çapa), Tab araba değiştirir.
- **Görünüm:**
  - Oyuncak şantiye, üstten: sıcak beton zemin, sarı-siyah ikaz şeritli çukurlar, kalın konturlu turuncu ve turkuaz çekiciler. Her şey gölgeli ve hafif yükseltili. Palet `gorunum/renk.gd`.
  - Teker izi, toz, kıvılcım, konfeti; gerilince kızaran ve titreyen halat.
- **Ses:** hepsi kodla üretilir. İki motor döngüsü (perde hıza bağlı), halat gıcırtısı ve kopma, düşme, cıvata, kontrol, kapı, kol ve bitiş sesleri.

## Dosyalar

- `mantik/veri.gd`: bütün sayılar.
- `mantik/dunya.gd`: durum ve kurallar. `adim(dt, girdiler)` her araba için `{gaz, don, fren}` alır.
- `mantik/bolumler.gd`: 9 bölüm verisi.
- `mantik/bot.gd`: rota sürücüsü, takipçi, kasa itme, savrukluk, cıvata sapması.
- `gorunum/`: `renk.gd`, `sahne.gd` (çizim, kamera, efekt), `arayuz.gd` (menü, seçim, gösterge, paneller), `ses.gd`.
- `ana.gd`: girdi, döngü, kayıt, otomasyon.
  - `--ekran= --bolum= --sn= --kisi= --mod=menu|secim|son --temiz --zoom=`
  - `--olc= --boyut=`
  - `--tikla`
  - `--ikon=`
- `testler/`:
  - `calistir.gd`: 172 doğrulama.
  - `sim.gd`: bölümleri botla oynatır.
  - `profiller.gd`: 8 profil + 2b.
- `kilit.sh`, `kos.sh` (kilidi bekleyip komut koşar), `calistir_test.sh`, `yedekle.py`.

## Ölçümler

- **Mantık testleri:** 172/0. Her bölüm botla bitiyor ve az hata yapıyor.
- **Gerçek girdi:** `--tikla` 14/14 (menü, seçim, sürüş, Tab, Esc, R, iki kişi tuş ayrımı, bölüm sonu).
- **Profiller:** 243 bölüm denemesinden 242'si bitti. Ayrıntı `DEGERLENDIRME.md`.
- **Kare hızı (960x540, vsync kapalı):**
  - Bant ve kollar: ort. 95 fps, en kötü %1: 53.
  - Çukur yolu: ort. 205 fps, en kötü %1: 127.

## Denenmeyenler

- Ses kulakla dinlenmedi.
- Web dışa aktarımı ve tarayıcıda çalışma denenmedi.
- İnsan oyuncuyla oynanmadı.

## Çevrimiçi nasıl eklenir

- `Dunya` girdiden ayrı ve belirlenimci (sabit dt). İki tarayıcı arasında yalnız her karenin `{gaz, don, fren}` girdisini gönderen kilitli adım (lockstep) yeterli olur.
- WebRTC ya da WebSocket ile; kopma ve düşme olayları zaten durumdan türediği için ayrıca eşitlemeye gerek kalmaz.

## Bilinen eksikler

- **Halat ve duvar:** halat duvarların ve direklerin içinden geçer; duvara sarılmaz.
- **Savruk bot takılması:** 243 denemeden birinde savruk bot, Vinç sahasında kasayı köşeden itemedi. İnsanda R ile baştan alınır.
- **Müzik:** yok.

## Yedek

- `_yedek\halatli-arabalar_20261218-231700_ilk-surum.zip`
