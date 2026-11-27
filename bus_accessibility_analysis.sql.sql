-- ============================================================================
-- FIT5137 Assignment 3 — PTV Bus Accessibility
-- Beautified SQL workflow
--
-- Tag guide:
--   [SETUP]      Schema / environment preparation
--   [RESTORE]    Data restoration
--   [VERIFY]     Row-count / geometry / result checks
--   [INDEX]      Performance indexes and ANALYZE
--   [PREPROCESS] Task 2 transformations
--   [DIAGNOSTIC] Data investigation / validation
--   [ANALYSIS]   Task 3 analytical queries
--   [FIX]        Corrected version after a diagnostic check
--   [QGIS]       Layers prepared for QGIS
--   [APPENDIX]   Screenshot-ready queries used in the report appendix
-- ============================================================================

-- ============================================================================
-- 0. SETUP
-- Create and verify the assignment schema
-- ============================================================================

-- [SETUP] Create schema
CREATE SCHEMA IF NOT EXISTS ptv;

SELECT schema_name
FROM information_schema.schemata
WHERE schema_name = 'ptv';

-- ============================================================================
-- 1. TASK 1 — DATA RESTORATION
-- Restore GTFS and ASGS datasets into schema ptv
-- ============================================================================

-- [RESTORE] GTFS agency
DROP TABLE IF EXISTS ptv.agency;

CREATE TABLE ptv.agency (
    agency_id       VARCHAR(10),
    agency_name     VARCHAR(100),
    agency_url      VARCHAR(255),
    agency_timezone VARCHAR(100),
    agency_lang     VARCHAR(10)
);

COPY ptv.agency
FROM '/data/adata/gtfs/agency.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.agency;

SELECT *
FROM ptv.agency
LIMIT 10;

-- [RESTORE] GTFS calendar_dates
DROP TABLE IF EXISTS ptv.calendar_dates;

CREATE TABLE ptv.calendar_dates (
    service_id      VARCHAR(20),
    date            CHAR(8),
    exception_type  SMALLINT
);

COPY ptv.calendar_dates
FROM '/data/adata/gtfs/calendar_dates.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.calendar_dates;

SELECT *
FROM ptv.calendar_dates
LIMIT 10;

-- [RESTORE] GTFS calendar
DROP TABLE IF EXISTS ptv.calendar;

CREATE TABLE ptv.calendar (
    service_id  VARCHAR(20),
    monday      SMALLINT,
    tuesday     SMALLINT,
    wednesday   SMALLINT,
    thursday    SMALLINT,
    friday      SMALLINT,
    saturday    SMALLINT,
    sunday      SMALLINT,
    start_date  CHAR(8),
    end_date    CHAR(8)
);

COPY ptv.calendar
FROM '/data/adata/gtfs/calendar.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.calendar;

SELECT *
FROM ptv.calendar
LIMIT 10;

-- [RESTORE] GTFS routes (original DROP line was commented out)
-- DROP TABLE IF EXISTS ptv.routes;
CREATE TABLE ptv.routes (
    route_id          VARCHAR(30),
    agency_id         VARCHAR(10),
    route_short_name  VARCHAR(50),
    route_long_name   VARCHAR(150),
    route_type        SMALLINT,
    route_color       VARCHAR(10),
    route_text_color  VARCHAR(10)
);

COPY ptv.routes
FROM '/data/adata/gtfs/routes.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.routes;

SELECT *
FROM ptv.routes
LIMIT 10;

-- [RESTORE] GTFS stops
DROP TABLE IF EXISTS ptv.stops;

CREATE TABLE ptv.stops (
    stop_id    VARCHAR(20),
    stop_name  VARCHAR(150),
    stop_lat   DOUBLE PRECISION,
    stop_lon   DOUBLE PRECISION
);

COPY ptv.stops
FROM '/data/adata/gtfs/stops.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.stops;

SELECT *
FROM ptv.stops
LIMIT 10;

-- [RESTORE] GTFS trips
DROP TABLE IF EXISTS ptv.trips;

CREATE TABLE ptv.trips (
    route_id       VARCHAR(30),
    service_id     VARCHAR(20),
    trip_id        VARCHAR(50),
    shape_id       VARCHAR(30),
    trip_headsign  VARCHAR(100),
    direction_id   SMALLINT
);

COPY ptv.trips
FROM '/data/adata/gtfs/trips.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.trips;

SELECT *
FROM ptv.trips
LIMIT 10;

-- [RESTORE] GTFS shapes
DROP TABLE IF EXISTS ptv.shapes;

CREATE TABLE ptv.shapes (
    shape_id             VARCHAR(30),
    shape_pt_lat         DOUBLE PRECISION,
    shape_pt_lon         DOUBLE PRECISION,
    shape_pt_sequence    INTEGER,
    shape_dist_traveled  DOUBLE PRECISION
);

COPY ptv.shapes
FROM '/data/adata/gtfs/shapes.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.shapes;

SELECT *
FROM ptv.shapes
LIMIT 10;

-- [RESTORE] GTFS stop_times
DROP TABLE IF EXISTS ptv.stop_times;

CREATE TABLE ptv.stop_times (
    trip_id               VARCHAR(50),
    arrival_time          VARCHAR(8),
    departure_time        VARCHAR(8),
    stop_id               VARCHAR(20),
    stop_sequence         INTEGER,
    stop_headsign         VARCHAR(100),
    pickup_type           SMALLINT,
    drop_off_type         SMALLINT,
    shape_dist_traveled   DOUBLE PRECISION
);

COPY ptv.stop_times
FROM '/data/adata/gtfs/stop_times.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

-- [FIX] Re-import stop_times using FORCE_NULL for quoted empty numeric values
ROLLBACK;

TRUNCATE TABLE ptv.stop_times;

COPY ptv.stop_times
FROM '/data/adata/gtfs/stop_times.txt'
WITH (
    FORMAT CSV,
    HEADER TRUE,
    NULL '',
    FORCE_NULL (
        stop_sequence,
        pickup_type,
        drop_off_type,
        shape_dist_traveled
    )
);

