# Australian Airline Operations Analytics

An end-to-end portfolio project analysing Australian airline on-time performance, cancellations, delays, routes and historical operational trends.

The project was designed to demonstrate a practical analytics workflow: inspect a real-world workbook, assess data quality, prepare SQL-ready data, build a relational model, and communicate findings through an interactive Power BI report.

## Business problem

Airline operations teams need to understand where punctuality and reliability are weakest. This project investigates questions such as:

- How do airlines compare on arrival and departure punctuality?
- Which airlines and routes have higher cancellation rates?
- How does operational performance change over time?
- Are there recurring monthly or seasonal patterns?
- Which high-volume routes may require further investigation?

## Objectives

- Establish a reliable view of historical airline operational performance.
- Identify and document source-data quality issues before analysis.
- Preserve meaningful cancellation records rather than treating every missing percentage as bad data.
- Prepare a clean hand-off from Python into SQL and Power BI.
- Build an executive-friendly dashboard for comparison and trend analysis.

## Data source and coverage

The source is an Australian Government Bureau of Infrastructure, Transport and Regional Economics (BITRE) airline on-time performance Excel workbook.

The workbook contains a combined `2023-26 OTP` sheet and annual sheets from `2022` through `2010`. The inspected reporting coverage runs from 2010 to October 2026 and contains 202 unique reporting months.

The main source fields include:

- `Route`
- `Departing Port`
- `Arriving Port`
- `Airline`
- `Month`
- `Sectors Scheduled`
- `Sectors Flown`
- `Cancellations`
- `Departures On Time`
- `Arrivals On Time`
- `Departures Delayed`
- `Arrivals Delayed`
- Published on-time and cancellation percentages

## Tools

- Python and pandas for workbook inspection, profiling and minimal preparation
- MySQL Workbench for database setup, staging and validation
- Power BI Desktop for Power Query, modelling, DAX measures and reporting
- GitHub for portfolio documentation and version control

## Methodology

```text
BITRE Excel workbook
        ↓
Python inspection and data-quality review
        ↓
Minimal preparation and SQL-ready CSV export
        ↓
MySQL staging and relational model
        ↓
Power BI import, Power Query cleanup and relationships
        ↓
DAX measures and interactive report
```

### 1. Workbook inspection

Python was used to inspect the workbook sheets, row counts, columns, data types and reporting-period coverage. The workbook structure was reviewed before any records were removed or transformed.

### 2. Data-quality assessment

The initial checks examined:

- Missing values
- Completely empty rows
- Explanatory-note rows
- Duplicate records and potential duplicate keys
- Percentage values outside the expected 0–100 range
- Date coverage across sheets
- Reconciliation between scheduled, flown and cancelled sectors

### 3. Cleaning decisions

The data-quality review identified 60 incomplete rows. These were classified rather than removed automatically.

| Record type | Treatment | Reason |
|---|---|---|
| Completely blank rows | Removed from the operational export | They contain no analytical information |
| Explanatory notes | Kept separately for review, excluded from operational data | They describe revisions or reporting context rather than flights |
| Fully cancelled records | Retained | They represent real operational disruption |
| Missing OTP percentages when no flights operated | Retained as missing | An undefined percentage is different from a zero percentage |
| Potential duplicates | Investigated before removal | Matching route, airline and month alone does not prove the records are duplicates |

The duplicate check surfaced the two completely blank rows rather than two confirmed duplicate flight records.

Airline and route aggregate entries such as `All Airlines` and `All Routes` were excluded from the Power BI analytical model to avoid double-counting the individual records.

### 4. Python preparation and export

Python was deliberately kept concise. It was used to:

- Remove completely empty rows and columns
- Separate rows without a valid month into a review file
- Parse the reporting month
- Standardise field names for SQL loading
- Preserve `source_sheet` for traceability
- Export a combined operational CSV and sheet-level CSV files

Analytical transformations and business metrics were kept out of Python so they could be handled in SQL or Power BI.

### 5. SQL component

The SQL workflow is organised around:

- A staging table for the prepared CSV
- Data-quality and reconciliation checks
- Date, airline, airport and route dimensions
- A fact table at the airline–route–month grain
- Validation of row counts and totals before reporting

The SQL script is intended to be run in the user's local MySQL environment. Confirm the final database name, import path, execution status and any local data-quality decisions before publishing the repository as a fully reproducible SQL project.

### 6. Power BI component

The Power BI report uses a dimensional model with airline, date, route and airport lookup tables connected to the airline performance fact table.

Power Query was used for final presentation-oriented cleanup, including standardising airline names and excluding aggregate rows. DAX measures were created for scheduled sectors, cancellations, cancellation rate, arrival OTP, departure OTP and trend comparisons.

