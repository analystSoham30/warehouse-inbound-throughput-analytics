# warehouse-inbound-throughput-analytics
End-to-end warehouse inbound analytics (Python, MySQL, Power BI) analysing dock congestion, 4-hour putaway SLA compliance (37.33%), and scan quality across 50,000 scans.

# Warehouse Inbound Throughput & SLA Analytics

![Python](https://img.shields.io/badge/Python-Pandas-3776AB?style=flat-square&logo=python&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-Views%20%26%20SQL-4479A1?style=flat-square&logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-Zero--DAX%20Model-F2C811?style=flat-square&logo=powerbi&logoColor=black)

An end-to-end inbound warehouse analytics case study diagnosing dock congestion, unloading bottlenecks, 4-hour storage SLA compliance, and barcode scan quality across **5,000 deliveries**, **50,000 scans**, and **50 workers** (`1–30 October 2026`).

All row-level transformations and SLA flags are engineered upstream in **MySQL views**, powering a lightweight, **zero-DAX 3-page Power BI dashboard** built strictly on native aggregations and visual-level filters.

---

## Dashboard Previews

### 1. Inbound Dock & Arrival Flow
![Inbound Dock & Arrival Flow](./assets/01_inbound_dock_flow.png)
*Tracks arrival volume, dock wait times, unloading duration buckets, and incomplete truck status to isolate gate bottlenecks.*

### 2. Putaway Velocity & Zone SLA Performance
![Putaway Velocity & Zone SLA Performance](./assets/02_putaway_zone_sla.png)
*Benchmarks dock-to-stock cycle time against the 240-minute (4-hour) SLA across zones and hours of day, comparing storage vs. cross-dock lanes.*

### 3. Shift Throughput, Labour & Scan Quality
![Shift Throughput, Labour & Scan Quality](./assets/03_shift_labor_scan_quality.png)
*Monitors shift-wise hourly scan velocity, individual worker productivity leaderboards, and missed scan distribution across warehouse zones.*

---

## Executive Summary & Key Findings

| Metric | Value | Benchmark / Context |
| :--- | :--- | :--- |
| Total Deliveries | **5,000** | 4,750 completed (95%) · 250 incomplete (5%) |
| Avg Dock Waiting Time | **65.15 mins** | Gate arrival to unload start |
| Avg Unloading Duration | **103.40 mins** | Zero completed deliveries under 30 mins |
| Avg Dock-to-Stock Time | **272.27 mins** | +32.27 mins over the 240-min SLA |
| Avg Cross-Dock Time | **271.77 mins** | Virtually flat vs. storage putaway |
| 4-Hr Storage SLA Compliance | **37.33%** | Target: **90.00%** (-52.67 pp shortfall) |
| Missed Scan Rate | **10.0%** | 5,000 missed out of 50,000 total scans |

* **Heavy Inbound & Unloading Bottleneck:** Trucks wait an average of **65.15 mins** before unloading begins and spend **103.40 mins** at the dock. Roughly **3.7K** deliveries take **60+ mins** to unload, **1.0K** fall in **30–60 mins**, and **250 (5%)** remain incomplete—with zero deliveries completing under 30 mins.
* **Widespread 4-Hour Storage SLA Breach:** Storage SLA compliance sits at **37.33%** against a **90.00%** target. Across the 24-hour clock, **18 of 24 hours** (hours `0–5` and `12–23`) exceed the **240-minute** dock-to-stock threshold.
* **No Cross-Dock Speed Advantage:** Cross-dock routing (**271.77 mins**) moves at virtually the exact same pace as **Storage A (272.49 mins)** and **Storage B (273.41 mins)**, showing that fast-turn freight is being slowed down by the same receiving/staging queue as bulk storage.
* **Systemic, Facility-Wide Scan Errors:** **5,000 missed scans (10.0%)** are spread evenly across every zone—**Cross-Dock (`1.3K` / `12.6K` total)**, **Receiving (`1.2K` / `12.5K`)**, **Storage B (`1.3K` / `12.4K`)**, and **Storage A (`1.2K` / `12.4K`)**—pointing to a floor-wide process or barcode SOP gap rather than a single zone defect.

---

## Actionable Recommendations

1. **Stagger Inbound Dock Scheduling & Split Unload Targets:** Shift peak arrivals out of congested windows to cut the **65.15-min** average wait, and introduce tiered unloading SOPs (e.g., pallet-count time bands) to move deliveries out of the **60m+** bucket and clear the **5%** incomplete backlog.
2. **Create Dedicated Express Cross-Dock Lanes:** Physically decouple cross-dock staging from regular storage putaway queues so time-sensitive freight consistently beats the **240-min** benchmark rather than tracking **~272 mins** alongside Storage A and B.
3. **Standardise Barcode Scanning SOPs & Hardware Checks:** Because missed scans sit evenly at **~10%** across all four zones, deploy mandatory dock-to-zone scan checkpoints and routine handheld scanner audits across all shifts to recover scan integrity.

---

## Architecture & Technical Approach

### Upstream SQL Views + Zero-DAX Power BI Model
Rather than burying business logic inside complex DAX measures, row-level transformations and binary SLA flags are engineered once in MySQL views. Power BI connects directly to these views and relies purely on native aggregations (`Average`, `Sum`, `Count`, `Distinct Count`) plus visual-level filters—making every KPI transparent, fast to refresh, and easy to audit.

![Power BI Data Model Schema](./assets/data_model_schema.png)

| View | Grain | Key Engineered Columns |
| :--- | :--- | :--- |
| `deliveries_vw` | 1 row per delivery (`5,000`) | Dock waiting time, unload duration (mins), `unload_bucket` with logical sort order |
| `scans_vw` | 1 row per scan (`50,000`) | `scan_hour`, `putaway_path` (`storage`, `cross-dock`, `receiving`), `dock_to_stock_mins`, `missed_scan` (`1/0`), `is_storage_sla_met` (`1/0`) |
| `workers_vw` | 1 row per worker (`50`) | Worker roster and shift mapping (`Morning`, `Evening`, `Night`) |

*(Note: Using `1/0` binary flags lets Power BI compute exact rates—like `is_storage_sla_met` compliance % and `missed_scan` rate %—using simple **Average** formatted as Percentage, with zero DAX.)*

### Workflow Pipeline
1. **Python (`python/data_cleaning_and_eda.ipynb`):** Cleaned raw operational logs into 3 validated source tables (`df_deliveries_clean`, `df_scans_clean`, `df_workers`), verified timestamps/nulls, and performed exploratory checks.
2. **MySQL (`sql/`):**
   * `01_views_engineering.sql` — Builds `deliveries_vw`, `scans_vw`, and `workers_vw`.
   * `02_business_questions.sql` — Solves **12 core business questions** spanning inbound arrival congestion, unloading duration buckets, dock-to-stock velocity, cross-dock vs. storage routing, 4-hour SLA compliance, shift throughput, worker leaderboards, and missed scan quality.
3. **Power BI (`powerbi/`):** Connects to MySQL views with a synced global **Truck Arrival Date** slicer across all three pages and page-specific operational slicers (`Unload Status`, `Zone`, `Shift`).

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
│   └── data_dictionary.md          # Table grain, column definitions, and SLA logic
├── python/
│   └── data_cleaning_and_eda.ipynb # Cleaning workflow and validation checks
├── sql/
│   ├── 01_views_engineering.sql    # deliveries_vw, scans_vw, workers_vw
│   └── 02_business_questions.sql   # 12 commented SQL business queries
└── powerbi/
    ├── warehouse_throughput.pbix
    └── warehouse_throughput.pdf    # Static 3-page export for non-Power BI viewers
