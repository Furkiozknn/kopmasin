# Kopmasın!: durum (25.12.2026, sürüm 0.10.6)

0.2.1: müzik `muzik/mesai.ogg` (CC0) ve menüde/duraklatmada müzik ayarı; mesaide daha yüksek çalar.

Çalışma adı "Halatlı Arabalar" (Beşinci grup, 19). Son ad **Kopmasın!**. Bu adla yayımlanmış bir oyun aramada çıkmadı.

**Tek cümle:** İki küçük çekici bir halatla bağlı; halat gerilince çeker, koparsa son kontrol noktasına dönülür.

## Oynanış

- **Bölümler:** 15 kısa bölüm (10-15 aşağıda). Her biri yeni bir şey öğretir:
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
- **Gece Mesaisi (0.2):**
  - Tek ekranlık alan (1240x760), 3 lamba (10 can). Robotlar en yakın yanan lambaya gider ve 3,2 sn'de bir kemirir; üçü de sönünce biter.
  - Halat en az 95 px açık ve robota doğru 80 px/s'den hızlıysa biçer. Kombo 1,6 sn, en çok x8.
  - Türler: kaçak (1. dalga), makas (2., halatı 1,3 sn'de keser), kova (3., iki vuruş).
  - Kopan halat mesaiyi bitirmez, 1,6 sn sonra yeniden bağlanır. Dalga arasında yanan lamba +3 can; iki dalgada bir tamir kiti (+5, sönen lambayı da yakar).
  - Tek kişide yardımcı oyuncunun yanında kanat gibi koşar; Boşluk yardımcıyı durdurur, çevresinde dönülebilir.
- **Görünüm:**
  - Oyuncak şantiye, üstten: sıcak beton zemin, sarı-siyah ikaz şeritli çukurlar, kalın konturlu turuncu ve turkuaz çekiciler. Her şey gölgeli ve hafif yükseltili. Palet `gorunum/renk.gd`.
  - Teker izi, toz, kıvılcım, konfeti; gerilince kızaran ve titreyen halat.
- **Ses:** 0.9.0'dan beri çoğu gerçek kayıt (`ses/`). İki motor döngüsü (perde hıza bağlı), halat gıcırtısı ve kopma, düşme, cıvata, kontrol, kapı, kol ve bitiş sesleri.

## Market (0.10)

- Para cıvata: bölümde toplanan her cıvata, biten bölüm 2, yeni yıldız 4; Gece Mesaisi'nde dalga başına 1 ve biçilen 10 robotta 1.
- Seviye puanı: yeni yıldız 10, biten bölüm 3, mesai dalgası 2. Yedi seviye. Eski kayıttaki yıldızlar seviyeye ve yıldız başına 2 cıvataya çevrilir.
- 22 ürün, dört kademe: standart (8), nadir (9), altın (3), efsane (2). Efsane parayla alınmaz: Altın kaplama 15 bölümü bitirene, Renkli duman 8. dalgaya ulaşana parasız açılır.
- Tek seferlikler yalnız işe yaradığında harcanır. İki kişide güçler iki arabaya birden işler.
- Ürünler ve etkileri `mantik/veri.gd` (`MARKET`, `market_guc`), ekran ve kurallar `gorunum/market.gd` (bütün Godot oyunlarında ortak dosya).

## Dosyalar

- `mantik/veri.gd`: bütün sayılar.
- `mantik/dunya.gd`: durum ve kurallar. `adim(dt, girdiler)` her araba için `{gaz, don, fren}` alır.
- `mantik/mesai.gd`: Gece Mesaisi (Dunya'dan türer): lambalar, robotlar, dalgalar, puan, kanat ve deneme sürücüsü.
- `mantik/bolumler.gd`: 15 bölüm verisi.
- `mantik/bot.gd`: rota sürücüsü, takipçi, kasa itme, savrukluk, cıvata sapması.
- `gorunum/`: `renk.gd`, `sahne.gd` (çizim, kamera, efekt), `arayuz.gd` (menü, seçim, gösterge, paneller), `ses.gd`.
- `ana.gd`: girdi, döngü, kayıt, otomasyon.
  - `--bolum=mesai --tohum=`
  - `--ekran= --bolum= --sn= --kisi= --mod=menu|secim|son --temiz --zoom=`
  - `--olc= --boyut=`
  - `--tikla`
  - `--ikon=`
- `testler/`:
  - `calistir.gd`: 365 doğrulama.
  - `mesai_sim.gd [-- dikkat]`: Gece Mesaisi denge ölçümü.
  - `sim.gd`: bölümleri botla oynatır.
  - `profiller.gd`: 8 profil + 2b.
- `kilit.sh`, `kos.sh` (kilidi bekleyip komut koşar), `calistir_test.sh`, `yedekle.py`.

## Ölçümler

- **Mantık testleri:** 365/0. Her bölüm botla bitiyor ve az hata yapıyor.
- **Gerçek girdi:** `--tikla` 19/19 (menü, seçim, sürüş, Tab, Esc, R, iki kişi tuş ayrımı, bölüm sonu, Gece Mesaisi).
- **Gece Mesaisi (bot, 4 dikkat düzeyi, 32 oyun):** 85-277 sn, 4-9. dalga.
- **Profiller:** 243 bölüm denemesinden 242'si bitti.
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

## Dokunmatik (v0.3.0, 22.12.2026)
- `dokunmatik.gd` dokunuşu klavye tuşuna çevirir; düğmeler `ana.gd`/`main.gd` içindeki `_dokun_duzen` ile seçilir. Üretilen tuşlar `ekran_tusu` meta işareti taşır (cihaz no değiştirilirse InputMap eşleşmez).
- 844x390 ve dik ekran benzetiminde denendi; gerçek telefonda denenmedi.

## Dil, ses, paylaşma (v0.4.0, 22.12.2026)
- dokunmatik.gd ile aynı klasördeki `ortak.gd`, `dil.gd`, `ceviri.gd`. Kodda Türkçe metin anahtardır; yeni metin ekleyince `ceviri` tablosuna İngilizcesi de eklenir (`#` sayı, `{}` herhangi metin, sıra aynı kalmalı).
- Çevrilmemiş metinler: `godot --path . -- --dil=en` kapanırken `EKSIK` satırı yazar.

## Yeni bölümler ve oyun kolu (v0.5.0, 22.12.2026)
- 10 Buz pisti, 11 Kesik ışık, 12 Kaygan kasa, 13 Paketleme hattı, 14 Işıklı köprü, 15 Son vardiya. Liste 6 sütun; Gece Mesaisi kartı 16. sırada (`arayuz.MESAI_KART`).
- `buzlar`: yanal tutuş 9 yerine 1,3; kasa uzun kayar. `lazerler` [x1, y1, x2, y2, yanık sn, sönük sn, faz]: yanarken halata değerse kopar, arabaya zararı yok.
- Bot bütün bölümleri bitiriyor (365 doğrulama). Oyun kolu gerçek kolla denenmedi.
- Kol: sol çubuk sürer; iki kişide ikinci kol, yoksa sağ çubuk. A çapa/seç, Y araba değiştir, Start duraklat, Back baştan, menüde X iki kişi.

## v0.5.2 (22.12.2026)
- Duraklatma düğmesi halat göstergesinin üstünden alındı; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- Dokunmatikte ayrı metin: çeviri tablosunda `DOKUNMA`. Paylaşma düğmesi tıklanarak denendi.

## v0.5.3 (22.12.2026)
- Tablette akıcılık: saha tek çizimde toplanıyor. Duraklatınca düğmeler süreyi örtmez. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.

## v0.6.0 (23.12.2026)
- Dokulu sandıklar; şantiyenin kenarında variller, kum torbaları ve barikatlar. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.

- **Ara sahneler (0.8):** paydosta kalan iki çekici (giriş; ilk oyunda bir kez, sonra menüde Hikâye), 10. bölümden önce buz ve kızıl ışın, ilk Gece Mesaisi, son bayrak ve sönen lambalar (birer kez). Hepsi bölüm aralarında oynar. Kod `gorunum/ara_sahneler.gd`, bant ve yazı `gorunum/ara_sahne.gd`; kamera `sahne.cekim`. Sahne kendi `Dunya`'sını kurar, bitince oyununkini geri verir. Bayraklı otomatik koşularda oynamaz.

## Görünüm mimarisi (v0.7.0)
- Zemin, çukur, köprü, bant yatağı ve duvarlar bölüm başında bir kez kurulan iki ağdır (`sahne._sabit_kur`, `gorunum/orgu.gd`, `zemin.gdshader`). Eskiden bütün saha her karede yeniden çiziliyordu (tablette 26 ms).
- Araç, kasa, cıvata, direk, robot `doku/parca.png` içinden çizilir; `cisim.gdshader` `parca_n.png` ile kabartma ve sabit yönlü ışık verir. Yerler `gorunum/parca.gd`.
- Gece Mesaisi ışığı `isik.gdshaderinc`: üç lamba ve iki far. Gölgeler en yakın lambadan uzağa düşer.
- Gösterge yalnız içeriği değişince çizilir (`arayuz._yenile`); halat çubuğu ayrı düğümde.
- Tablet (Galaxy Tab A7): bölümler 25'ten 55'e, Gece Mesaisi 17'den 45 kare/sn'ye.

## v0.7.0 (23.12.2026)
- Yeni görünüm: dokulu beton ve moloz, derin çukurlar, yumuşak gölgeler, kabartmalı çekiciler ve gece mesaisinde gerçek lamba ışığı. Telefon ve tablette belirgin biçimde daha akıcı.

## v0.8.0 (23.12.2026)
- Kısa ara sahneler: paydosta kalan iki çekici, buz tutan yarı, ilk Gece Mesaisi, son bayrak ve sönen lambalar. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.

## v0.9.0 (23.12.2026): gerçek sesler

- `ses/` 20 OGG (~200 KB), kaynak `ses/KAYNAK.txt`. `cal()` dizi verilen sesten birini seçer; havuz 12. İki aracın ayrı motor döngüsü var, perde hıza bağlı. Kapı kapanışı ayrı ses (`kapi_kapa`).
- Kodla kalanlar: menü tıkı, cıvata, bayrak, sarkma uyarısı, makas, kemirme, dalga, bitiş ve mesai sonu tınısı.
- Sesli kayıtla düzeylere bakıldı; kulakla dinlenmedi.

## v0.10.0 (23.12.2026)
- Market açıldı: cıvatayla alınan 22 ürün; standart, nadir, altın ve efsane kademeleri, seviye kilidi ve alım sınırı var. Yedek halat, emniyet kancası, çivili lastik, tavan ördeği, ışıklı halat. Altın kaplama 15 bölümü bitirince, Renkli duman 8. dalgaya ulaşınca parasız açılır.

## v0.10.1 (23.12.2026): Android
- Android: `ortak.gd` geri tuşu (ana menüde çıkar, başka yerde Esc), arkaya atılınca duraklatma, paylaşma menüsü, "Görüntü" ayarı, gizlilik metni. Paket betiği `D:\Claude Code\android\godot-yap.py` (`--dene` hızlı deneme APK'sı); izin yok, satış kodu yok. Kullanılmayan dosya bulunmadı.
- Paket adı `io.github.furkiozknn.kopmasin`. İki kişilik oyun uygulamada da var: iki çubukla dokunmatikte oynanıyor.
- Telefon düzeltmeleri (altı oyunda ortak): geri ve ses tuşları klavye sayılmaz (`klavye()`; yoksa ekran düğmeleri kalkıyordu), kaynaklar penceresini açan dokunuş onu kapatmaz.
- Galaxy Tab A7: menü ve oyun tam çözünürlükte 60 kare/sn; dokunmatik, geri tuşu ve ara sahne denendi. İpucu şeridi dokunmatikte üstte.

## v0.10.2 (23.12.2026): karakter testinin bulgusu
- Gece Mesaisi'nde hiç tuşa basmadan 1 cıvata ve 2 puan geliyordu: `Veri.mesai_kazanc` ulaşılan dalgayı ödüyor, ilk dalga kendiliğinden başlıyor. Artık biçilen robot 0 ise kazanç 0. En az bir robot biçen oyuncunun kazancı aynı.
- Tek kişide "Halat koptu! Sen çekti." yerine "Sen çektin." yazar.

## v0.10.3 (23.12.2026): karakter testinin bulguları
- Bitiş oku: `sahne.bitis_yonu()` bitiş ekranın dışındayken yön verir, `arayuz._ok` her kare yazısız çizer. Gece Mesaisi'nde yok.
- Duvar rengi `Renk.BARIYER`; `DUVAR_UST` yalnız düğme ve kartlarda kaldı.
- Duran araçta direksiyon çalışmadığı için burnu duvara dayanan araç gaz + dönüşle kıpırdamıyordu. `Dunya.onu_kapali()` doğruyken gazla direksiyon aracı yerinde çevirir (`Veri.DUVAR_DONUS`). Botlar da yararlanır; bütün bölümler botla bitiyor.
- İlk bölümün ipucu şeridi iki satır ve 14 saniye: ikinci satır tuşlar. Duvara 0,8 sn gaz verene ipucu çıkar (`_dayandi`).
- Ortak `market.gd`: alınmış üründe sıradaki kademe seviyeye takılıysa kart sönmez, düğme "Alındı" yazar.

## v0.10.4 (24.12.2026): telefon düzeltmeleri
- Bitiş oku: `arayuz._ok_yeri()` oku yönünü bozmadan ortaya çeker, ekran tuşları ve çubuk (`engeller`) açıkta kalır. Eski yer 180 yönün 23'ünde tuşların altındaydı. Üstteki ipucu şeridi açıkken onun da altında başlar.
- Alt satırlar (menü, bölüm seçme, oyun): `_alt_satir()` parmakla 22 punto (11 dp) ve koyu şerit; klavyeyle eskisi gibi. `arayuz.parmak` menüde de doğrudur (`ortak.dokunma`), `dokunmatik` yalnız ekran tuşları açıkken.
- `--tikla` 30/30 (sonuncusu oku 180 yönde dener).

## v0.10.5 (24.12.2026): kaybolan ilk dokunuş
- Hata (tablette görüldü): oyunu parmakla başlatıp geri tuşuyla durdurunca "Devam"a ilk dokunuş kayboluyordu. Menü parmak basınca çalışıyor, oyun başlayınca `dokunmatik.gd` fare taklidini parmak kalkmadan kapatıyordu; motor o parmağı hep basılı sanıyordu.
- Düzeltme: taklit, basılan parmak kalkana kadar açık kalır. Yarım kalan fare basışı `_birak()` içinde ekran dışında bırakılır.
- Test: `--tikla` "geri tuşundan sonra Devam ilk dokunuşta sürdürdü" (eski dosyayla kalıyor).
- Aynı dosyanın eski hâli Buz Hattı, Zombi Salgını ve Ocak Nöbeti'nde duruyor; düğmesi parmak kalkınca çalışan Buz Hattı etkilenmiyor. Sonraki güncellemelerinde bu dosya kopyalanır.

## v0.10.6 (25.12.2026)
- Bitirdiğin bölüm artık boşa gitmez, bitişten hemen sonra R tuşuna basınca ya da duraklatıp çıkınca önce sonuç yazılır ve gösterilir, Gece Mesaisi için de geçerli. Fazla mesai fişi yalnız yıldız kazandırınca harcanır. İngilizcede Türkçe kalan cıvata uyarıları çevrildi.
