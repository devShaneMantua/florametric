# FloraMetric — Plant Monitor

A real-time Flutter dashboard for an IoT project. Reads sensor data (light, humidity, soil moisture) from three ESP32 microcontrollers via Supabase and displays live values on a mobile/web interface.


## Setup

## 1. Configure Supabase credentials

Copy constants.example.dart to constants.dart and fill in your credentials.
Open `lib/constants.dart` and replace the placeholder anon key:

```dart
static const String supabaseUrl = 'https://text.supabase.co';
static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

Your anon key is in your Supabase project → **Settings → API → Project API keys → anon public**.

---

## 2. Supabase Realtime — enable the table

In your Supabase dashboard:
1. Go to **Database → Replication** (or **Table Editor → iot_readings → Realtime**)
2. Enable Realtime on the `iot_readings` table

Without this, the dashboard won't receive live updates (initial load still works).

---

## 3. Install Flutter dependencies

```bash
flutter pub get
```

---

## 4. Run on Android

```bash
# List available devices
flutter devices

# Run on connected device or emulator
flutter run -d <device-id>
```

Or press **Run** in Android Studio with a device selected.

---

## 5. Run on Web (Chrome)

```bash
flutter run -d chrome
```

---

## 6. Build release APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## 7. Build for Web

```bash
flutter build web --release
```

Output: `build/web/` — deploy this folder to any static host (GitHub Pages, Netlify, Vercel).

---

## Project structure
```
lib/
  main.dart                         # Entry, Supabase init, MaterialApp
  constants.dart                    # Supabase URL + anon key
  theme.dart                        # AppTheme — FloraMetric color tokens
  models/sensor_reading.dart        # SensorType, ReadingStatus, SensorReading
  services/supabase_service.dart    # All Supabase queries + Realtime
  screens/
    dashboard_screen.dart           # Responsive home: _MobileLayout / _DesktopLayout
    history_screen.dart             # Per-sensor hero gauge + history list
  widgets/
    arc_gauge.dart                  # Full-circle animated arc gauge CustomPainter
    sensor_card.dart                # MobileSensorCard + DesktopSensorCard
assets/
  fonts/                            # PlusJakartaSans (Regular/SemiBold/Bold)
```

## Supabase Database Setup

Run this in your Supabase project → **SQL Editor**:

```sql
-- Create the table
create table iot_readings (
  id         bigint generated always as identity primary key,
  sensor     text      not null,
  reading    float     not null,
  created_at timestamp default now()
);

-- Allow ESP32 to insert data
create policy "Allow public insert"
on iot_readings for insert to anon
with check (true);

-- Allow Flutter app to read data
create policy "Allow public select"
on iot_readings for select to anon
using (true);

-- Enable Row Level Security
alter table iot_readings enable row level security;
```

Sensor name values must be exactly: `light`, `humidity`, `soil`