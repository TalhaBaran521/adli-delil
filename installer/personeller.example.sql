\set ON_ERROR_STOP on
\encoding UTF8
BEGIN;
SET LOCAL search_path=adli,pg_catalog;
SET LOCAL password_encryption='scram-sha-256';
ALTER ROLE adli_u_yonetici PASSWORD 'CHANGE_ME';
ALTER ROLE adli_u_ayse PASSWORD 'CHANGE_ME';
ALTER ROLE adli_u_emre PASSWORD 'CHANGE_ME';
DO $$
DECLARE p record; no integer;
BEGIN
 FOR p IN SELECT * FROM (VALUES
 ('G004','Talha Baran','adli_u_talha_baran','CHANGE_ME'),
 ('G005','Ahmet Can Kocak','adli_u_ahmet_can_kocak','CHANGE_ME'),
 ('G006','Ahmet Cağlayan','adli_u_ahmet_caglayan','CHANGE_ME'),
 ('G007','Semih Özgür','adli_u_semih_ozgur','CHANGE_ME')
 ) AS personel(sicil,ad,hesap,parola)
 LOOP
  INSERT INTO personeller(sicil,ad) VALUES(p.sicil,p.ad) RETURNING id INTO no;
  EXECUTE format('CREATE ROLE %I LOGIN PASSWORD %L IN ROLE adli_app',p.hesap,p.parola);
  INSERT INTO kullanicilar VALUES(no,p.hesap,'Adli Personel',true);
 END LOOP;
END $$;
COMMIT;

