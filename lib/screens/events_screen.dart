import 'package:flutter/material.dart';
import '../controllers/house_controller.dart';
import '../models/house_event.dart';
import 'dashboard_screen.dart' show EventTile;

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key, required this.house});
  final HouseController house;
  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  EventSeverity? _severity; // null = all
  String? _space; // null = all

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.house,
        builder: (context, _) {
          final all = widget.house.events;
          final spaces = all.map((e) => e.space).toSet().toList()..sort();
          final filtered = all.where((e) => (_severity == null || e.level == _severity) && (_space == null || e.space == _space)).toList();
          return Column(children: [
            SizedBox(
              height: 52,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
                _chip('All', _severity == null && _space == null, () => setState(() { _severity = null; _space = null; })),
                _chip('Warnings', _severity == EventSeverity.warning, () => setState(() => _severity = _severity == EventSeverity.warning ? null : EventSeverity.warning)),
                _chip('Critical', _severity == EventSeverity.critical, () => setState(() => _severity = _severity == EventSeverity.critical ? null : EventSeverity.critical)),
                for (final s in spaces) _chip(s, _space == s, () => setState(() => _space = _space == s ? null : s)),
              ]),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: widget.house.refresh,
                child: filtered.isEmpty
                    ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
                        const SizedBox(height: 120),
                        Icon(Icons.history_toggle_off, size: 56, color: Theme.of(context).disabledColor),
                        const SizedBox(height: 12),
                        Center(child: Text(all.isEmpty ? 'No events yet' : 'No events match these filters')),
                      ])
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 90),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(indent: 72),
                        itemBuilder: (_, i) => EventTile(event: filtered[i]),
                      ),
              ),
            ),
          ]);
        },
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
        child: FilterChip(label: Text(label), selected: selected, onSelected: (_) => onTap(), showCheckmark: false),
      );
}
