# FloraMetric Plant Monitor: System Overview

## Introduction

FloraMetric is a real-time plant monitoring system. ESP32 microcontrollers collect environmental readings, Supabase stores them and pushes live updates, and a Flutter app (Android and web) shows the readings, judges them against a chosen plant profile and gives care recommendations.

For setup steps and the database schema, see [README.md](README.md).

## System components

### 1. ESP32 microcontrollers

The ESP32s sit next to the plant and read these sensors:

| Sensor        | `sensor` value  | `reading` sent                                    |
|---------------|-----------------|---------------------------------------------------|
| Light         | `light`         | 0–100 (%)                                         |
| Humidity      | `humidity`      | 0–100 (%)                                         |
| Soil moisture | `soil_moisture` | Raw ADC value (0–4095; lower = wetter)            |
| Temperature   | `temperature`   | Degrees Celsius                                   |

Each device periodically inserts one row per reading into Supabase over HTTP, using the anon key.

### 2. Supabase backend

- **Database:** every reading is a row in the `iot_readings` table (`sensor`, `reading`, `created_at`). `reading` may be text or numeric, and the app parses both. Row Level Security allows anonymous inserts (from the ESP32s) and anonymous selects (from the app).
- **Realtime:** the app subscribes to changes on `iot_readings`, so new readings appear without refreshing.
- **REST API:** the app uses it for the latest readings, history, weekly stats and today's durations.

The app does not use Supabase Authentication.

### 3. Flutter application

The user-facing app. It adapts its layout to the screen width: below 700 px it uses a mobile layout with a bottom nav bar, and at 700 px and wider a desktop layout with a top nav bar. It has three tabs, **Monitor**, **Statistics** and **Plant**. A History screen opens when you tap a sensor card.

## Data flow

```
ESP32 ──HTTP insert──▶ Supabase (iot_readings) ──Realtime──▶ Dashboard
                                │
                                └──REST select──▶ Latest / History / Weekly stats / Today's durations

App ──shared_preferences──▶ Selected plant profile, plant details and photo (on device only)
```

1. **Startup:** `main.dart` initialises Supabase with the values from `lib/constants.dart`, then shows `ShellScreen`.
2. **Dashboard load:** the app fetches the latest reading for each sensor, plus today's soil and light rows to work out durations, then subscribes to Realtime.
3. **New reading:** the app updates that sensor's card, fetches today's durations again, recalculates the recommendations and works out the overall status again.

## Core logic

### Reading normalisation (`models/sensor_reading.dart`)

- Readings arrive as strings or numbers and are parsed to `double`.
- Soil moisture is converted from raw ADC to a percentage using `config/sensor_calibration.dart`: `soilWetRaw` (1300) or lower is 100%, `soilDryRaw` (2400) or higher is 0%, with a linear scale in between. You need to measure these two values for your own sensor.
- Temperature is kept in °C. To draw the gauge, 0–40 °C is mapped onto the 0–100 scale.
- `fromString` accepts both `soil` and `soil_moisture`, but the queries only ask for `soil_moisture`.

### Plant profiles (`models/plant_profiles.dart`, `services/profile_threshold_mapper.dart`)

The user picks one of five profiles. Each profile sets the ideal ranges:

| Profile                      | Light %  | Humidity % | Soil %  | Temp °C |
|------------------------------|----------|------------|---------|---------|
| Tropical (Bright / Moist)    | 60–80    | 60–80      | 55–75   | 18–28   |
| Tropical (Low light / Moist) | 20–40    | 60–80      | 55–75   | 18–28   |
| Hardy (Bright / Moderate)    | 60–80    | 40–60      | 35–55   | 15–30   |
| Succulent (Bright / Dry)     | 70–90    | 20–40      | 15–30   | 20–35   |
| Shade (Low light / Dry)      | 10–25    | 30–50      | 20–40   | 15–25   |

`ProfileThresholdMapper.statusFor` gives each reading one of these statuses:

- **Good:** inside the ideal range.
- **Low** or **High:** outside the range by no more than 15% of the range boundary.
- **Critical:** outside the range by more than 15%.

The dashboard, history and statistics screens all use this for their colours.

The selected profile is saved on the device by `MonitorProfileService`.

### Overall status

`DashboardScreen` works out an overall status from the latest readings: Critical if any reading is critical, otherwise Low if any is low, otherwise Good. It passes this up to `ShellScreen`, which hands it to the Plant tab.

This uses the generic `SensorReading.status` thresholds, not the profile ranges.

### Daily durations and recommendations (`services/supabase_service.dart`, `services/monitor_rules_engine.dart`)

`fetchTodayDurations` loads today's `soil_moisture` and `light` rows (from UTC midnight) and steps through each sensor's readings in time order:

