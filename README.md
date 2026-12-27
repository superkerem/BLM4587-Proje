# AÜ Hub — Kampüs Portalı

BLM4587 IOS İle Mobil Uygulama Geliştirme I Dönem Projesi: Ankara Üniversitesi Kampüs Portalı (AÜ Hub)

Öğrencilerin kampüs hizmetlerine tek uygulamadan ulaştığı mobil portal: duyurular, kampüs haritası ve derslik bulucu,
ders programı ve sınav takvimi, kütüphane masa rezervasyonu, yemekhane menüsü ve kantin, etkinlikler, kayıp eşya
panosu ve EGO ring seferleri. Yöneticiler aynı uygulamadan duyuru, etkinlik, sınav, ders, masa, menü ve kantin
içeriğini yönetir.

**Hızlı başlangıç:** PostgreSQL'i kur → [API'yi kur ve başlat](#web-api-kurulumu) → [mobil uygulamayı çalıştır](#mobil-uygulama-kurulumu).
Gerçek telefonda denemek için [release APK](#release-apk) oluşturulur ve API adresi uygulamadaki
**Sunucu Ayarı** ekranından girilir.

---

## Proje Yapısı

```
BLM4587-Proje/
├── api/       → ASP.NET Core Web API (.NET 10)
├── api.Tests/ → API entegrasyon testleri (xUnit)
└── mobile/    → Flutter Mobil Uygulaması (Dart)
```

---

## Web API Kurulumu

### Gereksinimler
- [.NET 10 SDK](https://dotnet.microsoft.com/download)
- [PostgreSQL 15+](https://www.postgresql.org/download/)
- [dotnet-ef CLI aracı](https://learn.microsoft.com/en-us/ef/core/cli/dotnet)

### 1. dotnet-ef Aracını Yükle (Yalnızca İlk Kurulumda)
```bash
dotnet tool install --global dotnet-ef
```

### 2. Gizli Bilgileri User Secrets ile Ayarla (Yalnızca İlk Kurulumda)

Veritabanı şifresi, JWT gizli anahtarı ve yönetici şifresi **depoya konmaz**. `dotnet user-secrets` bu bilgileri bilgisayarındaki kullanıcı klasörüne kaydeder; `appsettings.json` dosyasını düzenlemene gerek yoktur.

`api/` klasörünün içindeyken:

```bash
# PostgreSQL bağlantı dizesi
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Host=localhost;Port=5432;Database=KampusPortaliMobilDb;Username=postgres;Password=SENIN_SIFREN"

# JWT imzalama anahtarı (en az 32 karakter, rastgele bir metin)
dotnet user-secrets set "Jwt:Anahtar" "$(openssl rand -base64 48)"

# İlk yönetici hesabı (uygulama açılışta bu hesap yoksa oluşturur ve Yonetici rolüne ekler)
dotnet user-secrets set "YoneticiHesabi:Email" "yonetici@ankara.edu.tr"
dotnet user-secrets set "YoneticiHesabi:Sifre" "GucluSifre123"
```

> Windows'ta `openssl` yoksa `Jwt:Anahtar` için en az 32 karakterlik herhangi bir rastgele metin yazabilirsin.
> Ayarları görmek için: `dotnet user-secrets list`

### 3. Veritabanını Oluştur

```bash
cd api
dotnet ef database update
```

> 2. haftada `Kullanicilar` tablosu ASP.NET Core Identity'ye taşındı ve `Roller`, `KullaniciRolleri`
> tabloları eklendi (`IdentityKurulumu` migration'ı). Model değiştirirsen yeni migration için:
> `dotnet ef migrations add MigrationAdi`
>
> `dotnet ef` komutları `Program.cs`'i çalıştırdığı için önce 2. adımdaki `Jwt:Anahtar` ayarlanmış olmalıdır.
>
> 3. haftada kampüs binaları, derslikler ve ders programı eklendi (`KampusHaritasi` migration'ı). Bu tablolar boşsa
> API ilk açılışta `api/Data/Tohum/` klasöründeki JSON dosyalarından otomatik olarak doldurulur.
>
> 4. haftada kütüphane rezervasyon tablosu eklendi (`KutuphaneRezervasyonu` migration'ı). Kütüphane masaları tablo boşsa
> API açılışında örnek veriyle (2 kat, 32 masa) oluşturulur.

### 4. API'yi Başlat

```bash
cd api
dotnet run
```

API varsayılan olarak `http://localhost:5135` adresinde çalışır (`Properties/launchSettings.json`).

- **Swagger arayüzü:** `http://localhost:5135/swagger` (yalnızca Development ortamında açılır). Önce
  `POST /api/hesap/giris` ile token alınır, sağ üstteki **Authorize** düğmesine token yapıştırılır, sonra korumalı
  uç noktalar denenir.
- OpenAPI belgesi: `http://localhost:5135/openapi/v1.json`. Uç noktaları denemek için `api/api.http` dosyası da kullanılabilir.
- API'nin ayakta olduğunu görmek için: `GET http://localhost:5135/api/durum` (giriş gerekmez).

> **Telefondan bağlanmak için** API'yi bütün ağ arayüzlerinde dinleyecek şekilde başlat:
> `dotnet run --urls http://0.0.0.0:5135`. Windows Güvenlik Duvarı soru sorarsa "Özel ağlar" için izin ver.
> Telefon ve bilgisayar aynı Wi-Fi ağında olmalıdır. Bilgisayarın IP adresi `ipconfig` komutunda
> "IPv4 Address" satırındadır.

### Tüm Uç Noktalar

Uygulamadaki her uç nokta Swagger'da listelenir (toplam 67). Ayrıntılı açıklamalar aşağıdaki haftalık bölümlerdedir.
`{id}` yerine kaydın numarası yazılır. **Yetki** sütunu: *Herkes* giriş gerektirmez, *Giriş* geçerli bir token ister,
*Yönetici* `Yonetici` rolü ister (öğrenci 403 alır).

| Modül | Uç noktalar | Yetki |
|---|---|---|
| Durum | `GET /api/durum` | Herkes |
| Hesap | `POST /api/hesap/kayit`, `POST /api/hesap/giris` (deneme sınırlı) | Herkes |
| Hesap | `GET /api/hesap/ben` | Giriş |
| Kullanıcı yönetimi | `GET /api/yonetim/kullanicilar`, `PUT /api/yonetim/kullanicilar/{id}/rol` | Yönetici |
| Duyurular | `GET /api/duyurular`, `GET /api/duyurular/{id}` | Giriş |
| Duyurular | `POST /api/duyurular`, `PUT /api/duyurular/{id}`, `DELETE /api/duyurular/{id}` | Yönetici |
| Kampüs haritası | `GET /api/mekanlar`, `GET /api/mekanlar/{id}` | Giriş |
| Ders programı | `GET /api/ders-programi`, `GET /api/derslerim`, `PUT /api/derslerim` | Giriş |
| Ders yönetimi | `GET/POST /api/yonetim/dersler`, `GET/PUT/DELETE /api/yonetim/dersler/{id}`, `GET /api/yonetim/dersler/secenekler` | Yönetici |
| Sınavlar | `GET /api/sinavlar?dersKodlari=` | Giriş |
| Sınav yönetimi | `GET/POST /api/yonetim/sinavlar`, `GET/PUT/DELETE /api/yonetim/sinavlar/{id}` | Yönetici |
| Kütüphane | `GET /api/kutuphane/doluluk`, `GET /api/kutuphane/masalar`, `GET /api/kutuphane/rezervasyonlarim`, `POST /api/kutuphane/rezervasyonlar`, `DELETE /api/kutuphane/rezervasyonlar/{id}`, `POST /api/kutuphane/rezervasyonlar/{id}/bosalt` | Giriş (iptal ve boşaltma yalnız sahibi) |
| Masa yönetimi | `GET/POST /api/yonetim/kutuphane-masalari`, `GET/PUT /api/yonetim/kutuphane-masalari/{id}`, `PUT /api/yonetim/kutuphane-masalari/{id}/durum` | Yönetici |
| Yemekhane ve kantin | `GET /api/yemekhane/menu`, `GET /api/yemekhane/haftalik`, `GET /api/yemekhane/kantinler`, `GET /api/yemekhane/kantinler/{id}`, `GET /api/yemekhane/binalar` | Giriş |
| Menü yönetimi | `POST /api/yonetim/yemek-menuleri/onizleme`, `GET/POST/DELETE /api/yonetim/yemek-menuleri` | Yönetici |
| Kantin yönetimi | `POST /api/yonetim/kantin-urunleri`, `GET/PUT/DELETE /api/yonetim/kantin-urunleri/{id}`, `POST /api/yonetim/kantin-urunleri/{id}/durum` | Yönetici |
| Etkinlikler | `GET /api/etkinlikler?yaklasan=&topluluk=`, `GET /api/etkinlikler/{id}`, `GET /api/etkinlikler/topluluklar` | Giriş |
| Etkinlik yönetimi | `POST /api/yonetim/etkinlikler`, `PUT/DELETE /api/yonetim/etkinlikler/{id}` | Yönetici |
| Kayıp eşya | `GET/POST /api/kayip-esyalar`, `GET /api/kayip-esyalar/{id}` | Giriş |
| Kayıp eşya | `PUT/DELETE /api/kayip-esyalar/{id}` | İlanın sahibi ya da Yönetici |
| Ring seferleri | `GET /api/ring/hatlar`, `GET /api/ring/hatlar/{id}/seferler?gun=`, `GET /api/ring/duraklar/{id}/siradaki` | Giriş |

Bütün hatalar aynı biçimde döner: `{ "mesaj": "...", "hatalar": { "alan": ["..."] } }`.

### Kimlik Doğrulama ve Roller (2. Hafta)

- **ASP.NET Core Identity** kullanılır. `Kullanici` sınıfı `IdentityUser<int>`'ten türer; e-posta, kullanıcı adı ve şifre hash'i Identity'den gelir.
- Giriş **JWT** ile yapılır: giriş/kayıt başarılı olunca API bir token döner, mobil uygulama sonraki isteklerde `Authorization: Bearer <token>` başlığını gönderir.
- Roller: `Yonetici` ve `Kullanici`. Kayıt olan herkes `Kullanici` rolüne eklenir; yönetici hesabı User Secrets'tan okunarak oluşturulur.
- Şifre en az 8 karakter, en az bir rakam ve bir küçük harf içermelidir. Aynı e-posta ile ikinci kayıt yapılamaz. 5 hatalı girişte hesap 5 dakika kilitlenir.
- Gelen veriler **Data Annotations** ile doğrulanır; hatalı istekte API `400` ve `{ "mesaj": ..., "hatalar": { "alan": [...] } }` döner.

| Uç nokta | Yetki | Açıklama |
|---|---|---|
| `POST /api/hesap/kayit` | Herkes | Kayıt olur, token döner |
| `POST /api/hesap/giris` | Herkes | Öğrenci no veya e-posta + şifre ile giriş, token döner |
| `GET /api/hesap/ben` | Giriş yapmış | Token sahibinin bilgileri ve rolleri |
| `GET /api/yonetim/kullanicilar` | Yalnızca `Yonetici` | Tüm kullanıcılar ve rolleri |
| `GET /api/duyurular` | Giriş yapmış | Duyurular (önemliler üstte, yeniden eskiye) |
| `GET /api/duyurular/{id}` | Giriş yapmış | Tek duyuru |
| `POST /api/duyurular` | Yalnızca `Yonetici` | Duyuru ekler (yazar ve tarih API'de atanır) |
| `PUT /api/duyurular/{id}` | Yalnızca `Yonetici` | Duyuru günceller |
| `DELETE /api/duyurular/{id}` | Yalnızca `Yonetici` | Duyuru siler |

Giriş yapmadan korumalı uç noktaya gelen istek `401`, rolü yetmeyen istek `403` alır.

### Kampüs Haritası ve Derslik Bulucu (3. Hafta)

| Uç nokta | Yetki | Açıklama |
|---|---|---|
| `GET /api/mekanlar` | Giriş yapmış | Kampüs binaları: ad, tür, konum, GeoJSON geometri ve derslikleri |
| `GET /api/mekanlar/{id}` | Giriş yapmış | Tek bina |
| `GET /api/ders-programi` | Giriş yapmış | Tüm derslikler ve ders oturumları |
| `GET /api/derslerim` | Giriş yapmış | Kullanıcının seçtiği ders kodları |
| `PUT /api/derslerim` | Giriş yapmış | Seçilen dersleri kaydeder (`{ "kodlar": [...] }`) |

### Kütüphane Masa Rezervasyonu (4. Hafta)

| Uç nokta | Yetki | Açıklama |
|---|---|---|
| `GET /api/kutuphane/doluluk` | Giriş yapmış | Anlık doluluk oranı, katlara göre dolu masa sayısı |
| `GET /api/kutuphane/masalar?tarih=&baslangic=&sure=` | Giriş yapmış | Seçilen saat aralığında masaların müsaitlik durumu |
| `GET /api/kutuphane/rezervasyonlarim` | Giriş yapmış | Kullanıcının bugünkü ve ileri tarihli rezervasyonları |
| `POST /api/kutuphane/rezervasyonlar` | Giriş yapmış | Masa ayırır (`masaId`, `tarih`, `baslangic`, `sureDakika`) |
| `DELETE /api/kutuphane/rezervasyonlar/{id}` | Rezervasyon sahibi | Başlamamış rezervasyonu iptal eder |
| `POST /api/kutuphane/rezervasyonlar/{id}/bosalt` | Rezervasyon sahibi | Devam eden rezervasyonun masasını erken boşaltır |

Kurallar (`api/Services/KutuphaneKurallari.cs`): kütüphane 08:00–22:00 açık, saatler 30 dakikalık adımlarla seçilir,
bir rezervasyon 30 dakika ile 3 saat arasıdır, bir kişinin bir gündeki rezervasyonlarının toplamı en fazla 5 saattir,
en fazla 7 gün sonrası için rezervasyon yapılabilir. Aynı masaya çakışan saatte ve aynı kişiye aynı anda iki rezervasyon
yapılamaz; kontrol ve kayıt tek bir Serializable transaction içinde yapılır. Zamanlar veritabanında UTC saklanır,
kurallar Türkiye saatine göre uygulanır.

### Sınav Yerleri ve Sınav Takvimi (5. Hafta)

| Uç nokta | Yetki | Açıklama |
|---|---|---|
| `GET /api/sinavlar?dersKodlari=BLM2039,BLM4581` | Giriş yapmış | Seçilen derslerin sınavları; aynı sınavın derslikleri tek kayıtta, önce yaklaşanlar sonra geçmişler |
| `GET /api/yonetim/sinavlar` | Yalnızca `Yonetici` | Tüm sınavlar, yaklaşan ve geçmiş olarak ayrı |
| `GET /api/yonetim/sinavlar/{id}` | Yalnızca `Yonetici` | Tek sınav ve seçili derslikleri |
| `POST /api/yonetim/sinavlar` | Yalnızca `Yonetici` | Sınav ekler; her derslik için bir kayıt açılır |
| `PUT /api/yonetim/sinavlar/{id}` | Yalnızca `Yonetici` | Sınavın eski kayıtlarını silip yenilerini oluşturur |
| `DELETE /api/yonetim/sinavlar/{id}` | Yalnızca `Yonetici` | Sınavı tüm derslik kayıtlarıyla siler |

Aynı ders kodu, tür, tarih, başlangıç ve bitiş saatine sahip kayıtlar tek sınav sayılır. Ders kodunun ders programında,
dersliklerin veritabanında bulunması ve bitiş saatinin başlangıçtan sonra olması kontrol edilir. Derslikler ve dersler
her açılışta `Data/Tohum/ders_programi.json` dosyasıyla eşitlenir; 16–21 Kasım vize programı
(`Data/Tohum/sinav_programi.json`) sınav tablosu boşsa bir kez eklenir.

### Yemekhane ve Kantin (6. Hafta)

| Uç nokta | Yetki | Açıklama |
|---|---|---|
| `GET /api/yemekhane/menu?tarih=2026-12-01&ogun=Ogle` | Giriş yapmış | Günün öğle ya da akşam menüsü |
| `GET /api/yemekhane/haftalik?tarih=2026-12-01&ogun=Aksam` | Giriş yapmış | Haftalık menü; öğle 5 gün, akşam 7 gün |
| `GET /api/yemekhane/kantinler` | Giriş yapmış | Kantinler ve kategorilere göre ürünleri |
| `GET /api/yemekhane/binalar` | Giriş yapmış | Yemekhane binası (haritada göstermek için) |
| `POST /api/yonetim/yemek-menuleri/onizleme` | Yalnızca `Yonetici` | SKS'nin aylık menü Excel dosyasını (.xlsx) okuyup önizleme döndürür, kaydetmez |
| `POST /api/yonetim/yemek-menuleri` | Yalnızca `Yonetici` | Seçilen günleri kaydeder; aynı tarih ve öğün varsa günceller |
| `GET /api/yonetim/yemek-menuleri` | Yalnızca `Yonetici` | Yüklü menülerin ay ve öğün bazında özeti |
| `DELETE /api/yonetim/yemek-menuleri?yil=2026&ay=12&ogun=Ogle` | Yalnızca `Yonetici` | Bir ayın öğle ya da akşam menüsünü siler |
| `GET /api/yonetim/kantin-urunleri/{id}` | Yalnızca `Yonetici` | Tek ürün |
| `POST /api/yonetim/kantin-urunleri` | Yalnızca `Yonetici` | Ürün ekler |
| `PUT /api/yonetim/kantin-urunleri/{id}` | Yalnızca `Yonetici` | Ürünü günceller |
| `POST /api/yonetim/kantin-urunleri/{id}/durum` | Yalnızca `Yonetici` | Satışta / Tükendi geçişi |
| `DELETE /api/yonetim/kantin-urunleri/{id}` | Yalnızca `Yonetici` | Ürünü siler |

Menü Excel dosyası ClosedXML ile okunur: A sütunu tarih, B çorba, C ana yemek, D yan yemek, E tatlı, F toplam kalori.
Tarih olmayan satırlar atlanır. Öğle dosyasındaki "(160 kkal)" ekleri yemeğin kalorisi olarak alınıp addan temizlenir,
adlar Türkçe kurallarla düzeltilir. Çorbası ya da ana yemeği boş, 80 karakteri aşan ya da tarihi tekrar eden satırlar
hatalıdır; dosyanın ayı dışında kalan tarihler uyarıyla işaretsiz gelir. Menü ve kantin verisi hazır olarak eklenmez,
yönetici uygulamadan girer.

### Ders Programı ve Kütüphane Masası Yönetimi (8. Hafta)

| Uç nokta | Yetki | Açıklama |
|---|---|---|
| `GET /api/yonetim/dersler?gun=1&derslikId=1` | Yalnızca `Yonetici` | Dersler; gün ve derslik filtresi isteğe bağlı |
| `GET /api/yonetim/dersler/{id}` | Yalnızca `Yonetici` | Tek ders |
| `GET /api/yonetim/dersler/secenekler` | Yalnızca `Yonetici` | Ders formu için derslik, akademisyen ve grup listeleri |
| `POST /api/yonetim/dersler` | Yalnızca `Yonetici` | Ders ekler |
| `PUT /api/yonetim/dersler/{id}` | Yalnızca `Yonetici` | Dersi günceller |
| `DELETE /api/yonetim/dersler/{id}` | Yalnızca `Yonetici` | Dersi siler |
| `GET /api/yonetim/kutuphane-masalari` | Yalnızca `Yonetici` | Kapalılar dahil bütün masalar |
| `GET /api/yonetim/kutuphane-masalari/{id}` | Yalnızca `Yonetici` | Tek masa |
| `POST /api/yonetim/kutuphane-masalari` | Yalnızca `Yonetici` | Masa ekler |
| `PUT /api/yonetim/kutuphane-masalari/{id}` | Yalnızca `Yonetici` | Masa no, kat, kapasite, priz ve kullanım durumunu günceller |
| `PUT /api/yonetim/kutuphane-masalari/{id}/durum` | Yalnızca `Yonetici` | Masayı kapatır ya da açar; kapatılan masadaki ileri tarihli rezervasyon sayısını döndürür |

Ders kaydedilmeden önce aynı gün, saatleri üst üste binen ve aynı derslikte ya da aynı akademisyende başka ders olup
olmadığı kontrol edilir; varsa 400 ve çakışan ders döner (düzenlenen ders kendisiyle karşılaştırılmaz). Masa numarası
benzersizdir. Masalar silinmez, kapatılır; kapalı masalar öğrencinin masa listesinde ve dolulukta görünmez.

### Ring Seferleri ve Testler (9. Hafta)

Ring hatları üç tabloda tutulur: `RingHatlari` (hat adı, renk, açıklama), `RingHattiDuraklari` (hattın hangi duraktan
kaçıncı sırada ve ilk kalkıştan kaç dakika sonra geçtiği) ve `RingSeferleri` (ilk duraktan kalkış saati; hafta içi,
cumartesi ya da pazar). Duraklar haritadaki `RingDuragi` türündeki mekanlardır; durak adı "Ad (EGO durak no)"
biçimindedir. API açılışta `api/Data/Tohum/ring_seferleri.json` dosyasından Gölbaşı yerleşkesinden geçen EGO
hatlarını ekler: 260 durak, 18 hat, 1071 hat-durak kaydı ve 764 sefer. Kalkış saatleri EGO hareket saatlerinden
alınmıştır, ara durak saatleri yol mesafesine göre tahminidir. `EgoHatlari` migration'ı eski örnek ring verisini
(2 hat, 78 sefer, 6 durak) siler, böylece EGO verisi mevcut veritabanlarına da girer.

Ring uç noktaları (giriş gerekir):

| Uç nokta | Açıklama |
|---|---|
| `GET /api/ring/hatlar` | Hatlar, sıralı durakları ve günlere göre kalkış saatleri |
| `GET /api/ring/hatlar/{id}/seferler?gun=hafta-ici\|cumartesi\|pazar` | Seferler ve her durağa varış saatleri (gün verilmezse bugün) |
| `GET /api/ring/duraklar/{id}/siradaki` | Duraktan geçen her hat için sıradaki otobüs ve kalan dakika |

Geçersiz gün 400, bilinmeyen hat ya da durak 404 döner. Saatler Türkiye saatiyle `SS:dd` biçimindedir.

Mobil uygulamada Ring Seferleri ekranı kampüsten sıradaki otobüsleri, hat numarasına göre gruplanmış hatları, seçili
hattın duraklarını ve güzergahını gösterir. Güzergah çizgileri `mobile/assets/data/hat-guzergahlari.txt` dosyasından
okunur. Kampüsteki 12 ring durağı Kampüs Haritası'nda otobüs ikonuyla görünür.

#### Ekran boyutu testleri

Aşağıdaki tablolar henüz doldurulmadı; yalnızca emülatörde gerçekten çalıştırılıp görülen sonuçlar yazılacak.

Nasıl test edilir:

1. Android Studio'da Device Manager'dan Pixel 4a, Pixel 7 Pro ve Pixel Tablet emülatörlerini oluştur.
2. API'yi başlat, `mobile` klasöründe `flutter run -d <emülatör>` ile uygulamayı aç.
3. Her cihazda şu ekranları dikey ve yatay olarak aç: harita, derslik bulucu, ders seçimi, kütüphane,
   rezervasyonlarım, etkinlikler, ring, ders/masa yönetimi, yemek menüsü/kantin yönetimi.
4. Sarı-siyah taşma şeridi, sığmayan buton ve kesilen yazı olup olmadığına bak.
5. Yatay harita ekranında bilgi kartının yanda açıldığını; tablette ve yatayda ring ekranında liste ile haritanın
   yan yana durduğunu kontrol et.
6. Sonucu ilgili cihazın tablosuna yaz.

Pixel 4a

| Ekran | Sorun | Düzeltildi mi |
|---|---|---|
| | | |

Pixel 7 Pro

| Ekran | Sorun | Düzeltildi mi |
|---|---|---|
| | | |

Pixel Tablet

| Ekran | Sorun | Düzeltildi mi |
|---|---|---|
| | | |

API testleri gerçek PostgreSQL üzerinde, ayrı bir test veritabanında çalışır. Bağlantı bilgisi API'nin User
Secrets'ından okunur ve veritabanı adının sonuna `_Test` eklenir (ör. `KampusPortaliMobilDb_Test`); her çalıştırmada
bu veritabanı silinip yeniden kurulur, asıl veritabanına dokunulmaz.

```bash
dotnet test api.Tests
```

Testler giriş/kayıt, token olmadan 401, öğrencinin yönetim uç noktalarında 403, kayıp eşya ekleme/düzenleme/silme
yetkisi, rol değiştirme ve ring örnek verisini kontrol eder. Mobil uygulamanın testleri `mobile` klasöründe
`flutter test` ile çalışır (form doğrulamaları, giriş/kayıt ekranı ve modellerin JSON'dan okunması).

### Giriş Deneme Sınırı ve Teslim Hazırlığı (10. Hafta)

**Deneme sınırı (rate limiting):** `POST /api/hesap/giris` ve `POST /api/hesap/kayit` uç noktalarına aynı IP
adresinden 60 saniyede en fazla 10 istek kabul edilir. Sınır aşılınca API `429 Too Many Requests`, `Retry-After`
başlığı ve `{ "mesaj": "Çok fazla deneme yapıldı. Lütfen 60 saniye sonra tekrar deneyin." }` döner; mobil uygulama bu
mesajı giriş ekranında gösterir. Sınır ASP.NET Core'un yerleşik `RateLimiter` ara katmanıyla (sabit pencere) yapılır,
değerleri `appsettings.json` dosyasındaki `GirisSiniri` bölümünden değiştirilebilir:

```json
"GirisSiniri": { "IzinSayisi": 10, "SureSaniye": 60 }
```

Hesap kilitleme (aynı hesaba 5 hatalı şifrede 5 dakika) tek bir hesabı korur; deneme sınırı ise aynı yerden çok sayıda
farklı hesabın denenmesini ve toplu sahte kayıt açılmasını engeller.

**Sunucu durumu:** `GET /api/durum` giriş gerektirmez ve `{ "ad": "AÜ Hub API", "sunucuZamani": "..." }` döner.
Mobil uygulamadaki Sunucu Ayarı ekranı girilen adresi bununla dener.

**Son entegrasyon kontrolü (25 Aralık):** Swagger'daki 67 uç noktanın tamamı listelendi; giriş gerektiren GET uç
noktaları yönetici token'ıyla beklenen yanıtı verdi (menüsü olmayan gün ve durak olmayan mekan için 404). Uygulamanın 22 ekranı (öğrenci modülleri, yönetim ekranları, formlar ve
Sunucu Ayarı) yönetici hesabıyla açıldı, hata ya da taşma görülmedi. `dotnet test api.Tests` 34 test, `flutter test`
24 test geçti.

---

## Mobil Uygulama Kurulumu

Ayrıntılar için → [`mobile/README.md`](mobile/README.md)

```bash
cd mobile
flutter pub get
flutter run
```

### API Adresini Ayarla

API adresi uygulamanın içinden değiştirilebilir: giriş ekranının altındaki **Sunucu Ayarı** bağlantısı (giriş
yaptıktan sonra yan menüdeki **Sunucu Ayarı**). Adres yazılır, **Bağlantıyı Dene** ile `GET /api/durum` denenir,
**Kaydet** ile cihazda saklanır (`flutter_secure_storage`). Adres değişirse açık oturum kapanır, çünkü token eski
sunucuya aittir. **Varsayılana dön** kayıtlı adresi siler.

Adres şu sırayla seçilir (`mobile/lib/core/constants/api_constants.dart`):

1. Sunucu Ayarı ekranında kaydedilen adres
2. Derlerken verilen adres: `flutter run --dart-define=API_URL=http://192.168.1.X:5135`
3. Varsayılan: Android emülatörde `http://10.0.2.2:5135`, iOS Simulator ve web'de `http://localhost:5135`

### Release APK

İmza anahtarı ve parolaları **depoya girmez**: `mobile/android/key.properties` ve `*.jks` dosyaları
`mobile/android/.gitignore` içindedir. `key.properties` yoksa release derlemesi debug anahtarıyla imzalanır
(`flutter run --release` yine çalışır).

1. İmza anahtarını oluştur (yalnızca bir kez). `keytool`, Android Studio ile birlikte gelir:

   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\auhub-release.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias auhub
   ```

   Komut bir anahtar deposu şifresi ve ad/kurum bilgileri sorar. Anahtarı ve şifreyi kaybetme: aynı uygulamanın
   güncellemesi yalnızca aynı anahtarla imzalanabilir.
2. `mobile/android/key.properties.ornek` dosyasını aynı klasöre `key.properties` adıyla kopyala ve şifreleri,
   `keyAlias=auhub` ve `.jks` dosyasının yolunu yaz (Windows'ta yolda `/` kullan, ör. `C:/Users/ad/auhub-release.jks`).
3. APK'yı derle:

   ```bash
   cd mobile
   flutter build apk --release
   ```

   Çıktı: `mobile/build/app/outputs/flutter-apk/app-release.apk`.
4. İmzayı kontrol et (isteğe bağlı): `keytool -printcert -jarfile build/app/outputs/flutter-apk/app-release.apk`.
   Sahip bilgisi 1. adımda yazılanlar olmalı ("Android Debug" değil).
5. APK'yı telefona kopyalayıp kur (bilinmeyen kaynaklara izin vermek gerekebilir), API'yi `--urls http://0.0.0.0:5135`
   ile başlat, uygulamada **Sunucu Ayarı**'na `http://<bilgisayarın-IP>:5135` yaz.

API yerel ağda `http` ile çalıştığı için `AndroidManifest.xml` içinde `android:usesCleartextTraffic="true"` vardır;
Android 9 ve sonrası release derlemelerinde bu olmadan `http` istekleri engellenir.

### Ekran Görüntüleri

Görüntüler Android emülatöründe (Pixel 7 Pro) yönetici hesabıyla alınmıştır.

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/ekranlar/giris.png" width="240" alt="Giriş ekranı"><br><b>Giriş</b></td>
    <td align="center" width="33%"><img src="docs/ekranlar/ana-sayfa.png" width="240" alt="Ana sayfa"><br><b>Ana Sayfa</b></td>
    <td align="center" width="33%"><img src="docs/ekranlar/harita.png" width="240" alt="Kampüs haritası"><br><b>Kampüs Haritası</b></td>
  </tr>
  <tr>
    <td align="center" width="33%"><img src="docs/ekranlar/ring.png" width="240" alt="Ring seferleri"><br><b>Ring Seferleri</b></td>
    <td align="center" width="33%"><img src="docs/ekranlar/kutuphane.png" width="240" alt="Kütüphane masa ayırma"><br><b>Kütüphane</b></td>
    <td align="center" width="33%"><img src="docs/ekranlar/yemekhane.png" width="240" alt="Yemekhane menüsü"><br><b>Yemekhane/Kantin</b></td>
  </tr>
  <tr>
    <td align="center" width="33%"><img src="docs/ekranlar/etkinlikler.png" width="240" alt="Etkinlik takvimi"><br><b>Etkinlikler</b></td>
    <td align="center" width="33%"><img src="docs/ekranlar/profil.png" width="240" alt="Profil ekranı"><br><b>Profil</b></td>
    <td align="center" width="33%"><img src="docs/ekranlar/yonetim.png" width="240" alt="Yemek menüsü yönetimi"><br><b>Yönetim (Yemek Menüsü)</b></td>
  </tr>
</table>

Swagger arayüzü:

<img src="docs/ekranlar/swagger.png" width="720" alt="Swagger arayüzü">

---

## Kullanılan Teknolojiler

| Katman | Teknoloji |
|---|---|
| Mobil Uygulama | Flutter 3.47.5 (Dart) |
| Web API | ASP.NET Core (.NET 10) |
| Kimlik Doğrulama | ASP.NET Core Identity + JWT |
| Veritabanı | PostgreSQL |
| ORM | Entity Framework Core 10 |
| API Dokümantasyonu | OpenAPI / Swagger |
| Giriş deneme sınırı | ASP.NET Core Rate Limiting (sabit pencere) |
| Harita | flutter_map + OpenStreetMap |
| Excel Okuma | ClosedXML (API), file_picker (mobil) |

## Veritabanı Tabloları

| Tablo | İlişkiler |
|---|---|
| `Kullanicilar` (Identity) | KutuphaneRezervasyonlari, KayipEsyalar (bildiren), Duyurular (yazar), KullaniciDersleri |
| `Roller` (Identity) | KullaniciRolleri |
| `KullaniciRolleri` (Identity) | Kullanicilar, Roller (çoka-çok ara tablo) |
| `Akademisyenler` | Dersler |
| `Derslikler` | Mekanlar, Dersler |
| `Dersler` | Derslikler, Akademisyenler |
| `KutuphaneMasalari` | KutuphaneRezervasyonlari |
| `KutuphaneRezervasyonlari` | KutuphaneMasalari, Kullanicilar |
| `Etkinlikler` | - |
| `KayipEsyalar` | Kullanicilar |
| `Duyurular` | Kullanicilar (yazar; yazar silinirse boşa çıkar) |
| `Mekanlar` | Derslikler (bir binada birden çok derslik) |
| `KullaniciDersleri` | Kullanicilar (kullanıcının seçtiği ders kodları) |
| `Sinavlar` | Derslikler |
| `YemekMenuleri` | - (tarih ve öğün başına tek kayıt) |
| `KantinUrunleri` | Mekanlar (bir kantinde birden çok ürün) |
| `RingHatlari` | RingHattiDuraklari, RingSeferleri |
| `RingHattiDuraklari` | RingHatlari, Mekanlar (durak; hatta kullanılan durak silinemez) |
| `RingSeferleri` | RingHatlari |

Identity ayrıca `AspNetUserClaims`, `AspNetUserLogins`, `AspNetUserTokens` ve `AspNetRoleClaims` tablolarını oluşturur.

## Harita Verisi Kaynağı

Kampüs binalarının konum ve geometri verileri ile harita altlığı [OpenStreetMap](https://www.openstreetmap.org/copyright)'ten
alınmıştır. Veriler © OpenStreetMap katkıcıları, [Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/)
ile lisanslanmıştır. Uygulamadaki haritada da kaynak belirtilir.