SELECT COUNT(*) AS row_count
FROM ptv.stop_times;

SELECT *
FROM ptv.stop_times
LIMIT 10;

SELECT COUNT(*) AS null_shape_distance
FROM ptv.stop_times
WHERE shape_dist_traveled IS NULL;

-- [VERIFY] Mesh Block layer imported externally; verify rows and geometry
SELECT COUNT(*) AS row_count
FROM ptv.mb_2021;

SELECT
    ST_SRID(geom) AS srid,
    GeometryType(geom) AS geometry_type,
    COUNT(*) AS row_count
FROM ptv.mb_2021
GROUP BY
    ST_SRID(geom),
    GeometryType(geom);

SELECT
    ogc_fid,
    mb_code21,
    mb_cat21,
    areasqkm21,
    gcc_name21
FROM ptv.mb_2021
LIMIT 10;

-- [RESTORE] ASGS LGA allocation
DROP TABLE IF EXISTS ptv.lga_2021;

CREATE TABLE ptv.lga_2021 (
    mb_code_2021         VARCHAR(20),
    lga_code_2021        VARCHAR(10),
    lga_name_2021        VARCHAR(100),
    state_code_2021      VARCHAR(5),
    state_name_2021      VARCHAR(100),
    aus_code_2021        VARCHAR(10),
    aus_name_2021        VARCHAR(50),
    area_albers_sqkm     DOUBLE PRECISION,
    asgs_loci_uri_2021   VARCHAR(150)
);

COPY ptv.lga_2021
FROM '/data/adata/LGA_2021_AUST.csv'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.lga_2021;

SELECT *
FROM ptv.lga_2021
LIMIT 10;

-- [RESTORE] ASGS SAL allocation
DROP TABLE IF EXISTS ptv.sal_2021;

CREATE TABLE ptv.sal_2021 (
    mb_code_2021         VARCHAR(20),
    sal_code_2021        VARCHAR(10),
    sal_name_2021        VARCHAR(100),
    state_code_2021      VARCHAR(5),
    state_name_2021      VARCHAR(100),
    aus_code_2021        VARCHAR(10),
    aus_name_2021        VARCHAR(50),
    area_albers_sqkm     DOUBLE PRECISION,
    asgs_loci_uri_2021   VARCHAR(150)
);

COPY ptv.sal_2021
FROM '/data/adata/SAL_2021_AUST.csv'
WITH (
    FORMAT CSV,
    HEADER TRUE
);

SELECT COUNT(*) AS row_count
FROM ptv.sal_2021;

SELECT *
FROM ptv.sal_2021
LIMIT 10;

-- [VERIFY] Final Task 1 row counts for all restored ptv tables
WITH tbl AS (
    SELECT table_schema, table_name
    FROM information_schema.tables
    WHERE table_schema = 'ptv'
)
SELECT
    table_schema,
    table_name,
    (
        xpath(
            '/row/c/text()',
            query_to_xml(
                format(
                    'SELECT COUNT(*) AS c FROM %I.%I',
                    table_schema,
                    table_name
                ),
                FALSE,
                TRUE,
                ''
            )
        )
    )[1]::text::int AS rows_n
FROM tbl
ORDER BY table_name;

-- ============================================================================
-- 2. TASK 2 — DATA PREPROCESSING
-- Prepare Greater Melbourne residential bus accessibility data
-- ============================================================================

-- [DIAGNOSTIC] Confirm Greater Melbourne Mesh Block label
SELECT
    gcc_name21,
    COUNT(*) AS mesh_block_count
FROM ptv.mb_2021
WHERE gcc_name21 ILIKE '%Melbourne%'
GROUP BY gcc_name21
ORDER BY gcc_name21;

-- [PREPROCESS] Create Greater Melbourne Mesh Block subset
DROP TABLE IF EXISTS ptv.mb2021_mel;

CREATE TABLE ptv.mb2021_mel AS
SELECT *
FROM ptv.mb_2021
WHERE gcc_name21 = 'Greater Melbourne';

SELECT COUNT(*) AS row_count
FROM ptv.mb2021_mel;

SELECT
    COUNT(*) AS total_rows,
    COUNT(geom) AS rows_with_geometry,
    ST_SRID(geom) AS srid
FROM ptv.mb2021_mel
GROUP BY ST_SRID(geom);

CREATE INDEX mb2021_mel_geom_gix
ON ptv.mb2021_mel
USING GIST (geom);

ANALYZE ptv.mb2021_mel;

-- [PREPROCESS] Create stop geometry in GDA2020 (SRID 7844)
ALTER TABLE ptv.stops
ADD COLUMN geom geometry(Point, 7844);

UPDATE ptv.stops
SET geom = ST_SetSRID(
    ST_MakePoint(stop_lon, stop_lat),
    7844
);

SELECT
    COUNT(*) AS total_rows,
    COUNT(geom) AS rows_with_geometry,
    ST_SRID(geom) AS srid
FROM ptv.stops
GROUP BY ST_SRID(geom);

CREATE INDEX stops_geom_gix
ON ptv.stops
USING GIST (geom);

ANALYZE ptv.stops;

-- [INDEX] Add join indexes for large GTFS tables
CREATE INDEX IF NOT EXISTS stop_times_stop_id_idx
ON ptv.stop_times (stop_id);

CREATE INDEX IF NOT EXISTS stop_times_trip_id_idx
ON ptv.stop_times (trip_id);

CREATE INDEX IF NOT EXISTS trips_trip_id_idx
ON ptv.trips (trip_id);

CREATE INDEX IF NOT EXISTS trips_route_id_idx
ON ptv.trips (route_id);

CREATE INDEX IF NOT EXISTS routes_route_id_idx
ON ptv.routes (route_id);

ANALYZE ptv.stop_times;

ANALYZE ptv.trips;

ANALYZE ptv.routes;

