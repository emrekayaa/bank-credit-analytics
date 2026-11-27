-- =====================================================================
-- m09_dashboard_v2.sql
-- Dashboard v2 için yardımcı view'lar (mevcut view'ların üzerine kurulur,
-- eskileri bozmaz).
--   1) metrics.v_huni_uzun     : Sayfa 3 huni + trend (uzun format, temiz dönem)
--   2) metrics.v_roll_ozet     : Sayfa 4 kova bazında düzelme / kalma / kötüleşme
-- Çalıştırma: psql homecredit -f sql/03_metrics/m09_dashboard_v2.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) Başvuru hunisi · uzun format
--    1 satır = ürün × müşteri tipi × kanal × dönem × durum
--    Tableau: Durum → renk, Adet → uzunluk; onay oranı yine
--    SUM(onay) / SUM(onay + red) olarak hesaplanır.
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS metrics.v_huni_uzun;

CREATE VIEW metrics.v_huni_uzun AS
SELECT
    h.urun_turu,
    h.musteri_tipi,
    h.kanal,
    REGEXP_REPLACE(h.karar_donemi, '^[0-9]\) ', '')   AS karar_donemi,
    SPLIT_PART(h.karar_donemi, ')', 1)::int            AS karar_donemi_sira,
    d.durum,
    d.durum_sira,
    d.adet
FROM metrics.v_basvuru_hunisi h
CROSS JOIN LATERAL (VALUES
    ('Onaylandı',            1, h.onaylanan),
    ('Reddedildi',           2, h.reddedilen),
    ('İptal edildi',         3, h.iptal),
    ('Kullanılmayan teklif', 4, h.kullanilmayan_teklif)
) AS d(durum, durum_sira, adet);


-- ---------------------------------------------------------------------
-- 2) Roll rate özeti
--    Kova sırası etiketin ilk karakterinden okunur ('0 - Gecikmesiz' → 0,
--    '6) Kapandı' → 6).
--    Yön:
--      Düzeldi     : sonraki ay gecikmesiz (0)       [cure]
--      İyileşti    : daha düşük ama gecikmeli kova
--      Aynı kaldı  : aynı kova
--      Kötüleşti   : daha yüksek kova                [roll forward]
--      Kapandı     : kredi tamamlandı
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS metrics.v_roll_ozet;

CREATE VIEW metrics.v_roll_ozet AS
WITH s AS (
    SELECT
        kaynak,
        bu_ay_kova,
        LEFT(bu_ay_kova, 1)::int        AS bu_sira,
        LEFT(sonraki_ay_durum, 1)::int  AS sonraki_sira,
        adet
    FROM metrics.mv_roll_rate
)
SELECT
    kaynak,
    REGEXP_REPLACE(bu_ay_kova, '^[0-9] - ', '')        AS bu_ay_kova,
    bu_sira                                            AS bu_ay_kova_sira,
    CASE
        WHEN sonraki_sira = 6                        THEN 'Kapandı'
        WHEN sonraki_sira = 0 AND bu_sira > 0        THEN 'Düzeldi'
        WHEN sonraki_sira < bu_sira                  THEN 'İyileşti'
        WHEN sonraki_sira = bu_sira                  THEN 'Aynı kaldı'
        ELSE                                              'Kötüleşti'
    END                                                AS yon,
    SUM(adet)                                          AS adet
FROM s
GROUP BY 1, 2, 3, 4;

-- Kontrol (POS): 1-30 gün → Düzeldi ≈ %56,7 ; 61-90 gün → Kötüleşti ≈ %60,7
-- SELECT bu_ay_kova, yon,
--        ROUND(100.0 * adet / SUM(adet) OVER (PARTITION BY bu_ay_kova), 1) AS pay
-- FROM metrics.v_roll_ozet
-- WHERE kaynak = 'Home Credit POS / nakit'
-- ORDER BY bu_ay_kova_sira, yon;