- **Soil:** each raw reading is classified as **wet** (1300 or lower), **dry** (2400 or higher) or **moist** (anything in between). The time until the next reading is added to that state's total.
- **Light:** readings above 80% count as **high-intensity**, and the time until the next reading is added to the high-light total.
- If two readings are more than 15 minutes apart, only 15 minutes is counted. This stops the device being offline from inflating the totals.

`MonitorRulesEngine` compares these totals with limits taken from the profile's sunlight and water needs:

| Limit                      | High            | Medium | Low             |
|----------------------------|-----------------|--------|-----------------|
| Expected high-light time   | 4h (sunlight)   | n/a    | 1h (sunlight)   |
| Too much high-light time   | 7h (sunlight)   | n/a    | 2h (sunlight)   |
| Max dry time (water)       | 2h              | 6h     | 12h             |
| Max wet time (water)       | 12h             | 8h     | 4h              |
| Moist warn / bad (water)   | 16h / 20h       | 10h / 14h | 6h / 10h     |

From these comparisons it produces:

- **Pill colours** (good, warn or bad) for the high-light, wet, moist and dry durations in the dashboard header (`widgets/monitor_header.dart`). For wet and dry, more than twice the limit counts as bad.
- **Recommendations:** one sunlight message (low, too strong or on track), plus moisture warnings when a limit is exceeded. If there are no moisture warnings, a moisture summary is shown instead.

`services/monitor_state_tracker.dart` is an earlier, on-device way of building up these totals. It is still in the codebase, but the calls to it in `dashboard_screen.dart` are commented out. Durations now come from the database, so they are the same on every device and survive restarts.

### Weekly statistics (`WeeklyStatsService.fetchWeeklyStats`)

Fetches every reading since Monday 00:00 UTC of the current week. It converts soil readings to percentages, groups the readings by sensor and local day of the week, and returns the min, max and average for each sensor, plus a daily average for each day from Monday to Sunday. The Statistics screen draws these as bar charts.

## Codebase structure

```
lib/
  main.dart                       # Entry point: Supabase init, MaterialApp → ShellScreen
  constants.example.dart          # Template for the gitignored constants.dart (URL + anon key)
  theme.dart                      # AppTheme: colour tokens and Plus Jakarta Sans text styles
  config/
    sensor_calibration.dart       # Soil moisture ADC wet/dry endpoints
  models/
    sensor_reading.dart           # SensorType, ReadingStatus, SensorReading (parsing + normalisation)
    plant_profiles.dart           # SunlightProfile, WaterProfile, the five profile options
  services/
    supabase_service.dart         # Latest/history queries, Realtime, weekly stats, today's durations
    monitor_profile_service.dart  # Load/save the selected profile (shared_preferences)
    monitor_rules_engine.dart     # Soil/light classification, duration limits, pill levels, recommendations
    monitor_state_tracker.dart    # Older on-device duration tracking (currently unused)
    profile_threshold_mapper.dart # Ideal ranges for each profile and the status for each reading
  screens/
    shell_screen.dart             # Navigation shell (bottom nav on mobile, top nav on desktop)
    dashboard_screen.dart         # Monitor tab: live sensor cards, durations, recommendations
    history_screen.dart           # Gauge for one sensor and its 20 most recent readings
    statistics_screen.dart        # Statistics tab: weekly min/max/avg and daily bar charts
    plant_profile_screen.dart     # Plant tab: plant details, photo, profile picker, ideal ranges
  widgets/
    arc_gauge.dart                # Animated arc gauge (CustomPainter)
    sensor_card.dart              # MobileSensorCard, DesktopSensorCard
    monitor_header.dart           # Duration pills and recommendation list
assets/
  fonts/                          # Plus Jakarta Sans (Regular / SemiBold / Bold)
  icon/icon.png                   # Launcher icon source for flutter_launcher_icons
```

## Local storage

Everything below is stored in `shared_preferences` on the device and is never sent to Supabase:

- The selected plant profile.
- Plant details: name, species, location, start date and description.
- The plant photo, stored as a base64 string. It is chosen with `image_picker`.

## Dependencies

From `pubspec.yaml`:

| Package                  | Purpose                                         |
|--------------------------|-------------------------------------------------|
| `supabase_flutter`       | Supabase client: queries and Realtime           |
| `fl_chart`               | Bar charts on the Statistics screen             |
| `shared_preferences`     | Local storage for the profile and plant details |
| `image_picker`           | Picking the plant photo                         |
| `flutter_launcher_icons` | (dev) Generating the app launcher icon          |
| `flutter_lints`          | (dev) Lint rules                                |

There is no state-management package. Each screen manages its own state with `StatefulWidget`/`setState`.