-- [PREPROCESS] Create Greater Melbourne bus stop–route combinations
DROP TABLE IF EXISTS ptv.stops_routes_mel;

CREATE TABLE ptv.stops_routes_mel AS
SELECT DISTINCT
    s.stop_id,
    s.stop_name,
    s.geom AS coordinates,
    r.route_short_name AS route_number,
    r.route_long_name AS route_name,
    'Bus'::VARCHAR(20) AS vehicle_type
FROM ptv.stops s
JOIN ptv.stop_times st
    ON s.stop_id = st.stop_id
JOIN ptv.trips t
    ON st.trip_id = t.trip_id
JOIN ptv.routes r
    ON t.route_id = r.route_id
WHERE r.route_type = 3
  AND EXISTS (
      SELECT 1
      FROM ptv.mb2021_mel mb
      WHERE ST_Intersects(mb.geom, s.geom)
  );

SELECT COUNT(*) AS row_count
FROM ptv.stops_routes_mel;

SELECT *
FROM ptv.stops_routes_mel
LIMIT 20;

SELECT
    vehicle_type,
    COUNT(*) AS row_count
FROM ptv.stops_routes_mel
GROUP BY vehicle_type;

SELECT
    COUNT(*) AS total_rows,
    COUNT(coordinates) AS rows_with_geometry,
    ST_SRID(coordinates) AS srid
FROM ptv.stops_routes_mel
GROUP BY ST_SRID(coordinates);

SELECT
    COUNT(*) AS stop_route_rows,
    COUNT(DISTINCT stop_id) AS unique_bus_stops,
    COUNT(DISTINCT route_number) AS unique_bus_routes
FROM ptv.stops_routes_mel;

CREATE INDEX stops_routes_mel_geom_gix
ON ptv.stops_routes_mel
USING GIST (coordinates);

ANALYZE ptv.stops_routes_mel;

-- [PREPROCESS] Select Residential Mesh Blocks
DROP TABLE IF EXISTS ptv.mb2021_mel_residential;

CREATE TABLE ptv.mb2021_mel_residential AS
SELECT *
FROM ptv.mb2021_mel
WHERE mb_cat21 = 'Residential';

SELECT
    COUNT(*) AS residential_mesh_blocks,
    ROUND(SUM(areasqkm21)::numeric, 2) AS total_residential_area_sqkm
FROM ptv.mb2021_mel_residential;

SELECT
    COUNT(*) AS total_rows,
    COUNT(geom) AS rows_with_geometry,
    ST_SRID(geom) AS srid
FROM ptv.mb2021_mel_residential
GROUP BY ST_SRID(geom);

CREATE INDEX mb2021_mel_residential_geom_gix
ON ptv.mb2021_mel_residential
USING GIST (geom);

ANALYZE ptv.mb2021_mel_residential;

-- [PREPROCESS] Attach suburb (SAL) and LGA names to residential Mesh Blocks
DROP TABLE IF EXISTS ptv.residential_areas_mel;

CREATE TABLE ptv.residential_areas_mel AS
SELECT
    mb.ogc_fid,
    mb.mb_code21,
    mb.mb_cat21,
    mb.areasqkm21,
    sal.sal_code_2021,
    sal.sal_name_2021 AS suburb_name,
    lga.lga_code_2021,
    lga.lga_name_2021 AS lga_name,
    mb.geom
FROM ptv.mb2021_mel_residential mb
LEFT JOIN ptv.sal_2021 sal
    ON mb.mb_code21::text = sal.mb_code_2021
LEFT JOIN ptv.lga_2021 lga
    ON mb.mb_code21::text = lga.mb_code_2021;

SELECT
    COUNT(*) AS total_rows,
    COUNT(suburb_name) AS rows_with_suburb,
    COUNT(lga_name) AS rows_with_lga,
    COUNT(DISTINCT suburb_name) AS unique_suburbs,
    COUNT(DISTINCT lga_name) AS unique_lgas
FROM ptv.residential_areas_mel;

SELECT
    suburb_name,
    lga_name,
    COUNT(*) AS residential_mesh_blocks
FROM ptv.residential_areas_mel
GROUP BY suburb_name, lga_name
ORDER BY residential_mesh_blocks DESC
LIMIT 10;

CREATE INDEX residential_areas_mel_geom_gix
ON ptv.residential_areas_mel
USING GIST (geom);

ANALYZE ptv.residential_areas_mel;

-- [DIAGNOSTIC] Initial unique-stop table using ID, name and coordinates
-- NOTE: Duplicate stop_id values prompted the physical-location check below.
DROP TABLE IF EXISTS ptv.unique_bus_stops_mel;

CREATE TABLE ptv.unique_bus_stops_mel AS
SELECT DISTINCT
    stop_id,
    stop_name,
    coordinates
FROM ptv.stops_routes_mel;

SELECT
    COUNT(*) AS total_unique_bus_stops,
    COUNT(DISTINCT stop_id) AS distinct_stop_ids,
    COUNT(coordinates) AS rows_with_geometry,
    ST_SRID(coordinates) AS srid
FROM ptv.unique_bus_stops_mel
GROUP BY ST_SRID(coordinates);

CREATE INDEX unique_bus_stops_mel_geom_gix
ON ptv.unique_bus_stops_mel
USING GIST (coordinates);

ANALYZE ptv.unique_bus_stops_mel;

-- [DIAGNOSTIC] Investigate repeated stop_id values
SELECT
    stop_id,
    COUNT(*) AS row_count
FROM ptv.unique_bus_stops_mel
GROUP BY stop_id
HAVING COUNT(*) > 1
ORDER BY row_count DESC, stop_id
LIMIT 20;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT stop_id) AS distinct_stop_ids
FROM ptv.stops;

SELECT
    stop_id,
    COUNT(*) AS row_count,
    COUNT(DISTINCT stop_name) AS distinct_names,
    COUNT(DISTINCT ST_AsText(geom)) AS distinct_locations
