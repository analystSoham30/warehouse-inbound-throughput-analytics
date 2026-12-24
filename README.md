# Warehouse Inbound Throughput & SLA Analytics

![Python](https://img.shields.io/badge/Python-Pandas-3776AB?style=flat-square&logo=python&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-Views%20%26%20SQL-4479A1?style=flat-square&logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-Zero--DAX%20Model-F2C811?style=flat-square&logo=powerbi&logoColor=black)

An end-to-end inbound warehouse analytics case study diagnosing where time, throughput, and scan accuracy break down between **truck gate arrival**, **dock unloading**, **putaway / cross-dock routing**, and **shift execution**.

Using **5,000 inbound deliveries**, **50,000 barcode scans**, and **50 floor workers** across `1–30 October 2026`, this project answers a practical operations question: **why is the facility missing its 4-hour (240-minute) storage putaway SLA on more than 6 out of every 10 eligible items, and where should managers intervene first?**

### Why This Project Matters
Inbound performance drives everything downstream in a fulfilment centre—slow dock clearance backs up yard capacity, delays inventory availability for outbound picking, inflates labour overtime, and hides systemic scan gaps until stock counts fail. This repository transforms raw operational logs into an auditable decision-support system:

* **Python (`Pandas`)** validates raw timestamps, handles anomalies, and produces clean staging datasets.
* **MySQL views** carry all business logic, SLA definitions, bucket sorting, and binary flags upstream so every metric is reusable and easy to audit.
* **Power BI** serves as a clean, **zero-DAX, 3-page executive dashboard** built solely on native aggregations, visual-level filters, and semantic colour coding—easy for operations teams to maintain and refresh.

---

## Dashboard Previews

### 1. Inbound Dock & Arrival Flow
![Inbound Dock & Arrival Flow](assets/01_inbound_dock_flow.png)
*Monitors arrival volume (`06:00–21:00`), dock wait times, unloading duration buckets, and pending incomplete unloads so dock leads can spot gate queues and slow turnaround patterns immediately.*

### 2. Putaway Velocity & Zone SLA Performance
![Putaway Velocity & Zone SLA Performance](assets/02_putaway_zone_sla.png)
*Benchmarks average dock-to-stock cycle time against the 240-minute (4-hour) SLA across Storage A, Storage B, Cross-Dock, and all 24 scan hours, highlighting compliance gaps via a red/amber SLA gauge and constant threshold line.*

### 3. Shift Throughput, Labour & Scan Quality
![Shift Throughput, Labour & Scan Quality](assets/03_shift_labor_scan_quality.png)
*Tracks hourly scan velocity across Morning, Evening, and Night shifts, ranks floor productivity within each shift, and isolates exact missed-scan counts across all four warehouse zones.*

*(No Power BI Desktop? Browse the static export: [powerbi/warehouse_throughput.pdf](powerbi/warehouse_throughput.pdf).)*

---

## Executive KPI Scorecard

| Operational KPI | Actual | Target / Benchmark | Gap / Context |
| :--- | :--- | :--- | :--- |
| **Total Inbound Deliveries** | **5,000** | — | 4,750 completed (95.0%) · 250 pending unloads (5.0%) |
| **Avg Dock Waiting Time** | **65.2 mins** | — | Gate arrival to unload start (`06:00–21:00`) |
| **Avg Unloading Duration** | **103.4 mins** | — | Zero deliveries unloaded in under 30 mins |
| **Avg Dock-to-Stock Time (Storage)** | **272.95 mins** | **240.00 mins** | **+32.95 mins** over 4-hr SLA |
| **Avg Dock-to-Stock Time (Cross-Dock)** | **271.77 mins** | **240.00 mins** | **+31.77 mins** over SLA (only 1.18 mins faster than storage) |
| **4-Hr Storage SLA Compliance** | **37.33%** | **90.00%** | **-52.67 pp** severe breach |
| **Total Assigned Scans** | **50,000** | — | 45,000 valid scans (90.0%) · 5,000 missed scans (10.0%) |
| **Active Workers** | **50** | — | ~1,000 assigned scans/worker across 3 shifts |

---

## Detailed Operational Insights

### 1. Dock & Unloading Bottlenecks Consume ~70% of the SLA Window
* **Zero fast turnarounds:** Out of `5,000` inbound deliveries, **not a single truck** finished unloading in under 30 minutes.
  * **60m+ bucket:** **3,731 deliveries** (`74.6%` of all arrivals; **`78.5%`** of completed unloads)
  * **30–60m bucket:** **1,019 deliveries** (`20.4%` of all arrivals)
  * **Incomplete / pending unloads:** **250 deliveries** (`5.0%`)
* **Chronic queues, not one-off rush hours:** Inbound arrival volume stays relatively steady between roughly **290 and 340 trucks/hour** from `06:00` to `21:00`, and average gate wait time hovers stubbornly between **~63 and ~68 minutes** all day. Because queues never clear between waves, the dock operates near permanent saturation.
* **Shrinking downstream time budget:** Combined average dock wait (**65.2 mins**) plus unloading time (**103.4 mins**) accounts for roughly **168.6 minutes (~2.81 hours)** before freight even clears the dock apron—leaving only **~71.4 minutes** out of the 240-minute SLA budget for staging, internal movement, and final putaway scanning *(indicative stage comparison across delivery vs. scan averages)*.

### 2. Severe, Sustained 4-Hour Storage SLA Breach (37.33% vs. 90.00%)
* **Widespread breach across the clock:** Storage compliance hits just **37.33%**—more than **52 percentage points** below the **90.00%** target—with **18 of 24 hours (75%)** averaging above the 240-minute threshold.
* **Clear intraday pattern:**
  * **Hours `06:00–11:00` (6 compliant hours):** Average dock-to-stock sits below SLA, climbing steadily from **46 mins** (`06:00`) to **217 mins** (`11:00`) as morning volume ramps up.
  * **Hours `12:00–23:00` (12 breach hours):** Once hourly scan volume sustains around **`1,786–2,112` scans/hour**, cycle times breach `240` mins at `12:00` (**247 mins**) and plateau persistently between **268 and 295 mins** through midnight.
  * **Hours `00:00–05:00` (6 overnight breach hours):** Cycle times stay elevated (**324 to 494 mins**) as late-night backlog clears on shrinking scan throughput. *(See Data Quality Notes below for low-sample-size volatility at hours 5–6.)*

### 3. No Meaningful Cross-Dock Speed Advantage
* Cross-dock operations are designed to bypass bulk putaway queues and move fast-turn freight directly toward outbound staging. Here, **that advantage has effectively disappeared**:
  * **Storage B:** **273.41 mins** (`+33.41` vs. SLA)
  * **Storage A:** **272.49 mins** (`+32.49` vs. SLA)
  * **Cross-Dock:** **271.77 mins** (`+31.77` vs. SLA)
* The spread between the fastest and slowest zone is only **1.64 minutes**—and cross-dock beats the storage average (**272.95 mins**) by just **1.18 minutes**. This strongly suggests that cross-dock freight is getting trapped in the same upstream unloading/staging bottleneck as regular storage stock rather than moving through an isolated express lane.

### 4. Systemic, Floor-Wide Missed Scan Rate (10.0%)
* **5,000 out of 50,000 scans (10.0%)** fail to register cleanly across the month. Rather than clustering in one problem aisle or shift, missed scans are spread almost identically across all four zones (`~12.4K–12.6K` total scans each):
  * **Storage B:** **1,263** missed scans (`25.3%` of all errors)
  * **Cross-Dock:** **1,255** missed scans (`25.1%`)
  * **Receiving:** **1,245** missed scans (`24.9%`)
  * **Storage A:** **1,237** missed scans (`24.7%`)
* A spread of just **26 scans** between the highest and lowest zone rules out a localised aisle issue—it signals a **facility-wide process gap** (e.g., inconsistent barcode SOPs, bypassed confirmation scans, or ageing handheld scanners).
* **Balanced individual workload:** Across the 50-worker roster, assigned volume averages **1,000 scans/worker** over the month. On the visible Evening shift leaderboard, individual loads sit tightly between **947 and 1,056 assigned scans** (**867–941 unique deliveries**), indicating workload distribution is largely even rather than skewed toward a handful of overloaded staff.

---

## Actionable Operational Recommendations

1. **Level-Load Inbound Gate Appointments & Unload SOPs *(Addresses: 65.2m wait, 103.4m unload, 5% incomplete)***
   * Introduce fixed time-slot appointment windows and pre-arrival pallet manifests so dock leads can pre-assign high-load trailers before arrival, cutting wait queues during the continuous `06:00–21:00` arrival window.
   * Split the **60m+** bucket into pallet-count unloading standards (e.g., loose-load vs. palletised targets) and establish an end-of-shift escalation protocol to clear the **250** incomplete carry-over deliveries.

2. **Decouple Cross-Dock Freight Into Dedicated Express Lanes *(Addresses: 271.77m cross-dock parity)***
   * Physically separate express cross-dock receiving doors and staging bays from bulk storage putaway queues so time-sensitive stock bypasses standard receiving bottlenecks and restores a measurable cycle-time gap below the **240-min** SLA.

3. **Add Proactive Aging Alerts Around the 180-Minute Mark *(Addresses: 37.33% SLA compliance, 12:00–23:00 plateau)***
   * Because **12:00–23:00** consistently runs `28–55 mins` above the 4-hour mark, shift from end-of-day SLA reporting to live ageing queues—flagging pallets approaching **180 minutes** post-arrival for priority putaway assignment before they breach SLA.

4. **Standardise Barcode Scanning & Audit Handheld Scanners *(Addresses: 10.0% / 5,000 missed scans)***
   * With errors uniform across every zone (`1,237–1,263`), avoid targeting a single aisle. Instead, roll out mandatory scan-gate prompts between unloading and putaway, run weekly scanner battery/optics audits across all shifts, and track missed-scan rate as a shared floor-quality KPI.

---

## Architecture & Technical Decisions

### Upstream SQL Views + Zero-DAX Power BI Model
Rather than hiding transformation logic inside complex DAX formulas, row-level calculations and binary SLA flags are engineered once in MySQL views. Power BI connects directly to these views and relies exclusively on native aggregations (`Average`, `Sum`, `Count`, `Distinct Count`) plus visual-level filters—delivering faster refresh performance, simpler maintenance, and transparent numbers that match SQL outputs directly.

![Power BI Data Model Schema](assets/data_model_schema.png)

| View | Row Grain | Key Engineered Columns |
| :--- | :--- | :--- |
| `deliveries_vw` | 1 row per delivery (`5,000`) | Dock waiting time, unload duration, `unload_bucket` (with logical sort order), total scanned items, `total_clearance_hours` |
| `scans_vw` | 1 row per scan (`50,000`) | `scan_hour`, `putaway_path` (`storage`, `cross-dock`, `receiving`), `dock_to_stock_mins`, `missed_scan` (`1/0`), `is_storage_sla_met` (`1/0`) |
| `workers_vw` | 1 row per worker (`50`) | Worker roster and shift mapping (`Morning`, `Evening`, `Night`) |

*(Using `1/0` binary flags lets Power BI compute exact percentages—such as **4-Hr Storage SLA Compliance %** via `Average` of `is_storage_sla_met` formatted as `%`—without writing a single line of DAX.)*

### Dashboard UX & Design Standards
* **Global vs. Local Slicers:** `Truck arrival date` is synced and visible across all three pages to maintain time-window continuity, while operational slicers (`Unloading status` on Page 1, `Zone` without `Receiving` on Page 2, `Shift` + `Zone` on Page 3) stay local to prevent accidental blank visuals across pages.
* **Semantic Colour Discipline:** Primary blue and navy represent volume and baseline performance; red/amber is reserved strictly for SLA breaches (the **37.33%** compliance gauge and the **240-min** dashed threshold line).
* **Axis Integrity:** Primary volume bars start at `0`, hourly axes use **Categorical** ordering (`0–23` / `6–21`) so no hours are skipped, and rounding (`None` display units on exact counts) prevents conflicting totals across cards and charts.

### End-to-End Pipeline
1. **Python — [python/data_cleaning_and_eda.ipynb](python/data_cleaning_and_eda.ipynb):** Loads raw CSVs from `data/raw/`, validates data types, nulls, and timestamp sequencing, performs exploratory checks, and exports cleaned CSVs to `data/cleaned/`.
2. **MySQL — `sql/`:**
   * [sql/01_views_engineering.sql](sql/01_views_engineering.sql): Builds `deliveries_vw`, `scans_vw`, and `workers_vw`.
   * [sql/02_business_questions.sql](sql/02_business_questions.sql): Answers **12 operational SQL business questions** covering arrival congestion, unload duration buckets, dock-to-stock cycle times, cross-dock vs. storage comparison, 4-hour SLA compliance, shift throughput, worker rankings, and missed scan rates.
3. **Power BI — `powerbi/`:** Interactive 3-page report ([powerbi/warehouse_throughput.pbix](powerbi/warehouse_throughput.pbix)) plus a static viewer copy ([powerbi/warehouse_throughput.pdf](powerbi/warehouse_throughput.pdf)).

---

## Repository Structure

```text
warehouse-inbound-throughput-analytics/
├── README.md
├── assets/
│   ├── 01_inbound_dock_flow.png
│   ├── 02_putaway_zone_sla.png
│   ├── 03_shift_labor_scan_quality.png
│   └── data_model_schema.png
├── data/
│   ├── raw/                        # Original source CSVs before cleaning
│   │   ├── deliveries.csv
│   │   ├── scans.csv
│   │   └── workers.csv
│   └── cleaned/                    # Cleaned CSVs ready for MySQL import
│       ├── df_deliveries_clean.csv
│       ├── df_scans_clean.csv
│       └── df_workers.csv
├── python/
│   └── data_cleaning_and_eda.ipynb # Cleaning workflow, validation & EDA
├── sql/
│   ├── 01_views_engineering.sql    # deliveries_vw, scans_vw, workers_vw
│   └── 02_business_questions.sql   # 12 commented SQL business queries
└── powerbi/
    ├── warehouse_throughput.pbix   # Live Power BI Desktop report
    └── warehouse_throughput.pdf    # Static 3-page PDF export
```

---

## Data Quality Notes & Assumptions

* **Hours `05:00–06:00` Volatility (Small Sample Size):** Average dock-to-stock time jumps sharply to **494 mins** at hour `5` and drops to **46 mins** at hour `6`. Because hourly scan volume drops to minimal levels at both hours (`~10–14` scans per shift), this swing reflects **low-sample-size noise** rather than a real shift turnaround—a critical distinction when briefing operations teams.
* **Tight Shift Overlap (`13:00–22:00`):** `Morning`, `Evening`, and `Night` shifts track tightly around **`856–1,030` scans/hour** per shift across afternoon and evening hours. This reflects how shift labels were assigned in the underlying dataset rather than conventional staggered handoff blocks, so shift curves should not be interpreted as real-world shift-change dips.
* **Strict SLA Denominator Control:** Storage SLA compliance (**37.33%**) filters strictly to `putaway_path = 'storage'` and `unload_status = 'complete'` so non-storage scans and unfinished trucks do not distort the SLA metric.
* **Dataset Source:** `<Add source link or note confirming synthetic warehouse operations dataset>`

---

## How to Reproduce

1. Clone this repository and either import the ready-to-use files from [`data/cleaned/`](data/cleaned/) directly into a local MySQL database (e.g., `warehouse_db`), or re-run [python/data_cleaning_and_eda.ipynb](python/data_cleaning_and_eda.ipynb) starting from [`data/raw/`](data/raw/) to regenerate the cleaned CSVs.
2. Run [sql/01_views_engineering.sql](sql/01_views_engineering.sql) to create `deliveries_vw`, `scans_vw`, and `workers_vw`, then execute [sql/02_business_questions.sql](sql/02_business_questions.sql) to reproduce all 12 SQL outputs.
3. Open [powerbi/warehouse_throughput.pbix](powerbi/warehouse_throughput.pbix) in Power BI Desktop, update the MySQL server/database credentials under **Transform data → Data source settings**, and click **Refresh**—or view [powerbi/warehouse_throughput.pdf](powerbi/warehouse_throughput.pdf) directly without Power BI.

---

## Author

**Soham Barve**  
Supply Chain & Data Analytics · Operations Management (PGDM)  
[GitHub](https://github.com/analystSoham30) · [LinkedIn](www.linkedin.com/in/soham-barve) · [Email](mailto:<barvesoham@gmail.com>)
