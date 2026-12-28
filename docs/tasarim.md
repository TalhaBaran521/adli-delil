# Proje kapsamı ve tasarım

İki kişilik dönem projesi için iş bölümü önerisi: bir kişi şema, yetkiler, transfer prosedürü ve SQL testlerini; diğer kişi JDBC, JavaFX, raporlar ve JUnit kontrollerini üstlenebilir. Ortak doğrulama senaryosu bir delilin oluşturulması, devri ve geçmişinin raporlanmasıdır.

## Veri sözlüğü

| Tablo | Anahtar ve ilişkiler | Temsil ettiği olgu |
|---|---|---|
| roller | kod PK | Yönetici ve Adli Personel rolleri |
| personeller | id PK, sicil UNIQUE | Personelin adı, görev durumu ve transfer yetkisi |
| kullanicilar | personel PK/FK, hesap UNIQUE, rol FK | Bir personelin tek PostgreSQL giriş hesabı ve uygulama rolü |
| olay_yerleri | id PK, kod UNIQUE | Olay tanımı, takip kodu ve adres |
| olay_gorevleri | (olay, personel) bileşik PK ve iki FK | Personelin atanmış olduğu olaylar |
| delil_turleri | id PK, ad UNIQUE | Deliller için ortak sınıflandırma |
| deliller | id PK, kod UNIQUE, olay/tur/toplayan/sorumlu FK | Toplama zamanı, tanım ve güncel zimmet |
| inceleme_turleri | id PK, ad UNIQUE | İnceleme yöntemleri |
| incelemeler | id PK, delil/tur/uzman FK | Bir incelemenin zamanı ve bulgusu |
| delil_transferleri | id PK, delil/gonderen/alici FK | Zamanı ve gerekçesiyle bir devir işlemi |
| teslim_zinciri | id PK, ilk_delil veya transfer tekil FK | İlk toplama veya devir olayına değiştirilemez başvuru |

Metin alanlarında boş değer ve uzunluk kontrolü bulunur. Gönderen ile alıcı farklı olmalıdır. Teslim zincirindeki iki referanstan tam biri doludur. Her ilk toplama ve her transfer için en çok bir zincir satırı olabilir. Zamanlar PostgreSQL'de saat dilimli zaman damgası olarak tutulur.

## Normalizasyon

**1NF.** Bir hücre tek değer taşır. Bir personele birden fazla olay atanması olay_gorevleri tablosunda ayrı satırlar üretir. İnceleme ve transfer listeleri delil satırının içinde tutulmaz.

**2NF.** Bileşik anahtarlı olay_gorevleri tablosunda anahtar dışı alan yoktur. Diğer tabloların birincil anahtarları tek alanlıdır. Örneğin personelin adı bir görevlendirme satırında yinelenmez.

**3NF.** Delilin olay kodu ve tür adı ilgili tanım tablolarından JOIN ile elde edilir. Bir hesabın rolü personelin inceleme satırlarında saklanmaz. Teslim zincirinde transferin tarihi, gerekçesi ve alıcısı tekrar tutulmaz. Güncel sorumlu, hızlı zimmet sorgusu için delil satırında tutulan ve geçmişten de türetilebilen bir durum bilgisidir. Tablolar arasındaki bu tutarlılık prosedürün atomik çalışmasına bağlıdır.

## Transfer ve bütünlük

`CALL adli.aktar(delil, alıcı, gerekçe)` göndereni oturum sahibinden bulur. Delil satırını `FOR UPDATE` ile kilitler, mevcut zimmeti ve gönderenin yetkisini doğrular. Aktif alıcı, aktif hesap, olay görevi ve transfer yetkisini denetler. Bir transfer satırı ekler ve güncel sorumluyu değiştirir. AFTER INSERT trigger aynı işlemde zincir satırını ekler. Bir adım hata verirse çağrının tüm değişiklikleri geri alınır. Aynı delile gelen ikinci gönderim kilitte bekler, ardından güncel sorumluya göre değerlendirilir.

Delil eklenince ayrı trigger ilk toplama hareketini kaydeder. Zincir ve transfer tablolarındaki BEFORE trigger'ları UPDATE, DELETE ve TRUNCATE işlemlerini reddeder. İlk olayın referans verdiği delilin toplama alanları uygulamanın güncelleme rutininde değiştirilemez. Uygulama hesapları temel tablolara doğrudan yazamaz. Süper kullanıcı veya nesne sahibi koruma mekanizmalarını değiştirebilir. Bu sistemin güven sınırı veritabanı yöneticisini içerir.

## İşlemler ve yetkilendirme

| Nesne | İşlem | Kim yapabilir |
|---|---|---|
| Olay yeri, delil türü, inceleme türü | Ekle, listele, güncelle, sil | Yönetici yönetir. Personel atanmış olaylarını ve kayıt girişinde kullanılan türleri okur. FK ile bağlı kayıt silinemez. |
| Personel, kullanıcı, olay görevi | Oluştur, listele, düzenle, görev ata veya kaldır | Yönetici. Personel ve hesaplar pasife alınabilir. |
| Delil | Oluştur, görüntüle, açıklamasını güncelle | Olayı gören kullanıcı oluşturur. Yönetici veya mevcut sorumlu açıklar. |
| İnceleme | Ekle, görüntüle, bulguyu güncelle | Olayı gören kullanıcı ekler. İncelemeyi yapan veya yönetici günceller. |
| Transfer, geçmiş | Devret, görüntüle | Yetkili mevcut sorumlu devreder. Olaya erişen kullanıcı geçmişi okur. |
| Rapor | Sekiz raporu çalıştır | Yönetici ekranı. Veritabanı görünümleri her oturuma kendi olay kapsamını uygular. |

Katmanlar arasında Controller → Service → Repository → JDBC akışı vardır. Database yapılandırma ve bağlantıyı açar, Model oturum ve sorgu sonuçlarını taşır, Utility SQL hatalarını Türkçe iletilere çevirir. Değerler PreparedStatement ile bağlanır. Tablo adları sabit enum veya SQL izin listesi üzerinden seçilir.

PostgreSQL bağlantı sırasında parolayı doğrular. `session_user` gerçek oturum sahibidir ve SECURITY DEFINER içinde de değişmez. Sabit arama yoluna sahip rutinler çağıranın rolü ve olay kapsamı içinde yazar. Kullanıcı arayüzünde saklanan yetki bilgisi sadece gezinmeyi düzenler. SQL rutinleri her çağrıda güncel kayıtları okur.

## Raporların yorumu

İnceleme bekleyen delil, henüz inceleme kaydı bulunmayan delildir. Tür ve olay dağılımları sıfır delilli grupları da gösterir. Uzman sıralamasında en yüksek sayıyı paylaşan tüm uzmanlar listelenir. Tarih aralığı İstanbul saatinde başlangıç ve bitiş günlerini içerir. Kronolojik geçmiş aynı zaman damgasındaki satırları zincir numarasıyla sıralar.

