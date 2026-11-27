# Bank Credit Analytics · Banka Kredi Analitiği

**[English](#english) · [Türkçe](#türkçe)**

![Executive Summary](docs/img/p1_yonetici_ozeti.png)

---

## English

End-to-end credit risk analytics project on **real banking data** (Home Credit Default Risk, 300K+ customers). Raw CSVs are loaded into PostgreSQL, cleaned through layered SQL models, and served to a 5-page Tableau dashboard. This project is the data-analyst half of the repo. A data-science project (default model, expected loss, LLM credit-analyst agent) builds on it next.

### Dataset

| Table | Rows | Content |
|---|---|---|
| application | 307,511 | Loan applications + default flag (target) |
| previous_application | 1.67M | Previous applications at Home Credit |
| bureau / bureau_balance | 1.7M / 27M | Credit bureau loans and monthly status |
| installments_payments | 13.6M | Installment payment history |
| pos_cash_balance / credit_card_balance | 10M / 3.8M | Monthly POS-cash and credit-card balances |

Source: [Kaggle · Home Credit Default Risk](https://www.kaggle.com/competitions/home-credit-default-risk). The data itself is not committed (see `.gitignore`).

### Architecture

```
CSV ──► raw (all TEXT) ──► staging (types, placeholders → NULL + flags)
                              │
                              ▼
                      core (customer-level summaries, customer 360)
                              │
                              ▼
                      metrics (views / materialized views) ──► CSV ──► Tableau
```

| Folder | What is inside |
|---|---|
| `scripts/load_raw.py` | Loads the CSVs into `raw` with `COPY` |
| `sql/00_exploration` | First look at every table |
| `sql/01_staging` | Type casting, placeholder handling (`365243` → NULL), profiling |
| `sql/02_core` | Per-customer summaries of 5 source tables → `core.musteri` |
| `sql/03_metrics` | Dashboard views: KPIs, segment default rates, funnel, DPD, roll rate, data quality |
| `scripts/export_tableau.sh` | Exports the metric views to CSV for Tableau |
| `docs/data_model.md` | Data model and grain notes |

Tech: PostgreSQL, SQL (window functions, `LATERAL`, `FILTER`, materialized views), Python, Tableau Public.

### Dashboard

**1 · Executive Summary**: How is the portfolio doing?
KPIs, default rate by income type and credit history, the segments that produce the most excess defaults, and the riskiest segments by lift.

**2 · Risk Segments**: Where is the risk concentrated?
![Risk Segments](docs/img/p2_risk_segmentleri.png)
Pick one of 18 dimensions to see each segment's share, excess defaults and default rate. The bubble chart places every segment by size and lift.

**3 · Application Funnel**: How did past applications end, and why were they rejected?
![Application Funnel](docs/img/p3_basvuru_hunisi.png)

**4 · Payment Behaviour**: How late are loans, and how does delinquency move?
![Payment Behaviour](docs/img/p4_odeme_davranisi.png)

**5 · Data Quality & Methodology**: Every issue found, its share of rows, and the decision taken.
![Data Quality](docs/img/p5_veri_kalitesi.png)

### Key findings

- **Default rate is 8.07% by count and 7.52% by amount.** Defaulters borrow slightly smaller amounts.
- **Thin-file customers are riskier.** 14% of customers have no bureau record, and their default rate is 10.12% vs 7.73%.
- **Behaviour beats demographics.** The highest-lift segments are card utilisation ≥ 90% (2.11×), past rejection rate ≥ 50% (1.71×) and 3+ new loans (1.62×). Among demographic segments only unskilled labourers come close (2.12×).
- **Big segments drive the losses.** Salaried employees (+2,406), men (+2,174) and ages 25–34 (+1,884) produce the most excess defaults.
- **Approval policy has tightened.** The decision-based approval rate fell from about 86% to 63% in the last year. Cash loans are the most selective product (65%).
- **60 days past due is the point of no return.** 57% of 1–30 DPD loans cure next month, but 61% of 61–90 DPD loans and 81% of 91–120 DPD loans roll forward.
- **Data quality is documented, not hidden.** Interest rate is 99.6% missing, 55% of bureau loans have no monthly history, and 18% of `days_employed` values are a placeholder.

### Reproduce

```bash
python scripts/load_raw.py                       # CSV → raw
for f in sql/01_staging/stg_*.sql sql/02_core/core_ozet_*.sql sql/02_core/core_musteri.sql; do psql homecredit -f "$f"; done
for m in m01 m03 m02 m04 m05 m06 m07 m08 m09; do psql homecredit -f sql/03_metrics/${m}_*.sql; done
bash scripts/export_tableau.sh                   # → data/tableau/*.csv
```

---

## Türkçe

**Gerçek bankacılık verisi** (Home Credit Default Risk, 300 binden fazla müşteri) üzerinde uçtan uca bir kredi riski analitiği projesi. Ham CSV'ler PostgreSQL'e yüklenir, katmanlı SQL modelleriyle temizlenir ve 5 sayfalık bir Tableau dashboard'una aktarılır. Bu repo'nun veri analisti ayağıdır. Sırada bunun üzerine kurulacak veri bilimi projesi var: temerrüt modeli, beklenen zarar ve LLM tabanlı kredi analisti ajanı.

### Veri seti

| Tablo | Satır | İçerik |
|---|---|---|
| application | 307.511 | Kredi başvuruları + temerrüt etiketi (hedef) |
| previous_application | 1,67 M | Home Credit'e yapılmış önceki başvurular |
| bureau / bureau_balance | 1,7 M / 27 M | Kredi bürosu kayıtları ve aylık durumları |
| installments_payments | 13,6 M | Taksit ödeme geçmişi |
| pos_cash_balance / credit_card_balance | 10 M / 3,8 M | POS-nakit ve kredi kartı aylık bakiyeleri |

Kaynak: [Kaggle · Home Credit Default Risk](https://www.kaggle.com/competitions/home-credit-default-risk). Verinin kendisi repoya eklenmez (`.gitignore`).

### Mimari

```
CSV ──► raw (hepsi TEXT) ──► staging (tipler, yer tutucular → NULL + bayrak)
                                │
                                ▼
                        core (müşteri bazında özetler, müşteri 360)
                                │
                                ▼
                        metrics (view / materialized view) ──► CSV ──► Tableau
```

| Klasör | İçerik |
|---|---|
| `scripts/load_raw.py` | CSV'leri `COPY` ile `raw` şemasına yükler |
| `sql/00_exploration` | Tüm tablolara ilk bakış |
| `sql/01_staging` | Tip dönüşümü, yer tutucu temizliği (`365243` → NULL), profil çıkarma |
| `sql/02_core` | 5 kaynak tablonun müşteri bazında özeti → `core.musteri` |
| `sql/03_metrics` | Dashboard view'ları: KPI, segment temerrüt oranları, huni, DPD, roll rate, veri kalitesi |
| `scripts/export_tableau.sh` | Metrik view'larını Tableau için CSV'ye aktarır |
| `docs/data_model.md` | Veri modeli ve grain notları |

Teknolojiler: PostgreSQL, SQL (window fonksiyonları, `LATERAL`, `FILTER`, materialized view), Python, Tableau Public.

### Dashboard

**1 · Yönetici Özeti**: Portföy genel olarak nasıl?
KPI'lar, gelir türü ve kredi geçmişine göre temerrüt, en çok fazla temerrüt üreten segmentler ve lift'e göre en riskli segmentler.

**2 · Risk Segmentleri**: Risk hangi müşteri gruplarında yoğunlaşıyor?
18 boyuttan biri seçilir; her segmentin payı, fazla temerrüdü ve temerrüt oranı görünür. Balon grafiği tüm segmentleri büyüklük ve lift'e göre yerleştirir.

**3 · Başvuru Hunisi**: Önceki başvurular nasıl sonuçlandı, neden reddedildi?

**4 · Ödeme Davranışı**: Krediler ne kadar gecikiyor, gecikme nasıl ilerliyor?

**5 · Veri Kalitesi ve Metodoloji**: Bulunan her sorun, etkilediği satır oranı ve verilen karar.

(Ekran görüntüleri yukarıdaki İngilizce bölümde.)

### Ana bulgular

- **Temerrüt oranı adet bazında %8,07, tutar bazında %7,52.** Temerrüde düşenler ortalamada biraz daha küçük kredi kullanıyor.
- **Kredi geçmişi olmayanlar daha riskli.** Müşterilerin %14'ünün büro kaydı yok; bu grupta temerrüt %10,12, geçmişi olanlarda %7,73.
- **Davranış demografiden güçlü sinyal veriyor.** Lift'i en yüksek segmentler kart kullanımı %90+ (2,11x), geçmiş red oranı %50+ (1,71x) ve 3+ yeni kredi (1,62x). Demografik segmentlerden yalnızca vasıfsız işçiler (2,12x) bu seviyede.
- **Zararı büyük segmentler üretiyor.** En çok fazla temerrüt maaşlı çalışanlarda (+2.406), erkeklerde (+2.174) ve 25-34 yaş grubunda (+1.884).
- **Onay politikası sıkılaşmış.** Karar bazlı onay oranı son yılda yaklaşık %86'dan %63'e düştü. En seçici ürün nakit kredi (%65).
- **60 gün dönüşü olmayan nokta.** 1-30 gün gecikenlerin %57'si ertesi ay düzeliyor; 61-90 gündekilerin %61'i, 91-120 gündekilerin %81'i bir üst kovaya kayıyor.
- **Veri kalitesi saklanmadı, belgelendi.** Faiz oranı %99,6 boş, büro kredilerinin %55'inin aylık geçmişi yok, `days_employed` değerlerinin %18'i yer tutucu.

### Çalıştırma

```bash
python scripts/load_raw.py                       # CSV → raw
for f in sql/01_staging/stg_*.sql sql/02_core/core_ozet_*.sql sql/02_core/core_musteri.sql; do psql homecredit -f "$f"; done
for m in m01 m03 m02 m04 m05 m06 m07 m08 m09; do psql homecredit -f sql/03_metrics/${m}_*.sql; done   # m02, m03'e bağlı
bash scripts/export_tableau.sh                   # → data/tableau/*.csv
```
