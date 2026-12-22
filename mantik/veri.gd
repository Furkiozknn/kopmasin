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
