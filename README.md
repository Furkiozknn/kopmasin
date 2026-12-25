# Kopmasın!

*English:* free browser game, [play it here](https://furkiozknn.github.io/kopmasin/). The menu has a Türkçe/English button.

İki küçük çekici bir halatla bağlı: halat gerilince çeker, koparsa son kontrol noktasına dönersiniz.
Üstten görünümlü, on beş kısa bölümlük bir oyuncak şantiye. İki kişi aynı klavyede ya da tek kişi yardımcı arabayla.

Two little tow trucks tied together by one rope: it pulls when it goes taut, and if it snaps you are back at
the last checkpoint. A top-down co-op puzzle-driving game with fifteen short levels. Two players on one keyboard,
or solo with a helper truck. Night Shift mode: mow down runaway robots with the rope before they chew out your lamps.
Made with Godot 4.

**Oyna / Play:** https://furkiozknn.github.io/kopmasin/ · [itch.io](https://furkiozknn.itch.io/kopmasin)

![Kopmasın!](yayin-gorsel/afis.png)

## Nasıl oynanır

- İki araba da bitiş bayrağına girince bölüm biter. Halat gevşekken serbestsiniz; gerilince öteki arabayı çeker.
- **Halat fazla gerilirse kopar.** Kimin çektiği ekrana yazılır; bölüm sonunda kim kaç kez kopardı görünür.
- Çukurda halat gerginse ve arkadaşın yoldaysa araba sarkar; arkadaşın seni tutar. Halat gevşekse düşersin.
- Kasaları araba iter, gergin halat süpürür. Çukura düşen kasa çukuru doldurur, plakaya giren kasa kapıyı açar.
- Buzda teker tutmaz. Yanan kızıl ışın halatı keser, sönünce geçilir.
- Her bölümde üç yıldız: bitirmek, süre hedefi, bütün cıvatalar.
- **Gece Mesaisi** (bölüm listesinin son kartı, hep açık): kaçak robotlar şantiyenin üç lambasını kemirir. Tek silahınız
  halat: arabaları ayırıp gerin ve robotların üstünden hızla süpürün. Makaslı robotlar halatı keser (ezin ya da savurun),
  kovalar iki vuruşta düşer, art arda biçmek puanı katlar. Üç lamba da sönünce mesai biter; tek ve iki kişilik rekor ayrı.
- **Market** (menüde ya da M): topladığın cıvatayla 22 ürün. Standart, nadir, altın ve efsane kademeleri, seviye kilidi ve
  alım sınırı var; efsane ürünler parayla değil, başarıyla açılır. Gerçek para yoktur. İki kişide güçler iki arabaya birden işler.

## Kontroller

| Eylem | İki kişi | Tek kişi |
|---|---|---|
| Sür | 1. oyuncu W A S D, 2. oyuncu yön tuşları | W A S D ya da yön tuşları |
| Yardımcıyı frene al (çapa) | | Boşluk |
| Araba değiştir | | Tab |
| Bölümü baştan | R | R |
| Duraklat | Esc | Esc |

A ve D arabayı kendi yönüne göre sola ve sağa çevirir. Menüler fareyle de kullanılır.

Oyun kolu: çubukla sür, A yardımcıyı frene al ya da seç, Y araba değiştir, Start duraklat, Back baştan. İki kişide iki kol ya da tek kolun iki çubuğu (gerçek kolla denenmedi).

## Yerelde çalıştırma

Godot 4.7 ile proje klasörünü aç ve çalıştır. Mantık testleri:

```
godot --headless --path . -s res://testler/calistir.gd
```

## Yapı

- `mantik/`: kurallar (halat, çukur, kasa, plaka), bölüm verisi, yardımcı sürücü; görünümden bağımsız
- `gorunum/`: çizim, kamera, arayüz, ses
- `ana.gd`: girdi, döngü, kayıt
- `testler/`: mantık doğrulamaları, bölümleri botla oynatma, oyuncu profilleri
- `DURUM.md`: durum

## Bilinen eksikler

Prototip. On beş bölüm var, halat duvara sarılmıyor, çevrimiçi yok.
Gerçek iki oyuncuyla denenmedi. Telefonda ekran tuşları var; yalnız telefon benzetiminde denendi.

## Sürüm

- `v0.10.6`: bitirdiğin bölüm artık boşa gitmez, bitişten hemen sonra R tuşuna basınca ya da duraklatıp çıkınca önce sonuç yazılır ve gösterilir, Gece Mesaisi için de geçerli. Fazla mesai fişi yalnız yıldız kazandırınca harcanır. İngilizcede Türkçe kalan cıvata uyarıları çevrildi.
- `v0.10.3`: ekranın dışındaki bitişi kenarda bir ok gösterir; duvarlar zeminden ayrı, çelik mavisi. İlk bölüm hangi tuşun gaz, hangisinin direksiyon olduğunu yazar. Burnu duvara dayanan araç gazla ve direksiyonla yerinde döner, oyun nasıl çıkılacağını söyler.
- `v0.10.4`: telefonda bitiş oku ekran tuşlarının altında kalmaz, önlerine gelir. Alttaki açıklama satırları büyüdü ve koyu bir şeride alındı.
- `v0.10.5`: telefonda geri tuşuyla durdurunca menüye ilk dokunuş kaybolmaz.
- `v0.10.2`: Gece Mesaisi'nde hiç robot biçmeden beklemek artık cıvata ve puan vermez. Tek kişide halat kopunca "Sen çektin" yazar.
- `v0.10.1`: telefonda ipucu şeridi düğmelerin altında kalmaz, ses ve geri tuşu ekran düğmelerini kaldırmaz, kaynaklar penceresi dokununca açık kalır. Android uygulaması hazırlandı.
- `v0.10.0`: market açıldı: cıvatayla alınan 22 ürün; standart, nadir, altın ve efsane kademeleri, seviye kilidi ve alım sınırı var. Yedek halat, emniyet kancası, çivili lastik, tavan ördeği, ışıklı halat. Altın kaplama 15 bölümü bitirince, Renkli duman 8. dalgaya ulaşınca parasız açılır.
- `v0.8.0`: kısa ara sahneler: paydosta kalan iki çekici, buz tutan yarı, ilk Gece Mesaisi, son bayrak ve sönen lambalar. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.
- `v0.9.0`: gerçek ses kayıtları: iki aracın kendi motoru, gerilen ve kopan halat, metal çarpışma, hidrolik kapı, kırılan lamba ve ezilen robotlar.
- `v0.7.0`: yeni görünüm: dokulu beton ve moloz, derin çukurlar, yumuşak gölgeler, kabartmalı çekiciler ve gece mesaisinde gerçek lamba ışığı. Telefon ve tablette belirgin biçimde daha akıcı.
- `v0.6.0`: dokulu sandıklar; şantiyenin kenarında variller, kum torbaları ve barikatlar. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.
- `v0.5.3`: tablette akıcılık: saha tek çizimde toplanıyor. Duraklatınca düğmeler süreyi örtmez. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.
- `v0.5.2`: duraklatma düğmesi halat göstergesinin üstünden alındı; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- `v0.5.1`: itch.io tam ekran düğmesi sağ alttaki ses ve paylaş düğmelerini örtmüyor.
- `v0.5.0`: altı yeni bölüm (toplam 15): kaygan buz, halatı kesen yanıp sönen ışın ve bunların birleşimleri. Oyun kolu desteği (iki kol ya da tek kolun iki çubuğu).
- `v0.4.0`: İngilizce arayüz (menüdeki düğme), genel ses seviyesi ve oyun sonunda skor paylaşma.
- `v0.3.0`: telefon ve tablette ekran tuşları (yön çubuğu, düğmeler, duraklatma).
- `v0.2.0`: Gece Mesaisi kipi (halatla robot biçme, dalgalar, rekor).
- `v0.2.1`: müzik ve müzik ayarı.
- `v0.1.0`: ilk sürüm. Dokuz bölüm, aynı klavyede iki kişi, yardımcılı tek kişi.

## Lisans

Kod MIT. Bkz. [LICENSE](LICENSE).

Müzik: "Three Red Hearts - Out of Time", Abstraction (Tallbeard Studios), [FREE Music Loop Bundle](https://tallbeard.itch.io/music-loop-bundle), CC0. Ayrıntı: `muzik/KAYNAK.txt`.

Şantiye kenarındaki malzemeler: Kenney, [Top-down Tanks Redux](https://kenney-assets.itch.io/top-down-tanks-redux), CC0. Ayrıntı: `doku/KAYNAK.txt`.

Sesler (ayrıntı `ses/KAYNAK.txt`): halat gıcırtısı The Soundrack, [Archery Sound Pack](https://thesoundrack.itch.io/archery-sound-pack), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); ikinci motor Work With Sounds / Museum of Municipal Engineering, [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:WWS_TractorUrsusC342engine.ogg), CC BY 4.0; birinci motor Nox Sound, [Essentials Series](https://nox-sound-design.itch.io/essentials-series-sfx-nox-sound), CC0; kapı, kol, dolgu Ci, [400 Sounds Pack](https://ci.itch.io/400-sounds-pack), CC0; metal ve cam Anthousai, newagesoup, Freesound, CC0. Kayıtlar kesildi ve seviyeleri eşitlendi.
