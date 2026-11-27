# Melbourne Bus Accessibility — PostGIS Spatial Analysis

A spatial database project analysing **residential access to bus services across Greater Melbourne** using PostgreSQL/PostGIS, Public Transport Victoria GTFS data, Australian Statistical Geography Standard (ASGS) 2021 boundaries, and QGIS.

The project measures how close residential areas are to physical bus stops, how many bus services are available within walking-distance thresholds, and how accessibility varies across suburbs and Local Government Areas.

![Bus Service Accessibility in Greater Melbourne](Bus_Service_Accessibility_Greater_Melbourne.png)

## Project Overview

Public transport accessibility affects how easily residents can reach employment, education, health care, and other daily activities.

This project evaluates **bus accessibility across Greater Melbourne** from a residential spatial perspective.

The analysis focuses on three questions:

- How far are residential areas from their nearest physical bus stop?
- How many bus stops and distinct bus services are available within 400 metres?
- Which suburbs and LGAs show comparatively strong or weak bus accessibility?

The workflow combines large-scale GTFS transit data with Australian spatial boundaries and performs the analysis directly inside PostgreSQL/PostGIS.

## Technologies

- PostgreSQL
- PostGIS
- SQL
- QGIS
- DBeaver
- Docker
- GTFS transit data
- ASGS 2021 spatial data
- Spatial indexing with GiST

## Data Sources

The analysis uses:

### Public Transport Victoria GTFS

GTFS tables used include:

- `agency`
- `calendar`
- `calendar_dates`
- `routes`
- `shapes`
- `stops`
- `stop_times`
- `trips`

The restored transit data included approximately:

- **8.12 million** stop-time records
- **9.76 million** shape records
- **236,613** trips
- **27,821** stop records
- **3,300** routes

### Australian Statistical Geography Standard 2021

Spatial and allocation data included:

- Mesh Blocks
- Suburbs and Localities
- Local Government Areas

The analysis is restricted to Mesh Blocks classified as part of **Greater Melbourne**.

## Data Restoration

The GTFS and ASGS datasets were restored into a PostgreSQL schema named `ptv`.

![Restored Tables](Task1_All_Restored_Tables.png)

The workflow validates table restoration using row counts and geometry checks before beginning the spatial analysis.

## Spatial Preprocessing

### Greater Melbourne Mesh Blocks

The national Mesh Block dataset was reduced to:

```sql
gcc_name21 = 'Greater Melbourne'
```

This produced:

**59,483 Greater Melbourne Mesh Blocks**

![Greater Melbourne Mesh Block Creation](Task2_Residential_MeshBlocks_Creation_Verification.png)

### Residential Study Area

The project focuses on residential accessibility by selecting:

```sql
mb_cat21 = 'Residential'
```

This produced:

- **46,608 residential Mesh Blocks**
- **2,329.48 km² of residential land**
- **489 suburbs**
- **35 LGAs**

Each residential Mesh Block was linked to its corresponding suburb and LGA.

## Bus Stop Preparation

The original GTFS stop table contains latitude and longitude but no PostGIS geometry.

Point geometries were created using:

```sql
ST_SetSRID(
    ST_MakePoint(stop_lon, stop_lat),
    7844
)
```

The coordinates use **GDA2020 — EPSG:7844**.

Bus services were identified using:

```sql
route_type = 3
```

GTFS stops, stop times, trips, and routes were joined to create a Greater Melbourne bus stop–route dataset.

The resulting dataset contained:

- **28,749 stop-route records**
- **376 route numbers**

## Physical Bus Stop Locations

Repeated GTFS `stop_id` values were investigated during preprocessing.

Some repeated identifiers represented different names or physical coordinates, so accessibility was calculated using **distinct physical bus-stop locations rather than relying only on stop identifiers**.

The final analysis used:

**18,959 unique physical bus-stop locations**

## Coordinate Transformation

