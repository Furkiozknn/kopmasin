# Kopmasın!: rekabet incelemesi (18.12.2026)

**Kaynaklar:**
- Alt ajan 10 rakibe baktı. Bunlardan ikisi tarayıcıda tuş tuş oynandı: Tether ve Twisted Together. İkisi de kabaca, tek kişinin iki karakteri sürmesiyle; ilk 2-3 dakika.
- Steam Topluluk'ta en yararlı yorumlar ve basın özetleri okundu. Örneklem küçük; olumsuz yorumlar zayıf temsil ediliyor.
- Poki ve CrazyGames'te uygun oyun yok. itch'in etiket sayfaları açılmadı.
- Hesap açma, indirme, yorum yazma yapılmadı.

## Rakipler

| Oyun | Biçim | Bağ | Ceza | Ortak oyun | Not |
|---|---|---|---|---|---|
| Chained Together | Steam 3 $ | zincir, dikey tırmanış | düşen aşağı iner | 1-4, çevrimiçi | en çok oylanan istek: düşüşte suçluyu gösteren tekrar (~5.200 yararlı) |
| Heave Ho | Steam 10 $ | el ele sallanma | bölüm baştan | yerel | tek kişide "yavaş bulmaca"; içerik az şikâyeti |
| BFF or Die | Steam 4,5 $ | bağlı uzaylılar | bölüm baştan (doğrulanmadı) | 1-4 yerel | 30 bölüm + sonsuz mod |
| Totally Reliable Delivery Service | Steam | ragdoll ve araç | görev başarısız | çevrimiçi | kaos övülüyor; hata ve kamera kaynaklı ölüm şikâyeti |
| Pico Park | Steam 3 $ | yok, birlikte kapıya | biri ölürse bölüm baştan | 2-8 yerel | 48 bölüm; adil ölüm şakaya dönüşüyor |
| Micro Machines | kaldırıldı | yok | elenme | yerel 12 | üstten minyatür araç ölçeği |
| Tether | itch, tarayıcı | ip, tek tuş | oyun biter | aynı klavye | 10 sn içinde skor; ip gevşekken görünmüyor |
| Twisted Together | itch, tarayıcı | sihirli ip | ikisi birden düşer | aynı klavye | 2 dk içinde ödül yok; kamera ikinciyi göstermedi |
| Rope for Two | itch, tarayıcı | zincir | R ile yeniden | 1-2 yerel | piksel bulmaca |
| Tangled Together | itch, indirme | 3B halat | doğrulanmadı | aynı klavye | 5+ tuşlu kontrol |

**Boşluk:** halatla bağlı iki arabanın üstten görünümle tarayıcıda oynandığı bir oyun bulunamadı.

## Oyuncular ne diyor

- **Övülen:** arkadaşla kahkaha ve birbirini suçlamak. Ölüm adil olunca dostluk şakasına dönüşüyor (Pico Park, Chained Together).
- **Şikâyetler:**
  - **Öngörülemeyen halat fiziği:** zincire "wonky" deniyor (düşük güvenli kaynak).
  - **Kamera:** karakterlerden biri kadraj dışında kalıyor.
  - **Kendi hatası olmayan ölüm:** hata ya da kamera yüzünden ölmek (TRDS).
  - **İçerik:** bölüm sayısı az.
  - **Tek kişi:** tek başına oynanınca sıkıcı.
- **İstenen:** kimin hatası olduğunu gösteren tekrar, daha çok bölüm, sonsuz mod.

## Tasarıma yansıyanlar

1. **İlk 10 saniyede ödül:** ilk bölümde ilk cıvata 5 saniyede alınır. Ekranda tek satırlık ipucu var.
2. **Kamera ikisini ve halatı hep gösterir.** Ortalanır ve gerekince uzaklaşır; halat ekran dışına taşamaz, çünkü en çok ~260 px uzar.
3. **Gerilim görünür:** halat gevşekken sarkık eğri, gerilince düz ve kalın çizilir. Renk sarıdan kırmızıya döner; kopmaya yakın titrer ve gıcırdar. Ekranda gerilim çubuğu da var.
4. **Suçlu etiketi:** halat koptuğunda, karşı yöne gaz veren arabanın üstünde "Ben çektim!" yazar; bölüm sonunda kim kaç kez kopardı görünür. Şakaya dönüşen ceza.
5. **Ceza sert değil:** bölüm içinde sık kontrol noktası var, kopunca ya da düşünce 1 saniyede son noktadan devam.
6. **Öngörülebilir halat:** sönümlü yay, sabit boy, uç durum testleri. Kopma kuralı açık: belirli uzamanın üstünde 0,45 sn kalırsa kopar.
7. **Kontrol:** yalnız yön tuşları. 1. oyuncu WASD, 2. oyuncu oklar; fren için tek tuş.
8. **Tek kişi:** ikinci arabayı takipçi sürer (izini izler, halatı gevşek tutar). Boşluk tuşu takipçiyi "çapa" yapar: sarkan arabayı tutar. Tab ile arabalar arasında geçiş yapılır.
9. **Kısa bölümler:** her biri 1-2 dakika. Her bölümün yıldızları var (bitiş, süre, cıvatalar).
10. **Halat yalnız çekmez:** sarkan arkadaşı tutar, kasa sürükler, kasayı çukura itip köprü yapar, plakaya kasa taşınıp kapı açılır.

## Farkımız

Bu türde birebir rakip yok: üstten görünüm, iki küçük çekici, halatla iş birliği, tarayıcıda, aynı klavyede. Görünüm de rakiplerden ayrılıyor: piksel ya da 3B ragdoll değil, kalın konturlu, düz renkli oyuncak-şantiye çizimi.