FROM ptv.stops
WHERE stop_id IN (
    SELECT stop_id
    FROM ptv.stops
    GROUP BY stop_id
    HAVING COUNT(*) > 1
)
GROUP BY stop_id
ORDER BY distinct_locations DESC, distinct_names DESC, stop_id
LIMIT 30;

-- [FIX] Final physical-stop table: one record per distinct coordinate
DROP TABLE IF EXISTS ptv.unique_bus_stops_mel;

CREATE TABLE ptv.unique_bus_stops_mel AS
SELECT
    ROW_NUMBER() OVER () AS bus_stop_location_id,
    MIN(stop_id) AS example_stop_id,
    MIN(stop_name) AS stop_name,
    coordinates
FROM ptv.stops_routes_mel
GROUP BY coordinates;

SELECT
    COUNT(*) AS physical_stop_locations,
    COUNT(DISTINCT ST_AsText(coordinates)) AS distinct_locations,
    COUNT(coordinates) AS rows_with_geometry,
    MIN(ST_SRID(coordinates)) AS srid
FROM ptv.unique_bus_stops_mel;

CREATE INDEX unique_bus_stops_mel_geom_gix
ON ptv.unique_bus_stops_mel
USING GIST (coordinates);

ANALYZE ptv.unique_bus_stops_mel;

-- [PREPROCESS] Project residential representative points to EPSG:7855
DROP TABLE IF EXISTS ptv.residential_points_mel;

CREATE TABLE ptv.residential_points_mel AS
SELECT
    ogc_fid,
    mb_code21,
    suburb_name,
    lga_name,
    areasqkm21,
    -- Use a point guaranteed to lie inside the Mesh Block,
    -- then project it to GDA2020 / MGA Zone 55 for metre-based distances.
    ST_Transform(
        ST_PointOnSurface(geom),
        7855
    ) AS geom
FROM ptv.residential_areas_mel;

-- [PREPROCESS] Project physical bus-stop points to EPSG:7855
DROP TABLE IF EXISTS ptv.bus_stop_points_mel;

CREATE TABLE ptv.bus_stop_points_mel AS
SELECT
    bus_stop_location_id,
    example_stop_id,
    stop_name,
    -- Transform bus-stop coordinates to the same projected CRS.
    ST_Transform(
        coordinates,
        7855
    ) AS geom
FROM ptv.unique_bus_stops_mel;

SELECT
    COUNT(*) AS residential_points,
    COUNT(geom) AS with_geometry,
    ST_SRID(geom) AS srid
FROM ptv.residential_points_mel
GROUP BY ST_SRID(geom);

SELECT
    COUNT(*) AS bus_stop_points,
    COUNT(geom) AS with_geometry,
    ST_SRID(geom) AS srid
FROM ptv.bus_stop_points_mel
GROUP BY ST_SRID(geom);

CREATE INDEX residential_points_mel_geom_gix
ON ptv.residential_points_mel
USING GIST (geom);

CREATE INDEX bus_stop_points_mel_geom_gix
ON ptv.bus_stop_points_mel
USING GIST (geom);

ANALYZE ptv.residential_points_mel;

ANALYZE ptv.bus_stop_points_mel;

-- ============================================================================
-- 3. TASK 3 — DATA ANALYSIS
-- Measure residential bus proximity and service availability
-- ============================================================================

-- [ANALYSIS] Nearest bus stop for each residential Mesh Block
DROP TABLE IF EXISTS ptv.residential_bus_accessibility;

CREATE TABLE ptv.residential_bus_accessibility AS
SELECT
    r.ogc_fid,
    r.mb_code21,
    r.suburb_name,
    r.lga_name,
    r.areasqkm21,
    r.geom,
    nearest.bus_stop_location_id,
    nearest.example_stop_id AS nearest_stop_id,
    nearest.stop_name AS nearest_stop_name,
    ROUND(
        ST_Distance(r.geom, nearest.geom)::numeric,
        2
    ) AS nearest_stop_distance_m
FROM ptv.residential_points_mel r
CROSS JOIN LATERAL (
    SELECT
        b.bus_stop_location_id,
        b.example_stop_id,
        b.stop_name,
        b.geom
    FROM ptv.bus_stop_points_mel b
    ORDER BY r.geom <-> b.geom
    LIMIT 1
) AS nearest;

SELECT COUNT(*) AS total_residential_mesh_blocks
FROM ptv.residential_bus_accessibility;

SELECT
    ROUND(MIN(nearest_stop_distance_m), 2) AS minimum_distance_m,
    ROUND(AVG(nearest_stop_distance_m), 2) AS average_distance_m,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY nearest_stop_distance_m)::numeric,
        2
    ) AS median_distance_m,
    ROUND(MAX(nearest_stop_distance_m), 2) AS maximum_distance_m
FROM ptv.residential_bus_accessibility;

-- [ANALYSIS] Classify nearest-stop distance into 400 m / 800 m bands
SELECT
    CASE
        WHEN nearest_stop_distance_m <= 400 THEN '0-400 m'
        WHEN nearest_stop_distance_m <= 800 THEN '401-800 m'
        ELSE 'Over 800 m'
    END AS accessibility_band,
    COUNT(*) AS mesh_blocks,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM ptv.residential_bus_accessibility
GROUP BY
    CASE
        WHEN nearest_stop_distance_m <= 400 THEN '0-400 m'
        WHEN nearest_stop_distance_m <= 800 THEN '401-800 m'
        ELSE 'Over 800 m'
    END
ORDER BY
    MIN(nearest_stop_distance_m);

-- [ANALYSIS] Summarise accessibility by suburb
DROP TABLE IF EXISTS ptv.suburb_bus_accessibility_summary;