Distance analysis requires a projected coordinate reference system measured in metres.

Residential Mesh Block points and bus stops were transformed from:

```text
EPSG:7844 — GDA2020
```

to:

```text
EPSG:7855 — GDA2020 / MGA Zone 55
```

Residential representative points were generated using:

```sql
ST_PointOnSurface()
```

This guarantees that the representative point lies within its Mesh Block polygon.

## Nearest Bus Stop Analysis

For every residential Mesh Block, the nearest physical bus stop was identified using PostGIS nearest-neighbour searching.

The implementation uses the PostGIS KNN operator:

```sql
ORDER BY residential_geom <-> bus_stop_geom
LIMIT 1
```

Exact distance was then calculated using:

```sql
ST_Distance()
```

### Overall Results

Across **46,608 residential Mesh Blocks**:

| Measure | Result |
|---|---:|
| Average distance to nearest bus stop | **296.67 m** |
| Median distance | **201.58 m** |
| Within 400 m | **81.00%** |
| Within 800 m | **95.56%** |
| More than 800 m | **4.44%** |

Distance bands:

- **37,752** Mesh Blocks were within 400 m
- **6,786** were between 401–800 m
- **2,070** were more than 800 m away

## Service Availability Within 400 Metres

Accessibility was also measured using the number of nearby physical bus stops and distinct bus services.

PostGIS `ST_DWithin()` was used to identify services within a **400 m radius**.

On average, each residential Mesh Block had:

- **5.00 physical bus stops within 400 m**
- **1.94 distinct bus services within 400 m**

However:

**8,856 residential Mesh Blocks had no bus stop or bus service within 400 m.**

Where `route_short_name` was unavailable, `route_long_name` was used as a fallback service identifier.

## Suburb-Level Analysis

Accessibility varies considerably across Greater Melbourne.

### Strong Accessibility Example — Brunswick West

Among suburbs with at least 50 residential Mesh Blocks:

- **100%** were within 400 m of a bus stop
- Average nearest-stop distance: **122.63 m**

Other strongly served areas included:

- Fairfield
- Sunshine
- Footscray
- Box Hill
- Port Melbourne

### Weak Accessibility Example — Kalkallo

Kalkallo showed substantially weaker bus accessibility:

- Only **15.79%** of residential Mesh Blocks were within 400 m
- **67.11%** were more than 800 m from a bus stop
- **84.21%** had no bus service within 400 m
- Average nearest-stop distance: **957.69 m**
- Average services within 400 m: **0.16**

The results highlight a clear accessibility difference between many established metropolitan suburbs and some outer or peri-urban areas.

## LGA-Level Analysis

Accessibility was also aggregated by Local Government Area.

Relatively weak accessibility was observed in areas including:

- Murrindindi
- Macedon Ranges
- Mitchell
- Cardinia
- Mornington Peninsula

Murrindindi recorded **59.26%** of residential Mesh Blocks more than 800 m from a bus stop, although only 27 residential Mesh Blocks from that LGA were present in the Greater Melbourne study area, so the result should be interpreted cautiously.

Strong results were observed in areas including:

- Moreland
- Maribyrnong
- Bayside
- Darebin
- Whitehorse
- Kingston

## Residential Land-Area Analysis

Mesh Block counts alone can hide important spatial differences.

Although:

**81.00% of residential Mesh Blocks were within 400 m**

those Mesh Blocks represented only:

**53.91% of total residential land area**

Similarly:

| Accessibility | Mesh Block Coverage | Residential Land Coverage |
|---|---:|---:|
| Within 400 m | **81.00%** | **53.91%** |
| Within 800 m | **95.56%** | **71.52%** |

Approximately **663.52 km²**, or **28.48% of residential land area**, belonged to Mesh Blocks whose representative points were more than 800 m from the nearest bus stop.

