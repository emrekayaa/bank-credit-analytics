-- =====================================================================
-- metrics.v_segment_temerrut
-- Kaynak: metrics.v_dashboard_musteri
-- Grain: 1 satır = 1 boyut × 1 segment (uzun format)
-- Amaç: Dashboard'daki segment kırılımları (sayfa 1 ve 4).
--
-- Sürüm 2: Kaynak core.musteri yerine v_dashboard_musteri oldu.
--   - Etiketler (Türkçe adlar, bant adları) tek yerde, m03'te tanımlı;
--     iki view farklı isim kullanmaz (tek doğruluk kaynağı).
--   - 7 yeni boyut eklendi: ödeme davranışı, kart kullanımı, kredi açlığı,
--     dış borç, red oranı, çalışma süresi, konut durumu.
--   - segment_etiketi = "Boyut · Segment": farklı boyutlardaki aynı
--     değerler (ör. "Yok") grafikte karışmasın diye.
--
-- Kolonlar:
--   musteri, musteri_payi (boyut içinde %)
--   temerrut_orani (%), genel_orandan_fark (puan)
--   lift = segment oranı / genel oran (1,5 = genelin 1,5 katı riskli)
--   fazla_temerrut = segmentin gerçek temerrüdü − (müşteri × genel oran)
--     Bir boyut içinde toplamı ~0'dır; farklı boyutlar TOPLANMAZ.
--   kucuk_orneklem = 1 → müşteri < 500, oran yorumlanmamalı (varsayım)
--
-- Not: CREATE OR REPLACE VIEW sütun ekleyip çıkaramaz; dosya önce DROP eder.
-- =====================================================================

DROP VIEW IF EXISTS metrics.v_segment_temerrut;

CREATE VIEW metrics.v_segment_temerrut AS
SELECT
    d.boyut,
    d.segment,
    d.boyut || ' · ' || d.segment                                   AS segment_etiketi,
    COUNT(*)                                                        AS musteri,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY d.boyut), 2)
                                                                    AS musteri_payi,
    SUM(t.temerrut)                                                 AS temerrut_sayisi,
    ROUND(100.0 * AVG(t.temerrut), 2)                               AS temerrut_orani,
    ROUND(100.0 * AVG(t.temerrut)
          - 100.0 * SUM(SUM(t.temerrut)) OVER (PARTITION BY d.boyut)
                  / SUM(COUNT(*))        OVER (PARTITION BY d.boyut), 2)
                                                                    AS genel_orandan_fark,
    ROUND(AVG(t.temerrut)
          / (SUM(SUM(t.temerrut)) OVER (PARTITION BY d.boyut)
             / SUM(COUNT(*))      OVER (PARTITION BY d.boyut)), 2)  AS lift,
    ROUND(SUM(t.temerrut)
          - COUNT(*) * SUM(SUM(t.temerrut)) OVER (PARTITION BY d.boyut)
                     / SUM(COUNT(*))        OVER (PARTITION BY d.boyut), 0)
                                                                    AS fazla_temerrut,
    SUM(t.kredi_tutari)                                             AS toplam_kredi_tutari,
    CASE WHEN COUNT(*) < 500 THEN 1 ELSE 0 END                      AS kucuk_orneklem
FROM metrics.v_dashboard_musteri t
CROSS JOIN LATERAL (VALUES
    ('Gelir türü',        t.gelir_turu),
    ('Eğitim',            t.egitim),
    ('Ürün türü',         t.urun_turu),
    ('Medeni durum',      t.medeni_durum),
    ('Cinsiyet',          t.cinsiyet),
    ('Meslek',            t.meslek),
    ('Konut durumu',      t.konut_durumu),
    ('Yaş grubu',         t.yas_grubu),
    ('Gelir dilimi',      t.gelir_dilimi),
    ('Çalışma süresi',    t.calisma_suresi_grubu),
    ('Taksit/gelir',      t.dsr_grubu),
    ('Kredi geçmişi',     t.kredi_gecmisi),
    ('Müşteri tipi',      t.musteri_tipi),
    ('Red oranı',         t.red_orani_grubu),
    ('Ödeme davranışı',   t.odeme_davranisi),
    ('Kart kullanımı',    t.kart_kullanim_grubu),
    ('Kredi açlığı',      t.kredi_acligi_grubu),
    ('Dış borç',          t.dis_borc_grubu)
) AS d(boyut, segment)
GROUP BY d.boyut, d.segment;


-- =====================================================================
-- Kontrol
-- 1) Her boyutta toplam müşteri 307.511 olmalı (18 boyut):
-- SELECT boyut, SUM(musteri) FROM metrics.v_segment_temerrut GROUP BY 1 ORDER BY 1;
--
-- 2) Her boyutta fazla temerrüt toplamı ~0 olmalı:
-- SELECT boyut, SUM(fazla_temerrut) FROM metrics.v_segment_temerrut GROUP BY 1;
--
-- 3) Etkiye göre ilk 10 (yeterli örneklemle):
-- SELECT segment_etiketi, musteri, temerrut_orani, lift, fazla_temerrut
-- FROM metrics.v_segment_temerrut
-- WHERE kucuk_orneklem = 0
-- ORDER BY fazla_temerrut DESC
-- LIMIT 10;
-- =====================================================================