-- Airline On-Time Performance Portfolio Project

-- MySQL Workbench Data transformation and star schema creation
-- ================================================================
-- 1. Create and select the project database
-- ================================================================

CREATE DATABASE IF NOT EXISTS Airline_OTP;
USE Airline_OTP;

-- ================================================================
-- 2. Create the staging table
-- ================================================================
-- The staging table is a landing area for the CSV export from Python.
-- It preserves the prepared source data before modelling and analysis.


DROP TABLE IF EXISTS stg_airline_otp;

CREATE TABLE stg_airline_otp (
    staging_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    route VARCHAR(150),
    departing_port VARCHAR(100),
    arriving_port VARCHAR(100),
    airline VARCHAR(100),
    month DATE,
    sectors_scheduled INT,
    sectors_flown INT,
    cancellations INT,
    departures_on_time INT,
    arrivals_on_time INT,
    departures_delayed INT,
    arrivals_delayed INT,
    ontime_departures_pct DECIMAL(6,3),
    ontime_arrivals_pct DECIMAL(6,3),
    cancellations_pct DECIMAL(6,3),
    source_sheet VARCHAR(50)
);

-- ================================================================
-- 3. Import the combined SQL-ready CSV
-- ================================================================
-- Used Workbench Table Data Import Wizard to load data.

-- ================================================================
-- 4. Inspect the imported data
-- ================================================================
-- confirming that the file loaded correctly before further work.

SELECT COUNT(*) AS staging_row_count
FROM stg_airline_otp;

SELECT
    MIN(month) AS first_month,
    MAX(month) AS last_month,
    COUNT(DISTINCT airline) AS airlines,
    COUNT(DISTINCT route) AS routes
FROM stg_airline_otp;

SELECT *
FROM stg_airline_otp
LIMIT 10;

-- ================================================================
-- 5. Data-quality checks
-- ================================================================
-- Review the results. Do not automatically delete suspicious records.

-- Check missing key fields.
SELECT
    SUM(month IS NULL) AS missing_month,
    SUM(airline IS NULL OR airline = '') AS missing_airline,
    SUM(route IS NULL OR route = '') AS missing_route,
    SUM(departing_port IS NULL OR departing_port = '') AS missing_departing_port,
    SUM(arriving_port IS NULL OR arriving_port = '') AS missing_arriving_port
FROM stg_airline_otp;

-- Check percentages outside the expected 0-100 range.
SELECT *
FROM stg_airline_otp
WHERE ontime_departures_pct NOT BETWEEN 0 AND 100
   OR ontime_arrivals_pct NOT BETWEEN 0 AND 100
   OR cancellations_pct NOT BETWEEN 0 AND 100;

-- Check negative operational values.
SELECT *
FROM stg_airline_otp
WHERE sectors_scheduled < 0
   OR sectors_flown < 0
   OR cancellations < 0
   OR departures_on_time < 0
   OR arrivals_on_time < 0
   OR departures_delayed < 0
   OR arrivals_delayed < 0;

-- Check whether scheduled sectors reconcile with flown sectors and cancellations.
SELECT *
FROM stg_airline_otp
WHERE sectors_scheduled <> sectors_flown + cancellations;

-- Check the expected source grain: one airline, route and month.
-- Shouldnt return and rows
SELECT
    airline,
    route,
    month,
    COUNT(*) AS duplicate_count
FROM stg_airline_otp
GROUP BY airline, route, month
HAVING COUNT(*) > 1;

-- Check negative operational values.
SELECT *
FROM stg_airline_otp
WHERE sectors_scheduled < 0
   OR sectors_flown < 0
   OR cancellations < 0
   OR departures_on_time < 0
   OR arrivals_on_time < 0
   OR departures_delayed < 0
   OR arrivals_delayed < 0;

-- Check whether scheduled sectors reconcile with flown sectors and cancellations.
SELECT *
FROM stg_airline_otp
WHERE sectors_scheduled <> sectors_flown + cancellations;

-- Check the expected source grain: one airline, route and month.
-- If this returns rows, stop and investigate before loading the fact table.
SELECT
    airline,
    route,
    month,
    COUNT(*) AS duplicate_count
FROM stg_airline_otp
GROUP BY airline, route, month
HAVING COUNT(*) > 1;

-- Check negative operational values.
SELECT *
FROM stg_airline_otp
WHERE sectors_scheduled < 0
   OR sectors_flown < 0
   OR cancellations < 0
   OR departures_on_time < 0
   OR arrivals_on_time < 0
   OR departures_delayed < 0
   OR arrivals_delayed < 0;

-- Check whether scheduled sectors reconcile with flown sectors and cancellations.
SELECT *
FROM stg_airline_otp
WHERE sectors_scheduled <> sectors_flown + cancellations;

-- Check the expected source grain: one airline, route and month.
-- If this returns rows, stop and investigate before loading the fact table.
SELECT
    airline,
    route,
    month,
    COUNT(*) AS duplicate_count
FROM stg_airline_otp
GROUP BY airline, route, month
HAVING COUNT(*) > 1;

-- ================================================================
-- 6. Create the dimensional model
-- ================================================================
-- The dimensions describe the data. The fact table stores the measures.

DROP TABLE IF EXISTS fact_airline_otp;
DROP TABLE IF EXISTS dim_route;
DROP TABLE IF EXISTS dim_airport;
DROP TABLE IF EXISTS dim_airline;
DROP TABLE IF EXISTS dim_date;