Before publishing, document the final Power BI relationship diagram and the exact DAX definitions used in the `.pbix` file or a separate methodology document.

## Dashboard pages

### Executive Summary

The executive page provides a high-level view of:

- Scheduled flights
- Arrival and departure OTP
- Cancellation rate
- Airline comparisons
- High-volume routes requiring attention

![Executive Summary](images/executive-summary.png)

### Airline Performance

The airline page compares carriers using:

- Arrival OTP
- Departure OTP
- Cancellation rate
- Scheduled-sector volume
- Airline-level performance attention areas

![Airline Performance](images/airline-performance.png)

### Performance Trends 2026

The trends page examines:

- Historical cancellation-rate movement
- Current 2026 performance
- Monthly high and low cancellation periods
- Longer-term trend comparisons
- A forecast visual shown in the report

The forecasting method, training period and uncertainty calculation are not documented here because they have not been independently verified. They should be added before describing the forecast as a formal modelling result.

![Performance Trends](images/performance-trends.png)

## Dashboard-reported observations

The following figures are read from the supplied dashboard screenshots. They are snapshot values and depend on the report's current filters and data refresh.

- The Executive Summary reports approximately 7 million scheduled flights.
- The Executive Summary reports 78.91% arrival OTP, 79.82% departure OTP and a 2.76% cancellation rate.
- The Executive Summary ranks Regional Express, Qantas and Virgin Australia as the top three airlines by displayed arrival OTP: 84.56%, 80.34% and 79.27%, respectively.
- The Performance Trends page reports a 1.82% cancellation rate for October 2026.
- The Performance Trends page identifies March as the highest-cancellation month and August as the lowest-cancellation month in 2026.
- The annual chart shows the highest displayed cancellation rate in 2021 at approximately 12.30%, followed by lower displayed rates in later years.

These observations describe patterns visible in the report; they do not establish causation or explain why performance changed.

## Limitations

- The source is aggregated operational reporting rather than flight-level data.
- The workbook contains explanatory notes and reporting revisions that require interpretation.
- Some OTP percentages are undefined when no flights operated.
- 2026 is a partial reporting period through October in the inspected workbook.
- Published percentages may use specific source definitions and denominators; derived rates should be calculated from appropriate counts.
- The dataset does not contain every operational factor needed to explain cancellations or delays, such as weather, aircraft rotations, crew availability or disruption cause.
- The Power BI forecast visual requires separate documentation of its method and assumptions.
- The project intentionally excludes a machine-learning component. Predictive modelling is reserved for a separate project.

## Reproducibility

1. Obtain the BITRE Excel workbook and place it in a local data folder.
2. Open the Python notebook and update the local workbook path.
3. Run the inspection and data-quality cells in order.
4. Review missing rows, notes, percentage checks and potential duplicates.
5. Run the preparation and export cells to create the SQL-ready CSV files.
6. Open the SQL workflow in MySQL Workbench and update the local CSV import path.
7. Run the staging and validation sections before loading the dimensional model.
8. Connect Power BI to the validated MySQL tables.
9. Review Power Query transformations, relationships, measures, slicers and bookmarks.
10. Refresh the report and confirm that totals match the validated source outputs.

Do not commit credentials, local file paths, database passwords or sensitive connection details.

## Suggested repository structure

```text
australian-airline-operations-analytics/
├── README.md
├── data/
│   └── README.md
├── python/
│   └── airline_otp_sql_ready_template.ipynb
├── sql/
│   └── airline_otp_mysql_workflow.sql
├── powerbi/
│   └── airline_operations_dashboard.pbix
├── images/
│   ├── executive-summary.png
│   ├── airline-performance.png
│   └── performance-trends.png
└── docs/
    └── methodology.md
```

Only include files that have been tested and that you are permitted to redistribute. If the original workbook cannot be redistributed, include source instructions and the data dictionary instead of the raw file.

## Future improvements

- Add a formal data dictionary with source definitions and denominators.
- Document the final SQL execution results and schema diagram.
- Document the Power BI relationships and final DAX measures.
- Add a repeatable refresh process for new monthly workbook releases.
- Add route-volume thresholds and confidence caveats to performance comparisons.
- Investigate the operational causes behind major cancellation and punctuality changes.
- Build a separate machine-learning project using an appropriate prediction question and evaluation design.

## Project status

The workbook inspection, data-quality investigation, Python preparation, Power BI report pages and dashboard documentation structure are complete. The repository should be refreshed with the final tested SQL scripts, `.pbix` file, screenshots and any required source-attribution notes before publication.
