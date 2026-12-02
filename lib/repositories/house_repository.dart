import '../controllers/settings_controller.dart';
import '../core/network/api_client.dart';
import '../models/house_event.dart';
import '../models/house_overview.dart';
import '../services/demo_data_source.dart';

/// Single access point for house data.
/// Uses Raspberry Pi REST API or local simulation in Demo mode.
class HouseRepository {
  HouseRepository(this._api, this._settings, this._demo);

  final ApiClient _api;
  final SettingsController _settings;
  final DemoDataSource _demo;

  bool get isDemo => _settings.demoMode;

  Future<HouseOverview> getOverview() async {
    if (isDemo) return _demo.next();
    return HouseOverview.fromJson(
      await _api.get('/api/house/status'),
    );
  }

  Future<List<HouseEvent>> getEvents() async {
    if (isDemo) return _demo.events();

    final data = await _api.get('/api/history');
    final raw = data['events'];

    if (raw is! List) return [];

    return raw
        .whereType<Map<String, dynamic>>()
        .map(HouseEvent.fromJson)
        .toList();
  }

  Future<String> askAi(
      String message, {
        Map<String, dynamic>? context,
      }) async {
    if (isDemo) {
      await Future<void>.delayed(
        const Duration(milliseconds: 900),
      );
      return _demo.reply(message, context);
    }

    final prompt = context == null
        ? message
        : '$message\n\nCurrent verified house data (JSON): $context';

    final data = await _api.post(
      '/api/ai/chat',
      {'message': prompt},
    );

    return (data['response'] ?? data['answer'] ?? 'No AI response')
        .toString();
  }

  /// Test Raspberry Pi connection.
  Future<void> testConnection() async {
    await _api.get('/api/house/status');
  }

  /// Silence the buzzer.
  /// The app can only send OFF, never ON.
  Future<String> silenceBuzzer() async {
    if (isDemo) {
      throw const ApiException(
        'Turn off Demo mode before controlling real devices.',
      );
    }

    final data = await _api.post(
      '/api/controls/kitchen/buzzer',
      {'enabled': false},
    );

    if (data['success'] == false) {
      throw ApiException(
        (data['message'] ?? 'Could not silence the buzzer.')
            .toString(),
      );
    }

    return (data['message'] ?? 'Buzzer silenced.').toString();
  }

  /// Raspberry Pi verifies the garage access code.
  Future<String> openGarageWithCode(String code) async {
    if (isDemo) {
      throw const ApiException(
        'Turn off Demo mode before sending a garage command.',
      );
    }

    final data = await _api.post(
      '/api/garage/open',
      {'code': code},
    );

    if (data['success'] == false || data['opened'] == false) {
      throw ApiException(
        (data['message'] ?? 'The Raspberry Pi rejected the garage code.')
            .toString(),
      );
    }

    return (data['message'] ?? 'Garage open command accepted.')
        .toString();
  }

  /// Open or close the roof cover.
  Future<String> setRoofCover(bool covered) async {
    if (isDemo) {
      throw const ApiException(
        'Turn off Demo mode before controlling real devices.',
      );
    }

    final data = await _api.post(
      '/api/controls/roof/cover',
      {'covered': covered},
    );

    if (data['success'] == false) {
      throw ApiException(
        (data['message'] ?? 'The Raspberry Pi rejected the command.')
            .toString(),
      );
    }

    return (data['message'] ?? 'Roof cover command sent to the Raspberry Pi.')
        .toString();
  }
}