CREATE TABLE ptv.suburb_bus_accessibility_summary AS
SELECT
    suburb_name,
    lga_name,
    COUNT(*) AS residential_mesh_blocks,
    ROUND(
        AVG(nearest_stop_distance_m)::numeric,
        2
    ) AS average_distance_m,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY nearest_stop_distance_m)::numeric,
        2
    ) AS median_distance_m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 400
        ) / COUNT(*),
        2
    ) AS pct_within_400m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 800
        ) / COUNT(*),
        2
    ) AS pct_within_800m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m > 800
        ) / COUNT(*),
        2
    ) AS pct_over_800m
FROM ptv.residential_bus_accessibility
WHERE suburb_name IS NOT NULL
GROUP BY
    suburb_name,
    lga_name;

SELECT COUNT(*) AS suburb_lga_areas
FROM ptv.suburb_bus_accessibility_summary;

SELECT *
FROM ptv.suburb_bus_accessibility_summary
WHERE residential_mesh_blocks >= 50
ORDER BY pct_over_800m DESC,
         average_distance_m DESC
LIMIT 10;

SELECT *
FROM ptv.suburb_bus_accessibility_summary
WHERE residential_mesh_blocks >= 50
ORDER BY pct_within_400m DESC,
         average_distance_m ASC
LIMIT 10;

-- [ANALYSIS] Summarise accessibility by LGA
DROP TABLE IF EXISTS ptv.lga_bus_accessibility_summary;

CREATE TABLE ptv.lga_bus_accessibility_summary AS
SELECT
    lga_name,
    COUNT(*) AS residential_mesh_blocks,
    ROUND(
        AVG(nearest_stop_distance_m)::numeric,
        2
    ) AS average_distance_m,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY nearest_stop_distance_m)::numeric,
        2
    ) AS median_distance_m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 400
        ) / COUNT(*),
        2
    ) AS pct_within_400m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 800
        ) / COUNT(*),
        2
    ) AS pct_within_800m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m > 800
        ) / COUNT(*),
        2
    ) AS pct_over_800m
FROM ptv.residential_bus_accessibility
WHERE lga_name IS NOT NULL
GROUP BY lga_name;

SELECT *
FROM ptv.lga_bus_accessibility_summary
ORDER BY pct_over_800m DESC,
         average_distance_m DESC
LIMIT 10;

SELECT *
FROM ptv.lga_bus_accessibility_summary
ORDER BY pct_within_400m DESC,
         average_distance_m ASC
LIMIT 10;

-- [PREPROCESS] Project stop–route layer to EPSG:7855 for metre-based service analysis
DROP TABLE IF EXISTS ptv.bus_stop_routes_mel_7855;

CREATE TABLE ptv.bus_stop_routes_mel_7855 AS
SELECT
    stop_id,
    stop_name,
    route_number,
    route_name,
    ST_Transform(coordinates, 7855) AS geom
FROM ptv.stops_routes_mel
WHERE coordinates IS NOT NULL;

CREATE INDEX bus_stop_routes_mel_7855_geom_gix
ON ptv.bus_stop_routes_mel_7855
USING GIST (geom);

ANALYZE ptv.bus_stop_routes_mel_7855;

SELECT
    COUNT(*) AS rows,
    COUNT(DISTINCT route_number) AS routes,
    COUNT(geom) AS rows_with_geometry,
    ST_SRID(geom) AS srid
FROM ptv.bus_stop_routes_mel_7855
GROUP BY ST_SRID(geom);

-- [ANALYSIS] Initial stops/routes within 400 m calculation
-- NOTE: This version counts route_number only; see the [FIX] block below.
DROP TABLE IF EXISTS ptv.residential_bus_service_access;

CREATE TABLE ptv.residential_bus_service_access AS
SELECT
    r.ogc_fid,
    r.mb_code21,
    r.suburb_name,
    r.lga_name,
    r.areasqkm21,
    r.nearest_stop_distance_m,
    r.geom,
    COALESCE(stops.stops_within_400m, 0) AS stops_within_400m,
    COALESCE(routes.routes_within_400m, 0) AS routes_within_400m
FROM ptv.residential_bus_accessibility r
LEFT JOIN LATERAL (
    SELECT COUNT(*) AS stops_within_400m
    FROM ptv.bus_stop_points_mel b
    WHERE ST_DWithin(r.geom, b.geom, 400)
) stops ON TRUE
LEFT JOIN LATERAL (
    SELECT COUNT(DISTINCT b.route_number) AS routes_within_400m
    FROM ptv.bus_stop_routes_mel_7855 b
    WHERE ST_DWithin(r.geom, b.geom, 400)
) routes ON TRUE;

SELECT
    COUNT(*) AS residential_mesh_blocks,
    ROUND(AVG(stops_within_400m)::numeric, 2)
        AS avg_stops_within_400m,
    ROUND(AVG(routes_within_400m)::numeric, 2)
        AS avg_routes_within_400m,
    COUNT(*) FILTER (
        WHERE stops_within_400m = 0
    ) AS mesh_blocks_without_stop_400m,
    COUNT(*) FILTER (
        WHERE routes_within_400m = 0
    ) AS mesh_blocks_without_route_400m
FROM ptv.residential_bus_service_access;

-- [DIAGNOSTIC] Check missing route numbers before final service count
SELECT
    COUNT(*) AS rows_without_route_number,
    COUNT(DISTINCT stop_id) AS stop_ids_without_route_number,
    COUNT(*) FILTER (WHERE route_name IS NULL) AS rows_without_route_name
FROM ptv.bus_stop_routes_mel_7855
WHERE route_number IS NULL;

-- [FIX] Final route count using route name when route number is NULL
DROP TABLE IF EXISTS ptv.residential_bus_service_access;

CREATE TABLE ptv.residential_bus_service_access AS
SELECT
    r.ogc_fid,
    r.mb_code21,
    r.suburb_name,
    r.lga_name,
    r.areasqkm21,
    r.nearest_stop_distance_m,
    r.geom,
    COALESCE(stops.stops_within_400m, 0) AS stops_within_400m,
    COALESCE(routes.routes_within_400m, 0) AS routes_within_400m
