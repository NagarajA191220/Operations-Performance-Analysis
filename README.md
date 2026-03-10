# 📊 Operations Analytics Dashboard
### Marketing Campaign Analysis — SQL + Python + Plotly

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/YOUR_USERNAME/YOUR_REPO/blob/main/Operations_Analytics_Dashboard.ipynb)

---

## 🔍 Project Overview
End-to-end operational analytics project on 6,000 marketing campaign records (2009–2011).  
Demonstrates skills directly aligned with **Amazon Business Analyst** requirements.

## 📁 Files
| File | Description |
|------|-------------|
| `Operations_Analytics_Dashboard.ipynb` | Full analysis notebook with 11 interactive Plotly charts |
| `sql_queries.sql` | All SQL queries (SQLite / PostgreSQL / AWS Redshift compatible) |
| `test.csv` | Dataset — 6,000 campaign records |

## 📈 What's Analysed
- **Monthly & weekly order trends** — seasonality, MoM growth rates
- **Channel performance** — CTR, CLV, ad spend efficiency, ROI proxy
- **Product category analysis** — CLV ranking, discount anomaly detection
- **Customer segment breakdown** — Premium vs Standard vs Budget CLV
- **Data quality audit** — missing fields, outliers, regional coverage gaps

## 🛠 Tech Stack
- **Python** — pandas, numpy (data cleaning)
- **SQL** — SQLite in-memory DB via `sqlite3` (all queries re-usable on Redshift)
- **Plotly** — 11 interactive charts including bubble charts, heatmaps, dual-axis plots
- **Google Colab** — zero setup, runs in browser

## 🚀 How to Run

### Option A — Google Colab (recommended)
1. Upload `test.csv` and `Operations_Analytics_Dashboard.ipynb` to Colab
2. Run all cells (`Runtime → Run all`)

### Option B — Kaggle Notebook
1. Create a new notebook, upload `test.csv` as a dataset
2. Upload `Operations_Analytics_Dashboard.ipynb`
3. Change file path in Cell 1 to `/kaggle/input/your-dataset/test.csv`

### Option C — Local
```bash
pip install pandas numpy plotly nbformat
jupyter notebook Operations_Analytics_Dashboard.ipynb
```

## 💡 Key Findings
| Finding | Metric |
|---------|--------|
| Peak month (both years) | November — 432 (2010), 472 (2011) orders |
| Best CLV channel | Search — $12,452 avg CLV |
| Underinvested category | Stationery — highest CLV, low campaign volume |
| Data quality flag | `campaign_duration_days` — 7.5% missing (Critical) |
| Regional gap | North = 96.6% of data — pipeline bias likely |

---
*Built to demonstrate SQL · Python · Plotly dashboarding · Operational metrics framework*