This suggests that highly accessible Mesh Blocks tend to be smaller and concentrated in denser metropolitan areas, while larger residential Mesh Blocks are more strongly represented among areas with weaker bus proximity.

## QGIS Visualisation

A QGIS heatmap was created from the **18,959 physical bus-stop locations**.

Each location was weighted by the number of distinct routes serving that stop.

The map shows stronger bus-service intensity through much of inner and middle Melbourne and lower intensity across many outer areas.

![Greater Melbourne Bus Accessibility Heatmap](Bus_Service_Accessibility_Greater_Melbourne.png)

## Spatial SQL Techniques Demonstrated

This project demonstrates practical use of:

- `ST_MakePoint`
- `ST_SetSRID`
- `ST_Transform`
- `ST_PointOnSurface`
- `ST_Intersects`
- `ST_Distance`
- `ST_DWithin`
- `ST_Union`
- PostGIS KNN nearest-neighbour search using `<->`
- Lateral joins
- Spatial aggregation
- GiST spatial indexes
- Coordinate reference system transformation
- Geometry validation
- Spatial accessibility classification

## Performance Optimisation

The GTFS datasets contain millions of records, so indexes were created for both relational joins and spatial operations.

Examples include:

```sql
CREATE INDEX stops_geom_gix
ON ptv.stops
USING GIST (geom);
```

and relational indexes on:

- `stop_id`
- `trip_id`
- `route_id`

`ANALYZE` was also used after creating major analytical tables to update PostgreSQL statistics.

## Repository Structure

```text
melbourne-bus-accessibility-postgis/
│
├── bus_accessibility_analysis.sql
├── FIT5137_A3_Bus_Accessibility.qgz
├── Bus_Service_Accessibility_Greater_Melbourne.png
├── Task1_All_Restored_Tables.png
├── Task2_Residential_MeshBlocks_Creation_Verification.png
└── README.md
```

## Running the Analysis

The complete workflow is contained in:

```text
bus_accessibility_analysis.sql
```

The script covers:

1. PostgreSQL schema setup
2. GTFS data restoration
3. ASGS data restoration and validation
4. Greater Melbourne spatial filtering
5. Bus-stop geometry creation
6. Residential Mesh Block preparation
7. Suburb and LGA integration
8. Physical bus-stop identification
9. Coordinate transformation
10. Nearest-stop analysis
11. 400 m service-availability analysis
12. Suburb and LGA aggregation
13. Residential land-area analysis
14. QGIS heatmap preparation

The project was developed using PostgreSQL/PostGIS running in Docker and queried through DBeaver.

## Key Findings

The analysis shows that **bus accessibility is generally strong when measured by the number of residential Mesh Blocks**, with 81% located within 400 m of a physical bus stop.

However, the land-area analysis reveals a more nuanced picture: those well-served Mesh Blocks account for only 53.91% of residential land area.

Inner and middle metropolitan areas generally show stronger proximity and service intensity, while several outer and peri-urban locations have both greater distances to bus stops and fewer nearby service options.

Kalkallo is a particularly clear example of this disparity.

## Limitations

Several limitations should be considered when interpreting the results:

- Mesh Block representative points approximate residential access rather than individual household locations.
- Straight-line spatial distance is used rather than pedestrian-network walking distance.
- Route counts do not account for service frequency.
- Operating hours, reliability, travel time, and route directness are not included.
- Population counts at Mesh Block level were not available for this analysis.
- The project evaluates bus accessibility only; rail and tram accessibility are outside its scope.

Therefore, the results represent **spatial bus accessibility**, not complete multimodal public transport accessibility.

## Data Availability

The original GTFS and ASGS source datasets are not redistributed in this repository.

The repository contains the SQL analysis, QGIS project, supporting screenshots, and final spatial visualisation required to demonstrate the workflow.

## Author

**Arham Chowdary**

Master of Data Science  
Spatial Databases · PostgreSQL · PostGIS · SQL · QGIS · Geospatial Analytics
