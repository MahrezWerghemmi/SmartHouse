enum EventSeverity { info, warning, critical }

class HouseEvent {
  const HouseEvent({
    required this.space,
    required this.description,
    required this.timestamp,
    this.severity = 'info',
  });
  final String space;
  final String description;
  final String timestamp;
  final String severity;

  factory HouseEvent.fromJson(Map<String, dynamic> json) => HouseEvent(
        space: (json['space'] ?? json['room'] ?? 'House').toString(),
        description: (json['description'] ?? json['event'] ?? json['message'] ?? 'Event').toString(),
        timestamp: (json['timestamp'] ?? json['created_at'] ?? '').toString(),
        severity: (json['severity'] ?? json['level'] ?? 'info').toString(),
      );

  EventSeverity get level {
    switch (severity.toLowerCase()) {
      case 'critical':
      case 'danger':
      case 'error':
      case 'alert':
        return EventSeverity.critical;
      case 'warning':
      case 'warn':
        return EventSeverity.warning;
      default:
        return EventSeverity.info;
    }
  }

  DateTime? get time => DateTime.tryParse(timestamp);
}