FROM ptv.residential_bus_accessibility r
LEFT JOIN LATERAL (
    SELECT COUNT(*) AS stops_within_400m
    FROM ptv.bus_stop_points_mel b
    WHERE ST_DWithin(r.geom, b.geom, 400)
) stops ON TRUE
LEFT JOIN LATERAL (
    SELECT
        COUNT(
            DISTINCT COALESCE(b.route_number, b.route_name)
        ) AS routes_within_400m
    FROM ptv.bus_stop_routes_mel_7855 b
    WHERE ST_DWithin(r.geom, b.geom, 400)
) routes ON TRUE;

SELECT
    COUNT(*) AS residential_mesh_blocks,
    ROUND(AVG(stops_within_400m)::numeric, 2)
        AS avg_stops_within_400m,
    ROUND(AVG(routes_within_400m)::numeric, 2)
        AS avg_routes_within_400m,
    COUNT(*) FILTER (
        WHERE stops_within_400m = 0
    ) AS mesh_blocks_without_stop_400m,
    COUNT(*) FILTER (
        WHERE routes_within_400m = 0
    ) AS mesh_blocks_without_route_400m
FROM ptv.residential_bus_service_access;

-- [ANALYSIS] Summarise 400 m service choice by suburb
DROP TABLE IF EXISTS ptv.suburb_bus_service_summary;

CREATE TABLE ptv.suburb_bus_service_summary AS
SELECT
    suburb_name,
    lga_name,
    COUNT(*) AS residential_mesh_blocks,
    ROUND(
        AVG(stops_within_400m)::numeric,
        2
    ) AS avg_stops_within_400m,
    ROUND(
        AVG(routes_within_400m)::numeric,
        2
    ) AS avg_routes_within_400m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE routes_within_400m = 0
        ) / COUNT(*),
        2
    ) AS pct_no_route_within_400m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE routes_within_400m >= 3
        ) / COUNT(*),
        2
    ) AS pct_with_3plus_routes_400m
FROM ptv.residential_bus_service_access
WHERE suburb_name IS NOT NULL
GROUP BY suburb_name, lga_name;

SELECT *
FROM ptv.suburb_bus_service_summary
WHERE residential_mesh_blocks >= 50
ORDER BY pct_no_route_within_400m DESC,
         avg_routes_within_400m ASC
LIMIT 10;

-- ============================================================================
-- 4. QGIS VISUALISATION PREPARATION
-- Prepare weighted heatmap and LGA context layers
-- ============================================================================

-- [QGIS] Create weighted physical bus-stop heatmap layer
DROP TABLE IF EXISTS ptv.bus_stop_heatmap_mel;

CREATE TABLE ptv.bus_stop_heatmap_mel AS
SELECT
    ROW_NUMBER() OVER () AS heatmap_id,
    b.geom,
    COUNT(
        DISTINCT COALESCE(b.route_number, b.route_name)
    ) AS route_count
FROM ptv.bus_stop_routes_mel_7855 b
GROUP BY b.geom;

SELECT
    COUNT(*) AS physical_bus_stops,
    MIN(route_count) AS minimum_routes,
    ROUND(AVG(route_count)::numeric, 2) AS average_routes,
    MAX(route_count) AS maximum_routes,
    ST_SRID(geom) AS srid
FROM ptv.bus_stop_heatmap_mel
GROUP BY ST_SRID(geom);

ALTER TABLE ptv.bus_stop_heatmap_mel
ADD PRIMARY KEY (heatmap_id);

-- [QGIS] Initial Greater Melbourne LGA boundary layer
DROP TABLE IF EXISTS ptv.lga_boundaries_mel;

CREATE TABLE ptv.lga_boundaries_mel AS
SELECT
    lga.lga_name_2021 AS lga_name,
    ST_Union(mb.geom) AS geom
FROM ptv.mb2021_mel mb
JOIN ptv.lga_2021 lga
    ON mb.mb_code21::text = lga.mb_code_2021
WHERE lga.lga_name_2021 IS NOT NULL
GROUP BY lga.lga_name_2021;

SELECT
    COUNT(*) AS lgas,
    COUNT(geom) AS geometries,
    MIN(ST_SRID(geom)) AS srid
FROM ptv.lga_boundaries_mel;

-- [DIAGNOSTIC] Identify the extra LGA entry before final QGIS boundary layer
SELECT
    lga.lga_name_2021 AS lga_name,
    COUNT(*) AS mesh_blocks
FROM ptv.mb2021_mel mb
JOIN ptv.lga_2021 lga
    ON mb.mb_code21::text = lga.mb_code_2021
GROUP BY lga.lga_name_2021
ORDER BY lga.lga_name_2021;

SELECT DISTINCT lga_name
FROM ptv.residential_areas_mel
ORDER BY lga_name;

-- [FIX] Final LGA layer excluding Unincorporated Vic
DROP TABLE IF EXISTS ptv.lga_boundaries_mel;

CREATE TABLE ptv.lga_boundaries_mel AS
SELECT
    lga.lga_name_2021 AS lga_name,
    ST_Union(mb.geom) AS geom
FROM ptv.mb2021_mel mb
JOIN ptv.lga_2021 lga
    ON mb.mb_code21::text = lga.mb_code_2021
WHERE lga.lga_name_2021 IS NOT NULL
  AND lga.lga_name_2021 <> 'Unincorporated Vic'
GROUP BY lga.lga_name_2021;

SELECT
    COUNT(*) AS lgas,
    COUNT(geom) AS geometries,
    MIN(ST_SRID(geom)) AS srid
FROM ptv.lga_boundaries_mel;

-- [ANALYSIS] Area-weighted residential accessibility
SELECT
    ROUND(SUM(areasqkm21)::numeric, 2) AS total_residential_area_km2,
    ROUND(
        SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m <= 400
        )::numeric,
        2
    ) AS area_within_400m_km2,
    ROUND(
        100.0 * SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m <= 400
        ) / SUM(areasqkm21),
        2
    ) AS pct_area_within_400m,
    ROUND(
        100.0 * SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m <= 800
        ) / SUM(areasqkm21),
        2
    ) AS pct_area_within_800m,
    ROUND(
        SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m > 800
        )::numeric,
        2
    ) AS area_over_800m_km2,
    ROUND(
        100.0 * SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m > 800
        ) / SUM(areasqkm21),
        2
    ) AS pct_area_over_800m