CREATE TABLE dim_date (
    month_date DATE PRIMARY KEY,
    year_number SMALLINT NOT NULL,
    month_number TINYINT NOT NULL,
    month_name VARCHAR(20) NOT NULL,
    quarter_number TINYINT NOT NULL,
    year_month_label CHAR(7) NOT NULL
);

CREATE TABLE dim_airline (
    airline_key INT AUTO_INCREMENT PRIMARY KEY,
    airline_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE dim_airport (
    airport_key INT AUTO_INCREMENT PRIMARY KEY,
    airport_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE dim_route (
    route_key INT AUTO_INCREMENT PRIMARY KEY,
    route_name VARCHAR(150) NOT NULL,
    departing_airport_key INT NOT NULL,
    arriving_airport_key INT NOT NULL,
    UNIQUE KEY uq_route (
        route_name,
        departing_airport_key,
        arriving_airport_key
    ),
    FOREIGN KEY (departing_airport_key)
        REFERENCES dim_airport(airport_key),
    FOREIGN KEY (arriving_airport_key)
        REFERENCES dim_airport(airport_key)
);


-- ================================================================
-- 7. Load the dimensions
-- ================================================================

-- Create one row per reporting month.
INSERT INTO dim_date (
    month_date,
    year_number,
    month_number,
    month_name,
    quarter_number,
    year_month_label
)
SELECT DISTINCT
    month,
    YEAR(month),
    MONTH(month),
    MONTHNAME(month),
    QUARTER(month),
    DATE_FORMAT(month, '%Y-%m')
FROM stg_airline_otp
WHERE month IS NOT NULL;

-- Create one row per airline.
INSERT INTO dim_airline (airline_name)
SELECT DISTINCT airline
FROM stg_airline_otp
WHERE airline IS NOT NULL
  AND airline <> '';

-- Combine departure and arrival ports into one airport dimension.
INSERT INTO dim_airport (airport_name)
SELECT departing_port
FROM stg_airline_otp
WHERE departing_port IS NOT NULL
  AND departing_port <> ''
UNION
SELECT arriving_port
FROM stg_airline_otp
WHERE arriving_port IS NOT NULL
  AND arriving_port <> '';

-- Create one row per route and connect it to both airports.
INSERT INTO dim_route (
    route_name,
    departing_airport_key,
    arriving_airport_key
)
SELECT DISTINCT
    s.route,
    departure_airport.airport_key,
    arrival_airport.airport_key
FROM stg_airline_otp AS s
JOIN dim_airport AS departure_airport
    ON departure_airport.airport_name = s.departing_port
JOIN dim_airport AS arrival_airport
    ON arrival_airport.airport_name = s.arriving_port
WHERE s.route IS NOT NULL;

-- ================================================================
-- 8. Create and load the fact table
-- ================================================================
-- The fact grain remains one airline, route and reporting month.

CREATE TABLE fact_airline_otp (
    fact_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    month_date DATE NOT NULL,
    airline_key INT NOT NULL,
    route_key INT NOT NULL,

    sectors_scheduled INT NOT NULL,
    sectors_flown INT NOT NULL,
    cancellations INT NOT NULL,
    departures_on_time INT NOT NULL,
    arrivals_on_time INT NOT NULL,
    departures_delayed INT NOT NULL,
    arrivals_delayed INT NOT NULL,

    published_ontime_departures_pct DECIMAL(6,3),
    published_ontime_arrivals_pct DECIMAL(6,3),
    published_cancellations_pct DECIMAL(6,3),
    source_sheet VARCHAR(50),

    UNIQUE KEY uq_fact_grain (month_date, airline_key, route_key),

    FOREIGN KEY (month_date)
        REFERENCES dim_date(month_date),
    FOREIGN KEY (airline_key)
        REFERENCES dim_airline(airline_key),
    FOREIGN KEY (route_key)
        REFERENCES dim_route(route_key)
);
INSERT INTO fact_airline_otp (
    month_date,
    airline_key,
    route_key,
    sectors_scheduled,
    sectors_flown,
    cancellations,
    departures_on_time,
    arrivals_on_time,
    departures_delayed,
    arrivals_delayed,
    published_ontime_departures_pct,
    published_ontime_arrivals_pct,
    published_cancellations_pct,
    source_sheet
)
SELECT
    s.month,
    a.airline_key,
    r.route_key,
    s.sectors_scheduled,
    s.sectors_flown,
    s.cancellations,
    s.departures_on_time,
    s.arrivals_on_time,
    s.departures_delayed,
    s.arrivals_delayed,
    s.ontime_departures_pct,
    s.ontime_arrivals_pct,
    s.cancellations_pct,
    s.source_sheet
FROM stg_airline_otp AS s
JOIN dim_airline AS a
    ON a.airline_name = s.airline
JOIN dim_route AS r
    ON r.route_name = s.route
JOIN dim_date AS d
    ON d.month_date = s.month;
    
-- ================================================================
-- 9. Validate the final model
-- ================================================================

SELECT COUNT(*) AS staging_rows
FROM stg_airline_otp;

SELECT COUNT(*) AS fact_rows
FROM fact_airline_otp;

SELECT
    SUM(sectors_scheduled) AS scheduled_sectors,
    SUM(sectors_flown) AS flown_sectors,
    SUM(cancellations) AS cancelled_sectors
FROM fact_airline_otp;

