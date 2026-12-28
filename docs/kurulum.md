# Kurulum ve çalıştırma

Java 21 JDK, Maven 3.9 ve PostgreSQL 16 veya üstü gerekir. Komutları proje kökünde çalıştırın. Windows'ta `psql` için PostgreSQL kurulumunun `bin` klasörünü PATH'e ekleyebilirsiniz. IntelliJ IDEA'da pom.xml dosyasını proje olarak açın, Project SDK ve Maven Runner JRE için JDK 21 seçin.

## Veritabanını hazırlama

İlk kurulum, örnek roller oluşturduğu için ayrılmış bir geliştirme PostgreSQL kümesinde yönetici hesabıyla yapılır. SQL dosyaları yeni veritabanı içindir. İlk dosyayı mevcut ve boş olmayan bir proje veritabanında çalıştırmayın. Dosyalar UTF-8 kodludur.

```powershell
$env:PGCLIENTENCODING = "UTF8"
psql -X -U postgres -d postgres -f sql/00_database.sql
psql -X -U postgres -d adli_delil -f sql/01_schema.sql
psql -X -U postgres -d adli_delil -f sql/02_api.sql
psql -X -U postgres -d adli_delil -f sql/03_demo.sql
psql -X -U postgres -d adli_delil
```

Açılan psql oturumunda her hesap için kendiniz farklı bir parola belirleyin. PostgreSQL parolayı etkileşimli sorar.

```sql
SET password_encryption = 'scram-sha-256';
\password adli_u_yonetici
\password adli_u_ayse
\password adli_u_emre
\q
```

PostgreSQL'in pg_hba.conf dosyasında uygulamanın bağlandığı TCP adresi için `scram-sha-256` doğrulaması kullanın. `trust` doğrulaması kullanıcı adına dayalı yetkilendirmeyi geçersiz kılar. Uzak sunucuda SSL sertifikasını doğrulayan JDBC bağlantısı kullanın. Uygulama hesaplarına veritabanı sahipliği veya ek roller vermeyin. Hesap oluşturma çağrılarının parola parametresini veritabanı günlüklerine kaydettirmeyin.

## Masaüstü uygulaması

Ad soyad veya sicille personel girişini etkinleştirmek için aşağıdaki kurulumu uygulayın. Önceden yalnızca ad soyadla giriş kurulduysa aynı betiği güncellemeyi yüklemek için tekrar çalıştırın. Proje kökünde PowerShell'den aşağıdaki komutu çalıştırın ve sorulduğunda PostgreSQL yöneticisinin parolasını terminale girin.

```powershell
.\scripts\giris-kur.ps1
```

Betik yalnızca ad soyaddan hesap bulabilen `adli_giris` hesabını hazırlar ve rastgele bağlantı parolasını Git dışında tutulan `.local/directory-password` dosyasına yazar. Başka bir istemcide aynı sunucuyu kullanacaksanız bu değeri güvenli biçimde `ADLI_DIRECTORY_PASSWORD` ortam değişkenine tanımlayın. Kullanıcı parolaları kendi PostgreSQL hesaplarında doğrulanır.

Ortak giriş ekranında yönetici için `admin` ve mevcut yönetici parolasını kullanın. Personel tam adını veya sicilini yazabilir (örneğin `Emre Akın` veya `G003`). Aynı adlı personeller sicilleriyle giriş yapar. PostgreSQL hesap adları da geçerlidir.

```powershell
$env:ADLI_DB_URL = "jdbc:postgresql://localhost:5432/adli_delil"
mvn javafx:run
```

Alternatif olarak proje kökünde Git tarafından dışlanan `application.properties` dosyasına `db.url=jdbc:postgresql://localhost:5432/adli_delil` yazabilirsiniz. Ortam değişkeni önceliklidir. Yönetici, **Kullanıcı hesapları → Yeni kullanıcı ekle** formunda ad soyad, sicil, hesap adı (örneğin `adli_u_elif`), ilk parola, rol ve transfer yetkisini belirler. Kaydet işlemi personeli ve hesabı birlikte oluşturur. Önceden kayıtlı personel için **Mevcut personele hesap aç** seçeneğini kullanın. Adli personelin erişeceği olayları **Olay görevlendirmeleri** ekranından atayın. Hesap açılırken PostgreSQL SCRAM doğrulayıcısı oluşturur. Mevcut hesabın parolası psql içinde `\password` ile yenilenebilir.

## Testler

```powershell
mvn test
.\scripts\test-local.ps1
```

İlk komut birim testlerini çalıştırır. Veritabanı bağlantısı isteyen JUnit testleri yalnızca test ortamı tanımlıysa çalışır. İkinci komut Windows'ta geçici bir PostgreSQL kümesi başlatır, SQL dosyalarını uygular, test parolaları üretir, SQL ve JUnit testlerini çalıştırıp kümeyi kapatır. Gerekirse `-PgBin`, `-Maven` ve `-Port` seçeneklerini verin. Varsayılan port 54681'dir. Geçici dizine yazma ve yerel süreç başlatma izni gerekir.

SQL testleri üç tanımın CRUD işlemlerini, ilişkili kaydın silinmesinin engellenmesini, kapsam dışı olayları, temel tablo izinlerini, devir kontrollerini ve teslim zinciri trigger'larını sınar. JDBC testleri gerçek hesaplarla giriş yapar, sekiz raporu yürütür ve iki bağımsız bağlantının aynı delili eşzamanlı devretmesini dener. Test kümesi dışında entegrasyon testlerini çalıştırmak için yeni kurulmuş, atılabilir demo veritabanı gerekir. Eşzamanlılık testi örnek bir delil ekler.

## Sunum akışı

1. Ayşe'nin yalnız ANK-01 olayını gördüğünü gösterin. Olayda yeni bir delil kaydedin.
2. Teslim zincirinde ilk toplama hareketini bulun. Delili Emre'ye teslim edin.
3. Ayşe aynı delili yeniden göndermeyi denediğinde veritabanından dönen hatayı gösterin.
4. Emre ile giriş yaparak bulgu ekleyin. Yöneticiyle vakaya göre delil raporunu ve kronolojik geçmişi açın.

