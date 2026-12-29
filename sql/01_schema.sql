\set ON_ERROR_STOP on
\encoding UTF8
BEGIN;
CREATE SCHEMA adli;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
SET LOCAL search_path = adli, pg_catalog;
CREATE DOMAIN metin AS text CHECK (length(trim(VALUE)) BETWEEN 1 AND 2000);

CREATE TABLE roller (
    kod text PRIMARY KEY CHECK(kod IN ('Yönetici', 'Adli Personel'))
);
INSERT INTO roller VALUES ('Yönetici'), ('Adli Personel');

CREATE TABLE personeller (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sicil metin NOT NULL UNIQUE,
    ad metin NOT NULL,
    aktif boolean NOT NULL DEFAULT true,
    transfer_yetkisi boolean NOT NULL DEFAULT false
);

CREATE TABLE kullanicilar (
    personel integer PRIMARY KEY REFERENCES personeller,
    hesap name UNIQUE NOT NULL,
    rol text NOT NULL REFERENCES roller,
    aktif boolean NOT NULL DEFAULT true
);

CREATE TABLE olay_yerleri (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kod metin NOT NULL UNIQUE,
    ad metin NOT NULL,
    adres metin NOT NULL
);

CREATE TABLE olay_gorevleri (
    olay integer REFERENCES olay_yerleri,
    personel integer REFERENCES personeller,
    PRIMARY KEY(olay, personel)
);

CREATE TABLE delil_turleri (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ad metin NOT NULL UNIQUE
);

CREATE TABLE inceleme_turleri (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ad metin NOT NULL UNIQUE
);

CREATE TABLE deliller (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kod metin NOT NULL UNIQUE,
    olay integer NOT NULL REFERENCES olay_yerleri,
    tur integer NOT NULL REFERENCES delil_turleri,
    aciklama metin NOT NULL,
    toplayan integer NOT NULL REFERENCES personeller,
    sorumlu integer NOT NULL REFERENCES personeller,
    toplama timestamptz NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE incelemeler (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    delil integer NOT NULL REFERENCES deliller,
    tur integer NOT NULL REFERENCES inceleme_turleri,
    uzman integer NOT NULL REFERENCES personeller,
    bulgu metin NOT NULL,
    zaman timestamptz NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE delil_transferleri (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    delil integer NOT NULL REFERENCES deliller,
    gonderen integer NOT NULL REFERENCES personeller,
    alici integer NOT NULL REFERENCES personeller,
    gerekce metin NOT NULL,
    zaman timestamptz NOT NULL DEFAULT clock_timestamp(),
    CHECK(gonderen<>alici)
);

-- İlk olay delile, sonraki olaylar tekil transfer kaydına başvurur.
CREATE TABLE teslim_zinciri (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ilk_delil integer UNIQUE REFERENCES deliller,
    transfer integer UNIQUE REFERENCES delil_transferleri,
    CHECK(num_nonnulls(ilk_delil, transfer)=1)
);

CREATE INDEX ON deliller(olay);
CREATE INDEX ON deliller(sorumlu);
CREATE INDEX ON incelemeler(delil);
CREATE INDEX ON delil_transferleri(delil, zaman);

CREATE FUNCTION zincire_ekle()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_TABLE_NAME='deliller' THEN
        INSERT INTO teslim_zinciri(ilk_delil) VALUES(NEW.id);
    ELSE
        INSERT INTO teslim_zinciri(transfer) VALUES(NEW.id);
    END IF;
    RETURN NEW;
END
$$;

CREATE TRIGGER ilk_toplama
    AFTER INSERT ON deliller
    FOR EACH ROW
    EXECUTE FUNCTION zincire_ekle();

CREATE TRIGGER devir
    AFTER INSERT ON delil_transferleri
    FOR EACH ROW
    EXECUTE FUNCTION zincire_ekle();

CREATE FUNCTION degisimi_reddet()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Teslim geçmişi değiştirilemez.';
END
$$;

CREATE TRIGGER zincir_koruma
    BEFORE UPDATE OR DELETE OR TRUNCATE ON teslim_zinciri
    FOR EACH STATEMENT
    EXECUTE FUNCTION degisimi_reddet();

CREATE TRIGGER transfer_koruma
    BEFORE UPDATE OR DELETE OR TRUNCATE ON delil_transferleri
    FOR EACH STATEMENT
    EXECUTE FUNCTION degisimi_reddet();

COMMIT;
