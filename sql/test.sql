\set ON_ERROR_STOP on
BEGIN;
SET LOCAL SESSION AUTHORIZATION adli_u_yonetici;
DO $$
DECLARE tablo text; v text; n integer; adet integer;
BEGIN
    FOREACH tablo IN ARRAY ARRAY['olay_yerleri', 'delil_turleri', 'inceleme_turleri'] LOOP
        v:=CASE tablo
            WHEN 'olay_yerleri' THEN 'v_olay'
            WHEN 'delil_turleri' THEN 'v_dtur'
            ELSE 'v_itur'
        END;
        PERFORM adli.tanim(tablo, 'Ekle', NULL, 'Deneme', 'TEST', 'Deneme adresi');
        EXECUTE format('SELECT id FROM adli.%I WHERE ad=$1', v) INTO STRICT n USING 'Deneme';
        PERFORM adli.tanim(tablo, 'Güncelle', n, 'Yeni', 'TEST', 'Yeni adres');
        EXECUTE format('SELECT count(*) FROM adli.%I WHERE ad=$1 AND id=$2', v) INTO adet USING 'Yeni', n;
        IF adet<>1 THEN
            RAISE EXCEPTION 'Güncelleme başarısız';
        END IF;
        PERFORM adli.tanim(tablo, 'Sil', n, NULL, NULL, NULL);
        EXECUTE format('SELECT count(*) FROM adli.%I WHERE id=$1', v) INTO adet USING n;
        IF adet<>0 THEN
            RAISE EXCEPTION 'Silme başarısız';
        END IF;
    END LOOP;
    BEGIN
        PERFORM adli.tanim('olay_yerleri', 'Sil', 1, NULL, NULL, NULL);
        RAISE EXCEPTION 'FK koruması yok' USING ERRCODE='XX000';
        EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
END
$$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION adli_u_ayse;
DO $$
BEGIN
    IF EXISTS(SELECT FROM adli.v_delil WHERE id=2) THEN
        RAISE EXCEPTION 'Kapsam dışı erişim';
    END IF;
    BEGIN
        PERFORM adli.personel_yaz(NULL, 'TEST', 'Deneme', true, true);
        RAISE EXCEPTION 'Yetki denetimi yok' USING ERRCODE='XX000';
        EXCEPTION WHEN raise_exception THEN NULL;
    END;
    BEGIN
        CALL adli.aktar(1, 2, 'Geçersiz gönderen');
        RAISE EXCEPTION 'Zimmet denetimi yok' USING ERRCODE='XX000';
        EXCEPTION WHEN raise_exception THEN NULL;
    END;
    BEGIN
        DELETE FROM adli.teslim_zinciri;
        RAISE EXCEPTION 'Silme izni açık';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        INSERT INTO adli.teslim_zinciri(ilk_delil)
        VALUES (2);
        RAISE EXCEPTION 'Ekleme izni açık';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        UPDATE adli.deliller SET sorumlu=2;
        RAISE EXCEPTION 'Zimmet yazılabilir';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION adli_u_emre;
DO $$
BEGIN
    BEGIN
        CALL adli.aktar(1, 1, 'Görevsiz alıcı');
        RAISE EXCEPTION 'Alıcı denetimi yok' USING ERRCODE='XX000';
        EXCEPTION WHEN raise_exception THEN NULL;
    END;
    CALL adli.aktar(1, 2, 'İade');
    IF (SELECT sorumlu FROM adli.v_delil WHERE id=1)<>2
    OR (SELECT count(*) FROM adli.v_zincir WHERE delil=1)<>3
    OR (SELECT count(*) FROM adli.v_transfer WHERE delil=1)<>2 THEN
    RAISE EXCEPTION 'Teslim hareketleri tutarsız';
END IF;
END
$$;
RESET SESSION AUTHORIZATION;
DO $$
BEGIN
    BEGIN
        UPDATE adli.teslim_zinciri SET ilk_delil=ilk_delil;
        RAISE EXCEPTION 'Güncelleme trigger eksik' USING ERRCODE='XX000';
        EXCEPTION WHEN raise_exception THEN NULL;
    END;
    BEGIN
        DELETE FROM adli.teslim_zinciri;
        RAISE EXCEPTION 'Silme trigger eksik' USING ERRCODE='XX000';
        EXCEPTION WHEN raise_exception THEN NULL;
    END;
END
$$;
ROLLBACK;
