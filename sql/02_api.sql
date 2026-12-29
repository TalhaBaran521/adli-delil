\set ON_ERROR_STOP on
\encoding UTF8
\if :{?adli_repair_transaction}
\else
BEGIN;
\endif
SET LOCAL search_path=adli, pg_catalog;

CREATE OR REPLACE FUNCTION kim()
RETURNS integer
LANGUAGE sql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
SELECT k.personel
FROM kullanicilar k
JOIN personeller p ON p.id=k.personel
WHERE hesap=session_user AND k.aktif AND p.aktif
$$;

CREATE OR REPLACE FUNCTION yonetici()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
SELECT EXISTS(
    SELECT FROM kullanicilar
    WHERE personel=kim() AND rol='Yönetici'
)
$$;

CREATE OR REPLACE FUNCTION erisim(o integer)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
SELECT yonetici() OR EXISTS(
    SELECT FROM olay_gorevleri
    WHERE olay=o AND personel=kim()
)
$$;

CREATE OR REPLACE FUNCTION yonetim_kontrol()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
BEGIN
    IF NOT yonetici() THEN
        RAISE EXCEPTION 'Yönetici yetkisi gerekiyor.';
    END IF;
END
$$;

CREATE OR REPLACE FUNCTION tanim(
    nesne text,
    islem text,
    no integer,
    isim text,
    vaka text,
    konum text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
BEGIN
    PERFORM yonetim_kontrol();
    IF nesne NOT IN ('olay_yerleri', 'delil_turleri', 'inceleme_turleri') OR nesne IS NULL THEN
        RAISE EXCEPTION 'Geçersiz tanım.';
    END IF;
    IF islem='Sil' THEN
        EXECUTE format('DELETE FROM %I WHERE id=$1', nesne) USING no;
    ELSIF islem='Ekle' AND nesne='olay_yerleri' THEN
        INSERT INTO olay_yerleri(ad, kod, adres) VALUES(isim, vaka, konum);
        RETURN;
    ELSIF islem='Ekle' THEN
        EXECUTE format('INSERT INTO %I(ad) VALUES($1)', nesne) USING isim;
        RETURN;
    ELSIF islem='Güncelle' AND nesne='olay_yerleri' THEN
        UPDATE olay_yerleri SET ad=isim, kod=vaka, adres=konum WHERE id=no;
    ELSIF islem='Güncelle' THEN
        EXECUTE format('UPDATE %I SET ad=$1 WHERE id=$2', nesne) USING isim, no;
    ELSE
        RAISE EXCEPTION 'Geçersiz işlem.';
    END IF;
    GET DIAGNOSTICS no = ROW_COUNT;
    IF no=0 THEN
        RAISE EXCEPTION 'Kayıt bulunamadı.';
    END IF;
END
$$;

CREATE OR REPLACE FUNCTION personel_yaz(
    no integer,
    s text,
    isim text,
    etkin boolean,
    devir boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
BEGIN
    PERFORM yonetim_kontrol();
    IF no IS NULL THEN
        INSERT INTO personeller(sicil, ad, aktif, transfer_yetkisi) VALUES(s, isim, etkin, devir);
    ELSE
        PERFORM 1 FROM personeller WHERE id=no FOR UPDATE;
        IF NOT etkin AND (no=kim() OR EXISTS(SELECT FROM deliller WHERE sorumlu=no)) THEN
            RAISE EXCEPTION 'Kendi hesabınız veya zimmet sahibi pasife alınamaz.';
        END IF;
        UPDATE personeller SET sicil=s, ad=isim, aktif=etkin, transfer_yetkisi=devir WHERE id=no;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Personel bulunamadı.';
        END IF;
    END IF;
END
$$;

CREATE OR REPLACE FUNCTION hesap_yaz(
    p integer,
    h text,
    r text,
    etkin boolean,
    parola text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
SET password_encryption='scram-sha-256'
AS $$
DECLARE eski name;
BEGIN
    PERFORM yonetim_kontrol();
    SELECT hesap INTO eski
    FROM kullanicilar
    WHERE personel=p FOR UPDATE;
    IF eski IS NULL THEN
        IF h !~ '^adli_u_[a-z0-9_]{1,40}$' OR length(coalesce(parola, ''))<12 THEN
            RAISE EXCEPTION 'Hesap adli_u_ ile başlamalı, parola en az 12 karakter olmalı.';
        END IF;
        EXECUTE format('CREATE ROLE %I LOGIN PASSWORD %L IN ROLE adli_app', h, parola);
        INSERT INTO kullanicilar
        VALUES (p, h, r, etkin);
    ELSE
        IF p=kim() AND (NOT etkin OR r<>'Yönetici') THEN
            RAISE EXCEPTION 'Kendi yönetici yetkinizi kaldıramazsınız.';
        END IF;
        IF NOT etkin AND EXISTS(SELECT FROM deliller WHERE sorumlu=p) THEN
            RAISE EXCEPTION 'Önce zimmet devredilmeli.';
        END IF;
        UPDATE kullanicilar SET rol=r, aktif=etkin WHERE personel=p;
    END IF;
END
$$;

CREATE OR REPLACE FUNCTION gorev(o integer, p integer, ata boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
BEGIN
    PERFORM yonetim_kontrol();
    IF ata THEN
        INSERT INTO olay_gorevleri VALUES(o, p) ON CONFLICT DO NOTHING;
    ELSE
        PERFORM 1 FROM olay_gorevleri WHERE olay=o AND personel=p FOR UPDATE;
        IF EXISTS(SELECT FROM deliller WHERE olay=o AND sorumlu=p) THEN
            RAISE EXCEPTION 'Önce zimmet devredilmeli.';
        END IF;
        DELETE FROM olay_gorevleri WHERE olay=o AND personel=p;
    END IF;
END
$$;

CREATE OR REPLACE FUNCTION delil_yaz(no integer, k text, o integer, t integer, notlar text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
BEGIN
    IF no IS NULL THEN
        IF NOT erisim(o) THEN
            RAISE EXCEPTION 'Olay yerine erişim yok.';
        END IF;
        PERFORM 1 FROM olay_gorevleri WHERE olay=o AND personel=kim() FOR SHARE;
        IF NOT FOUND AND NOT yonetici() THEN
            RAISE EXCEPTION 'Görev bulunamadı.';
        END IF;
        INSERT INTO deliller(kod, olay, tur, aciklama, toplayan, sorumlu)
        VALUES (k, o, t, notlar, kim(), kim());
    ELSE
        UPDATE deliller SET aciklama=notlar
        WHERE id=no AND erisim(olay) AND (sorumlu=kim() OR yonetici());
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Kayıt bulunamadı veya düzenleme yetkiniz yok.';
        END IF;
    END IF;
END
$$;

CREATE OR REPLACE FUNCTION inceleme_yaz(no integer, d integer, t integer, sonuc text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
BEGIN
    IF no IS NULL THEN
        IF NOT EXISTS(SELECT FROM deliller WHERE id=d AND erisim(olay)) THEN
            RAISE EXCEPTION 'Delile erişim yok.';
        END IF;
        INSERT INTO incelemeler(delil, tur, uzman, bulgu)
        VALUES (d, t, kim(), sonuc);
    ELSE
        UPDATE incelemeler i
        SET bulgu=sonuc
        FROM deliller e
        WHERE i.id=no AND e.id=i.delil AND erisim(e.olay) AND (i.uzman=kim() OR yonetici());
        IF NOT FOUND THEN
            RAISE EXCEPTION 'İnceleme bulunamadı veya düzenleme yetkiniz yok.';
        END IF;
    END IF;
END
$$;

CREATE OR REPLACE PROCEDURE aktar(d integer, a integer, neden text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=pg_catalog, adli, pg_temp
AS $$
DECLARE e deliller%ROWTYPE; ben integer := kim();
BEGIN
    SELECT * INTO e
    FROM deliller
    WHERE id=d FOR UPDATE;
    IF NOT FOUND OR NOT erisim(e.olay) THEN
        RAISE EXCEPTION 'Delil bulunamadı veya erişim yok.';
    END IF;
    IF ben IS DISTINCT FROM e.sorumlu OR ben=a THEN
        RAISE EXCEPTION 'Geçersiz gönderen veya alıcı.';
    END IF;
    PERFORM 1 FROM personeller WHERE id=ben AND aktif AND transfer_yetkisi FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Gönderenin transfer yetkisi yok.';
    END IF;
    PERFORM 1 FROM personeller p
    JOIN kullanicilar k ON k.personel=p.id
    JOIN olay_gorevleri g ON g.personel=p.id AND g.olay=e.olay
    WHERE p.id=a AND p.aktif AND p.transfer_yetkisi AND k.aktif FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Alıcı aktif, yetkili ve olaya atanmış olmalı.';
    END IF;
    INSERT INTO delil_transferleri(delil, gonderen, alici, gerekce)
    VALUES (d, ben, a, neden);
    UPDATE deliller SET sorumlu=a WHERE id=d;
END
$$;

CREATE OR REPLACE VIEW oturum WITH (security_barrier=true) AS
SELECT k.personel, k.hesap, k.rol, p.ad
FROM kullanicilar k
JOIN personeller p ON p.id=k.personel
WHERE k.personel=kim();

CREATE OR REPLACE VIEW v_olay WITH (security_barrier=true) AS
SELECT *
FROM olay_yerleri
WHERE erisim(id);

CREATE OR REPLACE VIEW v_dtur WITH (security_barrier=true) AS
SELECT *
FROM delil_turleri
WHERE kim() IS NOT NULL;

CREATE OR REPLACE VIEW v_itur WITH (security_barrier=true) AS
SELECT *
FROM inceleme_turleri
WHERE kim() IS NOT NULL;

CREATE OR REPLACE VIEW v_personel WITH (security_barrier=true) AS
SELECT *
FROM personeller
WHERE yonetici() OR id=kim() OR EXISTS(SELECT FROM olay_gorevleri g
WHERE g.personel=id AND erisim(g.olay));

CREATE OR REPLACE VIEW v_hesap WITH (security_barrier=true) AS
SELECT *
FROM kullanicilar
WHERE yonetici();

CREATE OR REPLACE VIEW v_gorev WITH (security_barrier=true) AS
SELECT *
FROM olay_gorevleri
WHERE yonetici();

CREATE OR REPLACE VIEW v_delil WITH (security_barrier=true) AS
SELECT e.*, o.kod AS olay_kodu, t.ad AS tur_adi, p.ad AS sorumlu_adi
FROM deliller e
JOIN olay_yerleri o ON o.id=e.olay
JOIN delil_turleri t ON t.id=e.tur
JOIN personeller p ON p.id=e.sorumlu
WHERE erisim(e.olay);

CREATE OR REPLACE VIEW v_inceleme WITH (security_barrier=true) AS
SELECT i.*, e.kod AS delil_kodu, t.ad AS tur_adi, p.ad AS uzman_adi
FROM incelemeler i
JOIN v_delil e ON e.id=i.delil
JOIN inceleme_turleri t ON t.id=i.tur
JOIN personeller p ON p.id=i.uzman;

CREATE OR REPLACE VIEW v_transfer WITH (security_barrier=true) AS
SELECT t.*, e.kod AS delil_kodu
FROM delil_transferleri t
JOIN v_delil e ON e.id=t.delil;

CREATE OR REPLACE VIEW v_zincir WITH (security_barrier=true) AS
SELECT
    z.id,
    e.id AS delil,
    e.kod,
    e.toplama AS zaman,
    'Toplama'::text AS islem,
    NULL::integer AS gonderen,
    e.toplayan AS alan,
    'İlk kayıt'::text AS gerekce
FROM teslim_zinciri z
JOIN v_delil e ON e.id=z.ilk_delil
UNION ALL
SELECT z.id, t.delil, t.delil_kodu, t.zaman, 'Transfer', t.gonderen, t.alici, t.gerekce
FROM teslim_zinciri z
JOIN v_transfer t ON t.id=z.transfer;

REVOKE ALL ON ALL ROUTINES IN SCHEMA adli FROM PUBLIC;
GRANT USAGE ON SCHEMA adli TO adli_app;
GRANT SELECT ON
    oturum, v_olay, v_dtur, v_itur, v_personel,
    v_hesap, v_gorev, v_delil, v_inceleme, v_transfer, v_zincir
TO adli_app;
GRANT EXECUTE ON ALL ROUTINES IN SCHEMA adli TO adli_app;
REVOKE EXECUTE ON FUNCTION zincire_ekle(), degisimi_reddet() FROM adli_app;
\if :{?adli_repair_transaction}
\else
COMMIT;
\endif