FROM ptv.residential_bus_accessibility;

-- ============================================================================
-- 5. APPENDIX — SCREENSHOT-READY QUERIES
-- Commented copies used for report evidence
-- NOTE: These CREATE statements repeat earlier work. Run verification SELECTs only
--       unless intentionally rebuilding the tables from scratch.
-- ============================================================================

-- [APPENDIX] Greater Melbourne Mesh Block subset
-- Original SQL used to create the Greater Melbourne Mesh Block subset
CREATE TABLE ptv.mb2021_mel AS
SELECT *
FROM ptv.mb_2021
WHERE gcc_name21 = 'Greater Melbourne';

-- Verification
SELECT
    COUNT(*) AS total_mesh_blocks,
    COUNT(geom) AS rows_with_geometry,
    MIN(ST_SRID(geom)) AS srid
FROM ptv.mb2021_mel;

-- [APPENDIX] Bus stop–route table
-- Original SQL used to create Greater Melbourne bus stop-route combinations
CREATE TABLE ptv.stops_routes_mel AS
SELECT DISTINCT
    s.stop_id,
    s.stop_name,
    s.geom AS coordinates,
    r.route_short_name AS route_number,
    r.route_long_name AS route_name,
    'Bus'::VARCHAR(20) AS vehicle_type
FROM ptv.stops s
JOIN ptv.stop_times st
    ON s.stop_id = st.stop_id
JOIN ptv.trips t
    ON st.trip_id = t.trip_id
JOIN ptv.routes r
    ON t.route_id = r.route_id
WHERE r.route_type = 3
  AND EXISTS (
      SELECT 1
      FROM ptv.mb2021_mel mb
      WHERE ST_Intersects(mb.geom, s.geom)
  );

-- Verification
SELECT
    COUNT(*) AS total_stop_route_rows,
    COUNT(DISTINCT stop_id) AS unique_stop_ids,
    COUNT(DISTINCT route_number) AS unique_route_numbers,
    COUNT(coordinates) AS rows_with_geometry,
    MIN(ST_SRID(coordinates)) AS srid
FROM ptv.stops_routes_mel;

-- [APPENDIX] Residential Mesh Block subset
-- Create a new table containing only residential Mesh Blocks
CREATE TABLE ptv.mb2021_mel_residential AS
SELECT *
FROM ptv.mb2021_mel
WHERE mb_cat21 = 'Residential';

-- ============================================================
-- Verification
-- Check the number of residential Mesh Blocks and calculate
-- their total residential area in square kilometres.
-- ============================================================
SELECT
    COUNT(*) AS residential_mesh_blocks,
    ROUND(
        SUM(areasqkm21)::numeric,
        2
    ) AS total_residential_area_sqkm
FROM ptv.mb2021_mel_residential;

-- [APPENDIX] Nearest-stop accessibility
-- Create nearest-stop accessibility table
CREATE TABLE ptv.residential_bus_accessibility AS
SELECT
    r.ogc_fid,
    r.mb_code21,
    r.suburb_name,
    r.lga_name,
    r.areasqkm21,
    r.geom,
    nearest.bus_stop_location_id,
    nearest.example_stop_id AS nearest_stop_id,
    nearest.stop_name AS nearest_stop_name,
    ROUND(
        ST_Distance(r.geom, nearest.geom)::numeric,
        2
    ) AS nearest_stop_distance_m
FROM ptv.residential_points_mel r
CROSS JOIN LATERAL (
    SELECT
        b.bus_stop_location_id,
        b.example_stop_id,
        b.stop_name,
        b.geom
    FROM ptv.bus_stop_points_mel b
    ORDER BY r.geom <-> b.geom
    LIMIT 1
) AS nearest;

-- Verify distance results
SELECT
    COUNT(*) AS residential_mesh_blocks,
    ROUND(MIN(nearest_stop_distance_m), 2) AS minimum_distance_m,
    ROUND(AVG(nearest_stop_distance_m), 2) AS average_distance_m,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY nearest_stop_distance_m)::numeric,
        2
    ) AS median_distance_m,
    ROUND(MAX(nearest_stop_distance_m), 2) AS maximum_distance_m
FROM ptv.residential_bus_accessibility;

-- [APPENDIX] Accessibility bands
-- Accessibility bands by nearest bus stop distance
SELECT
    CASE
        WHEN nearest_stop_distance_m <= 400 THEN '0-400 m'
        WHEN nearest_stop_distance_m <= 800 THEN '401-800 m'
        ELSE 'Over 800 m'
    END AS accessibility_band,
    COUNT(*) AS mesh_blocks,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM ptv.residential_bus_accessibility
GROUP BY
    CASE
        WHEN nearest_stop_distance_m <= 400 THEN '0-400 m'
        WHEN nearest_stop_distance_m <= 800 THEN '401-800 m'
        ELSE 'Over 800 m'
    END
ORDER BY MIN(nearest_stop_distance_m);

-- [APPENDIX] Suburb accessibility summary
-- Appendix F1: Suburb-level bus accessibility
-- Create suburb accessibility summary
CREATE TABLE ptv.suburb_bus_accessibility_summary AS
SELECT
    suburb_name,
    lga_name,
    COUNT(*) AS residential_mesh_blocks,
    ROUND(AVG(nearest_stop_distance_m)::numeric, 2)
        AS average_distance_m,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY nearest_stop_distance_m)::numeric,
        2
    ) AS median_distance_m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 400
        ) / COUNT(*),
        2
    ) AS pct_within_400m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 800
        ) / COUNT(*),
        2
    ) AS pct_within_800m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m > 800
        ) / COUNT(*),
        2
    ) AS pct_over_800m
