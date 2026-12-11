# FloraMetric — Plant Monitor

A real-time Flutter dashboard for an IoT plant monitoring project. ESP32 microcontrollers post sensor readings (light, humidity, soil moisture, temperature) to Supabase, and the app shows them live on Android and the web.

## Features

- **Dashboard:** live sensor gauges over Supabase Realtime, with an overall plant status and responsive mobile and desktop layouts.
- **History:** the 20 most recent readings for each sensor.
- **Statistics:** the current week's min, max and average for each sensor, plus a daily bar chart.
- **Plant profile:** pick a plant type (for example Tropical, Hardy or Succulent). The ideal ranges, status colours and advice follow that profile. You can also set a plant photo and details, which are stored on the device.
- **Daily tracking:** time spent wet, moist and dry, and time in high-intensity light today, with care recommendations.

---

## Setup

### 1. Create the Supabase table

In your Supabase project, open **SQL Editor** and run:

```sql
-- Create the table
create table iot_readings (
  id         bigint generated always as identity primary key,
  sensor     text        not null,
  reading    text        not null,   -- numeric types also work; the app parses both
  created_at timestamptz not null default now()
);

-- Enable Row Level Security
alter table iot_readings enable row level security;

-- Allow ESP32 to insert data
create policy "Allow public insert"
on iot_readings for insert to anon
with check (true);

-- Allow Flutter app to read data
create policy "Allow public select"
on iot_readings for select to anon
using (true);
```

#### Sensor values

The `sensor` column must be exactly one of these values:

| `sensor`        | `reading`                               |
|-----------------|-----------------------------------------|
| `light`         | 0–100 (%)                               |
| `humidity`      | 0–100 (%)                               |
| `soil_moisture` | Raw ESP32 ADC value (0–4095); see below |
| `temperature`   | Degrees Celsius                         |

The app converts soil moisture to a percentage using the calibration values in `lib/config/sensor_calibration.dart` (`soilWetRaw` = 1300 → 100%, `soilDryRaw` = 2400 → 0%). Measure these for your own sensor and rebuild the app.

### 2. Enable Realtime

In your Supabase dashboard:
1. Go to **Database → Replication** (or **Table Editor → iot_readings → Realtime**).
2. Enable Realtime on the `iot_readings` table.

Without this, the dashboard won't receive live updates. The initial load still works.

### 3. Configure Supabase credentials

Copy the example constants file:

```bash
cp lib/constants.example.dart lib/constants.dart
```

Then open `lib/constants.dart` and fill in your values:

```dart
static const String supabaseUrl = 'https://<your-project>.supabase.co';
static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

Both values are in your Supabase project under **Settings → API**. Use the **anon public** key, never the service role key. `lib/constants.dart` is gitignored, so your credentials stay out of the repo.

### 4. Install dependencies

```bash
flutter pub get
```

---

## Running

### Android

```bash
# List available devices
flutter devices

# Run on a connected device or emulator
flutter run -d <device-id>
```

You can also press **Run** in Android Studio with a device selected.

### Web (Chrome)

```bash
flutter run -d chrome
```

---

## Building

### Release APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### Web

```bash
flutter build web --release
```

Output: `build/web/`. Deploy this folder to any static host, such as GitHub Pages, Netlify or Vercel.

### App icon

The launcher icon comes from `assets/icon/icon.png`. To regenerate it after changing the image:

```bash
dart run flutter_launcher_icons
```

---

## Project structure

```
lib/
  main.dart                           # Entry point, Supabase init, MaterialApp
  constants.example.dart              # Template for constants.dart (Supabase URL + anon key)
  theme.dart                          # AppTheme: FloraMetric colour tokens and text styles
  config/
    sensor_calibration.dart           # Soil moisture ADC wet/dry calibration
  models/
    sensor_reading.dart               # SensorType, ReadingStatus, SensorReading
    plant_profiles.dart               # Plant profile options (sunlight / water needs)
  services/
    supabase_service.dart             # Supabase queries, Realtime, weekly stats, daily durations
    monitor_profile_service.dart      # Saves the selected plant profile on the device
    monitor_rules_engine.dart         # Wet/moist/dry and light classification, recommendations
    monitor_state_tracker.dart        # Older on-device duration tracking (currently unused)
    profile_threshold_mapper.dart     # Ideal sensor ranges for each plant profile
  screens/
    shell_screen.dart                 # App shell: bottom nav (mobile) / top nav (desktop)
    dashboard_screen.dart             # Live sensor dashboard (mobile + desktop layouts)
    history_screen.dart               # Per-sensor gauge and recent readings
    statistics_screen.dart            # Weekly stats and daily bar charts
    plant_profile_screen.dart         # Plant details, photo and monitor profile
  widgets/
    arc_gauge.dart                    # Animated arc gauge
    sensor_card.dart                  # MobileSensorCard and DesktopSensorCard
    monitor_header.dart               # Duration pills and recommendations
assets/
  fonts/                              # Plus Jakarta Sans (Regular / SemiBold / Bold)
  icon/icon.png                       # App launcher icon
```
