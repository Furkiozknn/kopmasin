# _ortak/yedekle.ps1 ile ayni is: oyun klasorunu (.godot haric) tarih damgali zip olarak
# oyunlar/_yedek altina yazar, zip'i acip dosya sayisini dogrular. (.ps1 bu makinede
# yurutme ilkesi yuzunden calismadigi icin Python surumu.)
#   python yedekle.py <etiket>
import os, re, sys, time, zipfile
kaynak = os.path.dirname(os.path.abspath(__file__))
oyun = os.path.basename(kaynak)
etiket = re.sub(r'[^A-Za-z0-9\-]', '-', sys.argv[1] if len(sys.argv) > 1 else 'surum')
yedek = os.path.join(os.path.dirname(kaynak), '_yedek')
os.makedirs(yedek, exist_ok=True)
hedef = os.path.join(yedek, '%s_%s_%s.zip' % (oyun, time.strftime('%Y%m%d-%H%M%S'), etiket))
dosyalar = []
for kok, klasorler, adlar in os.walk(kaynak):
    klasorler[:] = [k for k in klasorler if k != '.godot']
    for ad in adlar:
        dosyalar.append(os.path.join(kok, ad))
if not dosyalar:
    print('HATA yedeklenecek dosya yok'); sys.exit(1)
atlanan = []
with zipfile.ZipFile(hedef, 'w', zipfile.ZIP_DEFLATED) as z:
    for d in dosyalar:
        goreli = os.path.relpath(d, kaynak).replace('\\', '/')
        try:
            z.write(d, goreli)
        except OSError:
            atlanan.append(goreli)
with zipfile.ZipFile(hedef) as z:
    girdi = len(z.namelist())
    bozuk = z.testzip()
if girdi != len(dosyalar) - len(atlanan) or girdi == 0 or bozuk:
    print('HATA dogrulama tutmadi: zipte %d, beklenen %d -> %s' % (girdi, len(dosyalar) - len(atlanan), hedef)); sys.exit(1)
print('YEDEKLENDI ' + hedef)
print('dosya=%d boyutKB=%d atlanan=%d' % (girdi, round(os.path.getsize(hedef) / 1024), len(atlanan)))
if atlanan:
    print('ATLANANLAR: ' + ', '.join(atlanan)); sys.exit(2)