FROM ptv.residential_bus_accessibility
WHERE suburb_name IS NOT NULL
GROUP BY suburb_name, lga_name;

-- Show weakest larger suburbs
SELECT *
FROM ptv.suburb_bus_accessibility_summary
WHERE residential_mesh_blocks >= 50
ORDER BY
    pct_over_800m DESC,
    average_distance_m DESC
LIMIT 10;

-- [APPENDIX] LGA accessibility summary
-- Appendix F2: LGA-level bus accessibility
-- Create LGA accessibility summary
CREATE TABLE ptv.lga_bus_accessibility_summary AS
SELECT
    lga_name,
    COUNT(*) AS residential_mesh_blocks,
    ROUND(
        AVG(nearest_stop_distance_m)::numeric,
        2
    ) AS average_distance_m,
    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY nearest_stop_distance_m)::numeric,
        2
    ) AS median_distance_m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 400
        ) / COUNT(*),
        2
    ) AS pct_within_400m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m <= 800
        ) / COUNT(*),
        2
    ) AS pct_within_800m,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE nearest_stop_distance_m > 800
        ) / COUNT(*),
        2
    ) AS pct_over_800m
FROM ptv.residential_bus_accessibility
WHERE lga_name IS NOT NULL
GROUP BY lga_name;

-- Show weakest LGAs
SELECT *
FROM ptv.lga_bus_accessibility_summary
ORDER BY
    pct_over_800m DESC,
    average_distance_m DESC
LIMIT 10;

-- [APPENDIX G] Bus accessibility analysis

-- G1: Create 400 m service accessibility table
CREATE TABLE ptv.residential_bus_service_access AS
SELECT
    r.ogc_fid,
    r.mb_code21,
    r.suburb_name,
    r.lga_name,
    r.areasqkm21,
    r.nearest_stop_distance_m,
    r.geom,
    COALESCE(stops.stops_within_400m, 0) AS stops_within_400m,
    COALESCE(routes.routes_within_400m, 0) AS routes_within_400m
FROM ptv.residential_bus_accessibility r

LEFT JOIN LATERAL (
    SELECT
        COUNT(*) AS stops_within_400m
    FROM ptv.bus_stop_points_mel b
    WHERE ST_DWithin(r.geom, b.geom, 400)
) stops ON TRUE

LEFT JOIN LATERAL (
    SELECT
        COUNT(
            DISTINCT COALESCE(b.route_number, b.route_name)
        ) AS routes_within_400m
    FROM ptv.bus_stop_routes_mel_7855 b
    WHERE ST_DWithin(r.geom, b.geom, 400)
) routes ON TRUE;


-- Verify 400 m service accessibility
SELECT
    COUNT(*) AS residential_mesh_blocks,

    ROUND(
        AVG(stops_within_400m)::numeric,
        2
    ) AS avg_stops_within_400m,

    ROUND(
        AVG(routes_within_400m)::numeric,
        2
    ) AS avg_routes_within_400m,

    COUNT(*) FILTER (
        WHERE stops_within_400m = 0
    ) AS no_stop_within_400m,

    COUNT(*) FILTER (
        WHERE routes_within_400m = 0
    ) AS no_route_within_400m

FROM ptv.residential_bus_service_access;


-- G2: Residential land-area accessibility
SELECT
    ROUND(
        SUM(areasqkm21)::numeric,
        2
    ) AS total_residential_area_sqkm,

    ROUND(
        SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m <= 400
        )::numeric,
        2
    ) AS area_within_400m_sqkm,

    ROUND(
        100.0 * SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m <= 400
        ) / SUM(areasqkm21),
        2
    ) AS pct_area_within_400m,

    ROUND(
        100.0 * SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m <= 800
        ) / SUM(areasqkm21),
        2
    ) AS pct_area_within_800m,

    ROUND(
        SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m > 800
        )::numeric,
        2
    ) AS area_over_800m_sqkm,

    ROUND(
        100.0 * SUM(areasqkm21) FILTER (
            WHERE nearest_stop_distance_m > 800
        ) / SUM(areasqkm21),
        2
    ) AS pct_area_over_800m

FROM ptv.residential_bus_accessibility;

-- [APPENDIX] QGIS heatmap layer
-- Appendix H1: QGIS heatmap preparation
-- Create one record per physical bus-stop location
CREATE TABLE ptv.bus_stop_heatmap_mel AS
SELECT
    ROW_NUMBER() OVER () AS heatmap_id,
    b.geom,
    COUNT(
        DISTINCT COALESCE(b.route_number, b.route_name)
    ) AS route_count
FROM ptv.bus_stop_routes_mel_7855 b
GROUP BY b.geom;

-- Verify heatmap layer
SELECT
    COUNT(*) AS physical_bus_stops,
    MIN(route_count) AS minimum_routes,
    ROUND(AVG(route_count)::numeric, 2) AS average_routes,
    MAX(route_count) AS maximum_routes,
    MIN(ST_SRID(geom)) AS srid
FROM ptv.bus_stop_heatmap_mel;

-- [APPENDIX] QGIS LGA boundary layer
-- Appendix H2: Greater Melbourne LGA boundaries
-- Create LGA boundary layer for QGIS
CREATE TABLE ptv.lga_boundaries_mel AS
SELECT
    lga.lga_name_2021 AS lga_name,
    ST_Union(mb.geom) AS geom
FROM ptv.mb2021_mel mb
JOIN ptv.lga_2021 lga
    ON mb.mb_code21::text = lga.mb_code_2021
WHERE lga.lga_name_2021 IS NOT NULL
  AND lga.lga_name_2021 <> 'Unincorporated Vic'
GROUP BY lga.lga_name_2021;

-- Verify boundary layer
SELECT
    COUNT(*) AS lgas,
    COUNT(geom) AS geometries,
    MIN(ST_SRID(geom)) AS srid
FROM ptv.lga_boundaries_mel;
