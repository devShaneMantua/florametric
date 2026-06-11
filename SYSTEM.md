# FloraMetric Plant Monitor

## What the system does

FloraMetric is a Flutter app (Android + Web) displaying real-time sensor data from ESP32 nodes via Supabase Realtime. It also shows a 7-day Statistics page and a Plant Profile page, all accessible via a bottom navigation bar (mobile) or a top tab bar (desktop).

---

## App Structure

Entry point: `lib/main.dart` → `ShellScreen`

### `lib/screens/shell_screen.dart`
Hosts the 3-tab navigation shell:
- **Mobile**: `BottomNavigationBar`-style custom bottom nav with pill active state
- **Desktop**: Custom top tab bar under the brand header
- Tab 0: Monitor (DashboardScreen)
- Tab 1: Stats (StatisticsScreen)
- Tab 2: Plant (PlantProfileScreen)
- Passes `overallStatus` down to `PlantProfileScreen` (derived from Dashboard sensor readings)

---

## Design System (`lib/theme.dart`)

| Token | Value | Use |
|---|---|---|
| `bg` | `#F9FAF8` | Scaffold background |
| `panel` | `#FFFFFF` | Card backgrounds |
| `containerHigh` | `#E7E8E6` | Gauge track, bar track |
| `border` | `#BFC9C1` | Card borders, dividers |
| `textPrimary` | `#191C1B` | Headings, values |
| `textMuted` | `#404943` | Subtitles, labels |
| `primary` | `#0F5238` | Brand green, Good status |
| `critColor` | `#BA1A1A` | Critical status |
| `critContainer` | `#FFDAD6` | Critical badge bg |
| `lowColor` | `#CA8A04` | Low status |
| `lowContainer` | `#FEF3C7` | Low badge bg |
| `goodContainer` | `#B1F0CE` | Good/Optimal badge bg |

Font: **Plus Jakarta Sans** (bundled in `assets/fonts/`)

---

## Responsive Layout

Breakpoint: `700px`

### Mobile (< 700px)
- Bottom nav bar with 3 tabs; active "Plant" tab uses a green pill
- Each page scrolls independently

### Desktop (≥ 700px)
- Top tab bar with brand logo + tabs (Monitor / Stats / Plant)
- Pages use wider, centered card layouts (max-width 1100px for dashboard/stats, 800px for profile)

---

## Screen: Monitor (Dashboard) — `lib/screens/dashboard_screen.dart`

**Unchanged from original** except:
- Now accepts optional `onStatusChanged` callback to bubble overall health status up to `ShellScreen`
- Added `_notifyStatus()` helper that computes overall status (critical > low > good) from all three sensor readings

---

## Screen: Statistics — `lib/screens/statistics_screen.dart` (NEW)

Shows 7-day sensor health trends. Data source: Supabase `iot_readings` table, filtered to the current Monday–Sunday week.

Each sensor card contains:
- Sensor icon (circle) + title
- `BarChart` (fl_chart) — one bar per day (Mon–Sun), colored by status threshold
- Day labels (M T W T F S S)
- MIN / MAX / AVG stats below

Weekly query logic lives in `WeeklyStatsService.fetchWeeklyStats()` in `lib/services/supabase_service.dart`.

**Mobile**: Single-column scroll
**Desktop**: 3-column row layout matching dashboard desktop style

---

## Screen: Plant Profile — `lib/screens/plant_profile_screen.dart` (NEW)

Fields: Plant Name, Species, Location, Start Date, plant photo.

**Persistence**: `shared_preferences` — keys: `plant_name`, `plant_species`, `plant_location`, `plant_date`, `plant_image`

**Photo**: `image_picker` from gallery. Web = `Uint8List` bytes; Mobile = file path. Tapping photo area opens picker.

**View mode**: Shows all fields + STATUS badge derived from `overallStatus` passed from `ShellScreen`
- All sensors Good → "HEALTHY" (green)
- Any Critical → "CRITICAL" (red)
- Otherwise → "LOW" (amber)
- No data → "UNKNOWN"

**Edit mode**: Toggled by EDIT button. Shows text fields + Cancel/Save buttons. Save writes to `SharedPreferences`.

**Mobile**: Full-width card, photo on top
**Desktop**: Card with photo on left (280×320), info on right

---

## Service: `lib/services/supabase_service.dart`

Added `WeeklyStatsService` extension with `fetchWeeklyStats()`:
- Queries `iot_readings` for current week (Monday 00:00 UTC to now)
- Groups by sensor + day-of-week (0=Mon, 6=Sun)
- Returns `Map<SensorType, DailySensorStats>` with `min`, `max`, `avg`, `dailyAvgs` (List of 7 nullable doubles)

---

## Arc Gauge (`lib/widgets/arc_gauge.dart`)
## Sensor Card (`lib/widgets/sensor_card.dart`)

Both **unchanged**.

---

## Dependencies (`pubspec.yaml`)

Added:
- `fl_chart: ^0.69.0` — bar charts on Statistics screen
- `shared_preferences: ^2.3.0` — local plant profile storage
- `image_picker: ^1.1.2` — plant photo from gallery

---

## Database (unchanged)
Table: `iot_readings` — columns: `id`, `sensor` (text), `reading` (float 0–100), `created_at` (timestamp UTC)

## Business Rules (unchanged)
1. Never convert `reading` — already 0–100
2. `.round().clamp(0,100)` before display
3. ≤30 Critical, ≤60 Low, >60 Good
4. Realtime updates only the matching sensor card
5. History screen is static, no Realtime

---

## Key Files Summary

| File | Purpose |
|---|---|
| `lib/main.dart` | App entry — now routes to ShellScreen |
| `lib/screens/shell_screen.dart` | Navigation shell (bottom nav / top tabs) |
| `lib/screens/dashboard_screen.dart` | Real-time sensor monitor (existing, minor callback addition) |
| `lib/screens/history_screen.dart` | Sensor history (existing, unchanged) |
| `lib/screens/statistics_screen.dart` | 7-day bar chart statistics (NEW) |
| `lib/screens/plant_profile_screen.dart` | Plant name/photo/info profile (NEW) |
| `lib/services/supabase_service.dart` | Supabase queries + WeeklyStatsService (extended) |
| `lib/models/sensor_reading.dart` | SensorType, ReadingStatus, SensorReading (unchanged) |
| `lib/theme.dart` | Design tokens (unchanged) |
| `lib/widgets/arc_gauge.dart` | Animated arc gauge (unchanged) |
| `lib/widgets/sensor_card.dart` | Mobile + Desktop sensor cards (unchanged) |
