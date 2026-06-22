# FloraMetric Plant Monitor System Overview

## Introduction

The FloraMetric Plant Monitor is a real-time monitoring system designed to provide users with insights into their plant's environment. It leverages IoT capabilities with ESP32 microcontrollers to collect environmental data, Supabase as a backend for data storage and real-time updates, and a Flutter application for user interface and data visualization.

## System Components and Connectivity

The system consists of three primary components:

1.  **ESP32 Microcontrollers:** These are the physical devices deployed near plants. Each ESP32 is equipped with sensors to measure crucial environmental parameters such as:
    *   Light Intensity
    *   Humidity
    *   Soil Moisture
    *   Temperature

    The ESP32s are programmed to read data from these sensors and transmit it periodically to the Supabase backend.

2.  **Supabase Backend:** Supabase serves as the cloud-based backend for FloraMetric. It performs the following key functions:
    *   **Database:** Stores all the sensor readings in the `iot_readings` table. This table logs sensor type, reading value, and a timestamp (`created_at`). Row Level Security (RLS) is configured to allow anonymous inserts from ESP32s and anonymous selects for the Flutter app.
    *   **Realtime Subscriptions:** Supabase Realtime enables the Flutter app to receive live updates of sensor data as soon as they are posted by the ESP32s. This is crucial for the real-time monitoring aspect.
    *   **API:** While not explicitly detailed in the provided code, Supabase implicitly provides an API for data access, which the Flutter app utilizes for initial data loading and historical queries.

3.  **Flutter Application:** This is the user-facing application, built with Flutter, providing a responsive interface for both mobile and web platforms. Its responsibilities include:
    *   **Data Ingestion & Display:** Connects to Supabase to fetch current and historical sensor data. It displays this data in real-time using Supabase Realtime subscriptions.
    *   **User Interface:** Presents data in an intuitive and visually appealing manner, adapting its layout for different screen sizes (mobile vs. desktop).
    *   **Data Visualization:** Utilizes charts (e.g., `BarChart` from `fl_chart`) to show trends over time.
    *   **Plant Profile Management:** Allows users to store and manage information about their plants, including name, species, location, start date, and a photo, using `shared_preferences` for local persistence.

**Connectivity Flow:**

ESP32 (Sensor Data) → **HTTP POST Request** → Supabase API (Database Insert) → Supabase Realtime → Flutter App (Data Subscription & Display)

Flutter App (User Input) → `shared_preferences` (Local Storage for Plant Profile)

Flutter App (Data Query) → Supabase API (Database Select for History/Stats)

## Codebase Structure and Key Files

The Flutter project follows a structured approach:

*   **`lib/`**: Contains all the Dart source code.
    *   **`main.dart`**: The application's entry point. It initializes Supabase and sets up the root `MaterialApp`, often navigating to the `ShellScreen`.
    *   **`constants.dart`**: Holds static constants, most importantly the Supabase URL and anonymous key, which are essential for establishing a connection to the backend.
    *   **`theme.dart`**: Defines the application's visual design system, including color tokens (`bg`, `panel`, `primary`, `critColor`, etc.) and font styles (`Plus Jakarta Sans`). This ensures a consistent look and feel across the app.
    *   **`models/sensor_reading.dart`**: Defines data structures like `SensorType`, `ReadingStatus`, and `SensorReading` to represent sensor data and its status (Good, Low, Critical).
    *   **`services/supabase_service.dart`**: Contains all the logic for interacting with Supabase. This includes functions for fetching initial data, subscribing to realtime updates, and querying historical data (e.g., `fetchWeeklyStats()` for the Statistics screen).
    *   **`screens/`**: This directory houses the UI for different parts of the application:
        *   **`shell_screen.dart`**: Acts as the main navigation container, hosting either a bottom navigation bar (mobile) or a top tab bar (desktop). It manages the overall app structure and transitions between different views.
        *   **`dashboard_screen.dart`**: Displays the real-time sensor readings. It has been updated to calculate an `overallStatus` based on the readings and pass it up to the `ShellScreen`.
        *   **`history_screen.dart`**: Shows historical data for each sensor (though its implementation details are not elaborated here, it's part of the navigation).
        *   **`statistics_screen.dart` (NEW)**: A new screen that visualizes 7-day trends for each sensor using `BarChart`. It fetches weekly data via `supabase_service.dart`.
        *   **`plant_profile_screen.dart` (NEW)**: Another new screen dedicated to managing plant details (name, species, photo, etc.). It uses `shared_preferences` for local persistence and `image_picker` for photo selection.
    *   **`widgets/`**: Contains reusable UI components:
        *   **`arc_gauge.dart`**: A custom painter widget for displaying animated circular gauges, likely used for sensor readings.
        *   **`sensor_card.dart`**: A reusable widget for displaying individual sensor data, adaptable for both mobile and desktop layouts.

*   **`assets/`**: Contains static assets.
    *   **`fonts/`**: Includes font files like `Plus Jakarta Sans`.

## Key Features and Functionality

*   **Real-time Monitoring:** Live updates of sensor data (light, humidity, soil moisture, temperature) are displayed on the dashboard via Supabase Realtime.
*   **Historical Data Visualization:** The Statistics screen provides a 7-day trend analysis for each sensor using bar charts.
*   **Plant Profile Management:** Users can personalize the app by adding and editing details about their plants, including photos, stored locally using `shared_preferences`.
*   **Responsive Design:** The UI adapts seamlessly to different screen sizes, offering an optimized experience on both mobile devices and desktops.
*   **Status Indicators:** Sensor readings are color-coded (Good, Low, Critical) to quickly convey the plant's health status. An overall plant health status is derived and displayed on the Plant Profile screen.

## Technologies Used

*   **Frontend Framework:** Flutter
*   **Backend & Database:** Supabase (PostgreSQL, Realtime, Authentication)
*   **IoT Integration:** ESP32 microcontrollers
*   **Data Visualization:** `fl_chart` package for `BarChart`
*   **Local Storage:** `shared_preferences` package
*   **Image Handling:** `image_picker` package

## Dependencies

The project relies on several key packages listed in `pubspec.yaml`:

*   `supabase` for Supabase client interactions.
*   `flutter_bloc` or similar state management (implied by common Flutter patterns, though not explicitly detailed).
*   `fl_chart` for charting.
*   `shared_preferences` for local persistence.
*   `image_picker` for image selection.

This comprehensive overview should provide a solid foundation for understanding the FloraMetric Plant Monitor system and its codebase.
