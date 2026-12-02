import 'package:flutter/material.dart';
import '../controllers/assistant_controller.dart';
import '../controllers/house_controller.dart';
import '../core/theme/app_theme.dart';
import '../widgets/chat_bubble.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, required this.controller, required this.houseController});
  final AssistantController controller;
  final HouseController houseController;
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  int _lastCount = 0;
  AssistantController get ai => widget.controller;
  HouseController get house => widget.houseController;

  @override
  void initState() {
    super.initState();
    _lastCount = ai.messages.length;
    ai.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom(animate: false));
  }

  @override
  void dispose() {
    ai.removeListener(_onChanged);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (ai.messages.length != _lastCount || ai.sending) {
      _lastCount = ai.messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    }
  }

  void _toBottom({bool animate = true}) {
    if (!mounted || !_scroll.hasClients) return;
    final end = _scroll.position.maxScrollExtent;
    if (animate) {
      _scroll.animateTo(end, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _scroll.jumpTo(end);
    }
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty || ai.sending) return;
    _input.clear();
    ai.chat(text, overview: house.overview);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: ai,
        builder: (context, _) => Column(children: [
          SizedBox(
            height: 54,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
              _quick('House report', Icons.home_outlined, () => ai.houseOverview(house.overview)),
              _quick('Explain gas sensor', Icons.sensors, () => ai.explainSensor('Kitchen MQ-2 gas sensor', house.overview?.kitchen.gasLevel, house.overview)),
              _quick('Event summary', Icons.history, () => ai.summarizeEvents(house.events, house.overview)),
              _quick('Recommendations', Icons.lightbulb_outline, () => ai.recommendations(house.overview, house.events)),
            ]),
          ),
          Expanded(
            child: ai.messages.isEmpty
                ? const _Welcome()
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    itemCount: ai.messages.length + (ai.sending ? 1 : 0),
                    itemBuilder: (_, i) => i == ai.messages.length ? const TypingIndicator() : ChatBubble(message: ai.messages[i]),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(hintText: 'Ask your Smart House AI…'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  iconSize: 22,
                  padding: const EdgeInsets.all(14),
                  onPressed: ai.sending ? null : _send,
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ]),
            ),
          ),
        ]),
      );

  Widget _quick(String label, IconData icon, VoidCallback action) => Padding(
        padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
        child: ActionChip(avatar: Icon(icon, size: 17), label: Text(label), onPressed: ai.sending ? null : action),
      );
}

class _Welcome extends StatelessWidget {
  const _Welcome();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14)),
              child: Icon(Icons.auto_awesome, size: 40, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text('Smart House AI', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Ask about your home, sensor readings, recent events or recommendations. Tap a suggestion above to start.',
                textAlign: TextAlign.center, style: TextStyle(color: context.mutedText)),
            const SizedBox(height: 10),
            Text('The AI is advisory only. Safety alarms never depend on it.',
                textAlign: TextAlign.center, style: TextStyle(color: context.mutedText, fontSize: 12)),
          ]),
        ),
      );
}
