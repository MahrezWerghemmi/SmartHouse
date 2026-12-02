import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/config/app_config.dart';
import '../models/assistant_message.dart';
import '../models/house_event.dart';
import '../models/house_overview.dart';
import '../repositories/house_repository.dart';
import 'settings_controller.dart';

class AssistantController extends ChangeNotifier {
  AssistantController(this._repository, this._settings) {
    _restore();
  }

  static const _kHistory = 'chat_history';
  final HouseRepository _repository;
  final SettingsController _settings;
  final List<AssistantMessage> messages = [];
  bool sending = false;
  bool _disposed = false;

  void _restore() {
    final raw = _settings.prefs.getString(_kHistory);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        messages.addAll(list.map(AssistantMessage.tryParse).whereType<AssistantMessage>());
      }
    } catch (_) {
      // Corrupt history is simply ignored.
    }
  }

  Future<void> _persist() async {
    final recent = messages.length > AppConfig.maxStoredMessages
        ? messages.sublist(messages.length - AppConfig.maxStoredMessages)
        : messages;
    await _settings.prefs.setString(_kHistory, jsonEncode(recent.map((m) => m.toJson()).toList()));
  }

  Future<void> clear() async {
    messages.clear();
    await _settings.prefs.remove(_kHistory);
    _notify();
  }

  /// [display] is what the user sees in the bubble; [text] is what is sent.
  Future<void> chat(String text, {HouseOverview? overview, String? display}) async {
    final question = text.trim();
    if (question.isEmpty || sending) return;
    messages.add(AssistantMessage(content: display ?? question, isUser: true, createdAt: DateTime.now()));
    sending = true;
    _notify();
    try {
      final answer = await _repository.askAi(question, context: overview?.toContextJson());
      messages.add(AssistantMessage(content: answer, isUser: false, createdAt: DateTime.now()));
    } catch (e) {
      messages.add(AssistantMessage(
        content: 'I could not reach the AI service: $e',
        isUser: false,
        isError: true,
        createdAt: DateTime.now(),
      ));
    } finally {
      sending = false;
      _notify();
      await _persist();
    }
  }

  Future<void> houseOverview(HouseOverview? overview) => chat(
        'Give me a concise status report for Garage, Kitchen and Roof. Identify warnings and missing data. Do not invent readings.',
        overview: overview,
        display: 'House status report',
      );

  Future<void> explainSensor(String sensor, Object? value, HouseOverview? overview) => chat(
        'Explain the latest $sensor sensor reading: $value. Explain what it means, mention that calibrated thresholds are required, and do not invent units or safety limits.',
        overview: overview,
        display: 'Explain the $sensor reading',
      );

  Future<void> summarizeEvents(List<HouseEvent> events, HouseOverview? overview) => chat(
        'Summarize these recent house events, group by room, and highlight important alerts: '
        '${events.map((e) => {'space': e.space, 'description': e.description, 'severity': e.severity, 'timestamp': e.timestamp}).toList()}',
        overview: overview,
        display: 'Summarize recent events',
      );

  Future<void> recommendations(HouseOverview? overview, List<HouseEvent> events) => chat(
        'Give practical smart-home recommendations based only on current readings and these recent events: '
        '${events.map((e) => e.description).toList()}. Separate confirmed facts from suggestions.',
        overview: overview,
        display: 'Recommendations',
      );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
