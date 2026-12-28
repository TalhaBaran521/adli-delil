# Dijital Adli Delil ve Olay Yeri Yönetim Sistemi

Gazi Üniversitesi Bilgisayar Mühendisliği Veritabanı Yönetim Sistemleri dersi için hazırlanmış, Türkçe JavaFX masaüstü uygulaması. Bir delilin olay yerinde toplanmasından laboratuvara teslimine kadar sorumluluğu izler. Kayıtlar delilin açıklamasını, türünü ve inceleme bulgularını kapsar. Dijital delil dosyalarının kendisi sistem dışında saklanır.

## Başlangıç

1. [Kurulum rehberindeki](docs/kurulum.md) sırayla PostgreSQL veritabanını ve demo hesaplarını hazırlayın.
2. Bağlantı adresini ayarlayın ve proje kökünde `mvn javafx:run` çalıştırın.
3. Yöneticiyle giriş yaparak olayları, türleri ve görevlendirmeleri yönetin. Örnek olayda D-001, Ayşe tarafından toplanmış ve Emre'ye teslim edilmiştir. Emre ile giriş yapıp delili Ayşe'ye iade ederek teslim geçmişindeki üçüncü hareketi gözlemleyebilirsiniz.

[Tablolar, normalizasyon, işlem ve yetki modeli](docs/tasarim.md) · [ER diyagramı](docs/er.mmd) · [UML sınıf diyagramı](docs/uml.mmd) · [Test ve çalıştırma rehberi](docs/kurulum.md)


Windows kurucusunu hazırlarken "installer/personeller.example.sql" dosyasını "installer/personeller.sql" adıyla kopyalayın ve CHANGE_ME alanlarına her hesap için ayrı bir parola yazın.
