# Australian Insurance Performance Dashboard 📊

## 📌 Overview

This project looks at how profitable general insurance is in Australia. It uses public data from APRA, the insurance regulator. The data covers 11 quarters, from December 2023 to June 2026.

**Tools:** Power BI (Power Query, DAX), SQL (MariaDB), Python (pandas)

![Overview](images/1_overview.png)

## ✨ Features

- Star schema with 3 dimension tables and 2 fact tables
- 5 report pages with slicers
- "What if claims rise by X%" slider
- Classes ranked by how much their loss ratio moves
- Data quality page for masked values
- 8 SQL queries with JOIN, CTE, CASE and window functions

## 🔑 Main results (direct insurance)

| Measure | Result |
|---|---|
| Insurance revenue | $187.9bn |
| Loss ratio | 64.8% |
| Combined ratio | 81.4% |
| Queensland Householders, storm season | 172% loss ratio |
| Queensland Householders, cool season | 30% loss ratio |
| Combined ratio if claims rise by 10% | 88.0% |

## 📄 Pages

1. **Overview** - main numbers and trend
2. **Storm Season by State** - storm quarters (Dec, Mar) and cool quarters (Jun, Sep)
3. **Class Risk** - what if slider, and classes ranked by how much the loss ratio moves
4. **Underwriting Watchlist** - High, Medium or Low for each class
5. **Data Quality** - share of masked values

![Storm season](images/2_storm_season.png)
![Class risk](images/3_class_risk.png)
![Watchlist](images/4_watchlist.png)
![Data quality](images/5_data_quality.png)

## ⚙️ Rules used

- Masked values (`*`) become null, not 0.
- Ratio = total claims / total revenue. It is never an average of ratios.
- Revenue is left out when the matching claim or expense is masked.
- National and state rows are in two separate tables, so they are not added together.
- Costs are multiplied by -1, because APRA shows them as minus numbers.
- The watchlist rule is a simple rule made for this project. It is not an APRA or industry rule.

## 📂 Project structure

```
├── data
│   ├── raw            original APRA file (not changed)
│   └── clean          clean CSV files and check results
├── python
│   ├── 01_clean_data.py
│   ├── 02_check_data.py
│   └── requirements.txt
├── sql
│   ├── 01_create_tables.sql
│   ├── 02_load_data.sql                (MySQL command line)
│   ├── 02b_load_data_phpmyadmin.sql    (phpMyAdmin)
│   ├── 03_queries.sql
│   └── query_results.txt
├── powerbi
│   ├── Insurance_Dashboard.pbix
│   ├── dax_measures.txt
│   ├── power_query.txt
│   └── theme_basic_purple.json
├── images             screenshots of every page
└── README.md
```

## 🛠️ Installation

You need Python 3.10 or newer, Power BI Desktop (Windows), and MariaDB or MySQL 8 (XAMPP is fine).

```
git clone https://github.com/shivv-14/tryone.git insurance-dashboard
cd insurance-dashboard
pip install -r python/requirements.txt
```

## ▶️ How to run

**1. Python** (from the project folder)

```
python python/01_clean_data.py
python python/02_check_data.py
```

**2. SQL with XAMPP:** open phpMyAdmin and import `sql/01_create_tables.sql`, then `sql/02b_load_data_phpmyadmin.sql`. Then paste the 8 queries from `sql/03_queries.sql` in the SQL tab, one by one.

For the MySQL command line, use `sql/02_load_data.sql` and change the folder path in it first.

**3. Power BI:** open `powerbi/Insurance_Dashboard.pbix`. The data is already inside. To refresh it, go to Transform data > Edit parameters, change `ProjectFolder` to your folder (end it with `\`), then press Refresh.

The SQL was tested on MariaDB 10.11.

## ⚠️ Limitations

- Only 11 quarters. FY2024 has only 3 quarters.
- Ratios are before reinsurance.
- 5.8% of the values used are masked.
- States have revenue and claims only, so there is no combined ratio by state.
- The what if slider changes claims only. Everything else stays the same.

## 🙏 Credits

- **Data:** Australian Prudential Regulation Authority (APRA), [Quarterly general insurance performance statistics](https://www.apra.gov.au/quarterly-general-insurance-performance-statistics), September 2023 to June 2026, [CC BY 3.0 AU](http://creativecommons.org/licenses/by/3.0/au/). The data was cleaned and changed as described above. APRA does not endorse this project.
- **Original project used as a reference:** [duogvuu/apra-general-insurance-dashboard](https://github.com/duogvuu/apra-general-insurance-dashboard). The idea and the main ratio rules come from there. The code, SQL, DAX and page layouts here were written new.
- **AI assistance:** this project was built with AI assistance (Claude). AI wrote most of the code and built the report from my instructions.

## 👨‍💻 Author

**Brungi Shiva Ganesh**
