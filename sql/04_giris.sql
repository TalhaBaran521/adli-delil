\set ON_ERROR_STOP on
\encoding UTF8
BEGIN;
-- İlk kurulumda başlatıcı yerel, rastgele bir parola sağlar.
SELECT NOT EXISTS (SELECT FROM pg_roles WHERE rolname='adli_giris') AS yeni \gset
\if :yeni
\getenv giris_parola ADLI_DIRECTORY_PASSWORD
SET LOCAL password_encryption='scram-sha-256';
CREATE ROLE adli_giris LOGIN PASSWORD :'giris_parola';
\endif
GRANT CONNECT ON DATABASE adli_delil TO adli_giris;
GRANT USAGE ON SCHEMA adli TO adli_giris;
CREATE OR REPLACE FUNCTION adli.ad_anahtari(deger text) RETURNS text
LANGUAGE sql IMMUTABLE STRICT SET search_path=pg_catalog AS $$
 SELECT lower(translate(trim(regexp_replace(normalize(deger), '[[:space:]]+', ' ', 'g')),
              'IİÇĞÖŞÜ','ıiçğöşü') COLLATE "C")
$$;
CREATE OR REPLACE FUNCTION adli.personel_hesabi(isim text, sicil_no text) RETURNS SETOF name
LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,adli,pg_temp AS $$
 SELECT k.hesap FROM personeller p JOIN kullanicilar k ON k.personel=p.id
 WHERE p.aktif AND k.aktif AND k.rol='Adli Personel'
 AND ad_anahtari(p.ad)=ad_anahtari(isim) AND (sicil_no IS NULL OR p.sicil=sicil_no)
 LIMIT 2
$$;
REVOKE ALL ON FUNCTION adli.personel_hesabi(text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION adli.personel_hesabi(text,text) TO adli_giris;
-- Sicil benzersizdir. Bir ad soyad bir sicille çakışırsa sicil önceliklidir.
CREATE OR REPLACE FUNCTION adli.personel_hesabi(kimlik text) RETURNS SETOF name
LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,adli,pg_temp AS $$
 WITH eslesen AS (
   SELECT k.hesap, p.sicil=trim(kimlik) AS tam_sicil
   FROM personeller p JOIN kullanicilar k ON k.personel=p.id
   WHERE p.aktif AND k.aktif AND k.rol='Adli Personel'
     AND (p.sicil=trim(kimlik) OR ad_anahtari(p.ad)=ad_anahtari(kimlik))
 )
 SELECT hesap FROM eslesen
 WHERE tam_sicil OR NOT EXISTS (SELECT FROM eslesen WHERE tam_sicil)
 LIMIT 2
$$;
REVOKE ALL ON FUNCTION adli.personel_hesabi(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION adli.personel_hesabi(text) TO adli_giris;
COMMIT;
