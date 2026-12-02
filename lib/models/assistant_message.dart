class AssistantMessage {
  const AssistantMessage({
    required this.content,
    required this.isUser,
    required this.createdAt,
    this.isError = false,
  });
  final String content;
  final bool isUser;
  final DateTime createdAt;
  final bool isError;

  Map<String, dynamic> toJson() => {
        'content': content,
        'isUser': isUser,
        'createdAt': createdAt.toIso8601String(),
        'isError': isError,
      };

  static AssistantMessage? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final content = raw['content'];
    if (content is! String) return null;
    return AssistantMessage(
      content: content,
      isUser: raw['isUser'] == true,
      createdAt: DateTime.tryParse('${raw['createdAt']}') ?? DateTime.now(),
      isError: raw['isError'] == true,
    );
  }
}
