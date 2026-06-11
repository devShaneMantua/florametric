import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sensor_reading.dart';

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  static Future<SensorReading?> fetchLatest(SensorType sensor) async {
    final response = await _client
        .from('iot_readings')
        .select('sensor, reading, created_at')
        .eq('sensor', sensor.name)
        .order('created_at', ascending: false)
        .limit(1);

    if (response.isEmpty) return null;
    return SensorReading.fromMap(response.first as Map<String, dynamic>);
  }

  static Future<Map<SensorType, SensorReading?>> fetchAllLatest() async {
    final results = await Future.wait([
      fetchLatest(SensorType.light),
      fetchLatest(SensorType.humidity),
      fetchLatest(SensorType.soil),
    ]);
    return {
      SensorType.light:    results[0],
      SensorType.humidity: results[1],
      SensorType.soil:     results[2],
    };
  }

  static Future<List<SensorReading>> fetchHistory(SensorType sensor) async {
    final response = await _client
        .from('iot_readings')
        .select('sensor, reading, created_at')
        .eq('sensor', sensor.name)
        .order('created_at', ascending: false)
        .limit(20);

    return (response as List<dynamic>)
        .map((row) => SensorReading.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  static RealtimeChannel subscribeToInserts(
      void Function(SensorReading) onInsert) {
    return _client
        .channel('public:iot_readings')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'iot_readings',
          callback: (payload) {
            try {
              onInsert(SensorReading.fromMap(payload.newRecord));
            } catch (_) {}
          },
        )
        .subscribe();
  }

  static Future<void> unsubscribe(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}
