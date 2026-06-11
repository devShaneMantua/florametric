# FloraMetric Plant Monitor

## What the system does

FloraMetric is a Flutter app (Android + Web) displaying real-time sensor data from ESP32 nodes via Supabase Realtime.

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

Breakpoint: `700px` (`_kDesktopBreakpoint` in `dashboard_screen.dart`)

### Mobile (< 700px) — `_MobileLayout`
- Header: FloraMetric eyebrow + large "Plant Monitoring" title
- Sensor cards in single column using `MobileSensorCard`
- Each card: icon pill + name/subtitle + status badge, large centered arc gauge, linear bar, advice banner

### Desktop (≥ 700px) — `_DesktopLayout`
- Top nav: "FloraMetric | Plant Monitoring" with vertical divider
- 3-column `Row` of `DesktopSensorCard`s with equal flex
- Footer: "© 2026 FloraMetric"
- Each card: ALL-CAPS label + badge, large numeric metric, centered arc gauge with icon, advice banner

---

## Status Labels (per sensor)

| Status | Light | Humidity | Soil |
|---|---|---|---|
| Good (>60%) | Optimal | Optimal | Healthy |
| Low (31–60%) | Low | Low | Low |
| Critical (≤30%) | Critical | Critical | Critical |

Logic in `ReadingStatus.labelFor(SensorType)` in `sensor_reading.dart`.

---

## Arc Gauge (`lib/widgets/arc_gauge.dart`)

- Full-circle (360°) arc, starts at 12 o'clock (-90°), sweeps clockwise
- `_ArcGaugePainter`: CustomPainter with track + fill + rounded caps
- `AnimatedArcGauge`: animates between values (800ms, easeOutCubic)
- Mobile: number + unit centered inside gauge
- Desktop: sensor icon centered inside gauge

---

## Key Files

### `lib/widgets/sensor_card.dart`
Two widgets:
- `MobileSensorCard` — full-width card with large centered gauge + linear bar + advice text
- `DesktopSensorCard` — compact card for 3-col grid, metric display style

### `lib/screens/dashboard_screen.dart`
- `LayoutBuilder` at root selects `_MobileLayout` or `_DesktopLayout`
- Loads data via `SupabaseService.fetchAllLatest()` in parallel
- Subscribes to Realtime INSERT — updates only the affected sensor card

### `lib/screens/history_screen.dart`
- Hero card with animated gauge for latest reading
- List of 20 rows each with mini arc ring, %, status badge, timestamp
- No Realtime — static one-time load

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