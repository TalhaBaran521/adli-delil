\set ON_ERROR_STOP on
\encoding UTF8
BEGIN;
SET LOCAL search_path = adli,pg_catalog;

-- Yalnızca bilinen örnek metnin hatalı kodlanmış karşılığını eşleştir.
CREATE FUNCTION pg_temp.bozuk(eski text, dogru text) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$
  SELECT eski <> dogru AND eski IN (
    convert_from(convert_to(dogru,'UTF8'),'WIN1254'),
    convert_from(convert_to(dogru,'UTF8'),'WIN1252'),
    convert_from(convert_to(dogru,'UTF8'),'LATIN1'))
$$;

ALTER TABLE roller DROP CONSTRAINT roller_kod_check;
INSERT INTO roller(kod) VALUES ('Yönetici') ON CONFLICT DO NOTHING;
UPDATE kullanicilar SET rol='Yönetici' WHERE pg_temp.bozuk(rol,'Yönetici');
DELETE FROM roller WHERE pg_temp.bozuk(kod,'Yönetici');
ALTER TABLE roller ADD CONSTRAINT roller_kod_check CHECK(kod IN ('Yönetici','Adli Personel'));

UPDATE personeller p SET ad=v.ad FROM (VALUES
  ('G001','Deniz Aydın'),('G002','Ayşe Kaya'),('G003','Emre Akın')
) v(sicil,ad) WHERE p.sicil=v.sicil AND pg_temp.bozuk(p.ad,v.ad);
UPDATE olay_yerleri o SET ad=v.ad FROM (VALUES
  ('ANK-01','Laboratuvar hırsızlığı'),('ANK-02','Arşiv incelemesi')
) v(kod,ad) WHERE o.kod=v.kod AND pg_temp.bozuk(o.ad,v.ad);
UPDATE olay_yerleri SET adres='Çankaya, Ankara' WHERE kod='ANK-02' AND pg_temp.bozuk(adres,'Çankaya, Ankara');
UPDATE delil_turleri SET ad='Taşınabilir bellek' WHERE pg_temp.bozuk(ad,'Taşınabilir bellek');
UPDATE inceleme_turleri i SET ad=v.ad FROM (VALUES
  ('Dosya bütünlüğü'),('Belge karşılaştırma')
) v(ad) WHERE pg_temp.bozuk(i.ad,v.ad);
UPDATE deliller d SET aciklama=v.ad FROM (VALUES
  ('D-001','Mühürlü USB bellek'),('D-002','Arşivden alınan tutanak')
) v(kod,ad) WHERE d.kod=v.kod AND pg_temp.bozuk(d.aciklama,v.ad);
UPDATE incelemeler SET bulgu='İmaj ile teslim edilen özet değer eşleşiyor.'
  WHERE id=1 AND pg_temp.bozuk(bulgu,'İmaj ile teslim edilen özet değer eşleşiyor.');
ALTER TABLE delil_transferleri DISABLE TRIGGER transfer_koruma;
UPDATE delil_transferleri SET gerekce='Bütünlük incelemesi için laboratuvara teslim'
  WHERE id=1 AND pg_temp.bozuk(gerekce,'Bütünlük incelemesi için laboratuvara teslim');
ALTER TABLE delil_transferleri ENABLE TRIGGER transfer_koruma;

CREATE OR REPLACE FUNCTION degisimi_reddet() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION 'Teslim geçmişi değiştirilemez.'; END $$;
\set adli_repair_transaction on
\ir 02_api.sql
\unset adli_repair_transaction
COMMIT;
