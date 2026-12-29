\set ON_ERROR_STOP on
\encoding UTF8
BEGIN;
SET LOCAL search_path=adli, pg_catalog;
CREATE ROLE adli_u_yonetici LOGIN IN ROLE adli_app;
CREATE ROLE adli_u_ayse LOGIN IN ROLE adli_app;
CREATE ROLE adli_u_emre LOGIN IN ROLE adli_app;

INSERT INTO personeller(sicil, ad, transfer_yetkisi)
VALUES
    ('G001', 'Deniz Aydın', true),
    ('G002', 'Ayşe Kaya', true),
    ('G003', 'Emre Akın', true);

INSERT INTO kullanicilar
VALUES
    (1, 'adli_u_yonetici', 'Yönetici', true),
    (2, 'adli_u_ayse', 'Adli Personel', true),
    (3, 'adli_u_emre', 'Adli Personel', true);

INSERT INTO olay_yerleri(kod, ad, adres)
VALUES
    ('ANK-01', 'Laboratuvar hırsızlığı', 'Maltepe, Ankara'),
    ('ANK-02', 'Arşiv incelemesi', 'Çankaya, Ankara');

INSERT INTO olay_gorevleri
VALUES
    (1, 2),
    (1, 3);

INSERT INTO delil_turleri(ad)
VALUES
    ('Taşınabilir bellek'),
    ('Belge');

INSERT INTO inceleme_turleri(ad)
VALUES
    ('Dosya bütünlüğü'),
    ('Belge karşılaştırma');

INSERT INTO deliller(kod, olay, tur, aciklama, toplayan, sorumlu)
VALUES
    ('D-001', 1, 1, 'Mühürlü USB bellek', 2, 2),
    ('D-002', 2, 2, 'Arşivden alınan tutanak', 1, 1);

SET LOCAL SESSION AUTHORIZATION adli_u_ayse;
CALL adli.aktar(1, 3, 'Bütünlük incelemesi için laboratuvara teslim');
RESET SESSION AUTHORIZATION;

SET LOCAL SESSION AUTHORIZATION adli_u_emre;
SELECT adli.inceleme_yaz(NULL, 1, 1, 'İmaj ile teslim edilen özet değer eşleşiyor.');

COMMIT;
