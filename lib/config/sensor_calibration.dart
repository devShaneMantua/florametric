/// Hardcoded sensor calibration constants.
///
/// Edit these values and rebuild the app when you re-calibrate hardware.
/// There is no runtime settings UI — changes take effect after redeploy.
class SensorCalibration {
  SensorCalibration._();

  // ── Soil moisture (ESP32 ADC raw, typically 0–4095) ──────────────────────

  /// Raw ADC reading in fully saturated / wet soil.
  ///
  /// MEASURE THESE FOR YOUR SENSOR.
  static const double soilWetRaw = 1200;

  /// Raw ADC reading in known-dry soil.
  ///
  /// MEASURE THESE FOR YOUR SENSOR.
  static const double soilDryRaw = 2600;
}
