import 'package:flutter/material.dart';
import '../controllers/house_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/time_format.dart';
import '../models/house_event.dart';
import '../models/house_overview.dart';
import '../widgets/alert_banner.dart';
import '../widgets/gas_gauge.dart';
import '../widgets/room_status_card.dart';
import '../widgets/sparkline.dart';
import '../widgets/smart_insight_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.house,
    required this.onAskAi,
    required this.onOpenEvents,
    required this.onOpenSettings,
    required this.onEnableDemo,
  });
  final HouseController house;

  /// Opens the assistant and runs the given prompt.
  final void Function(String key) onAskAi;
  final VoidCallback onOpenEvents;
  final VoidCallback onOpenSettings;
  final VoidCallback onEnableDemo;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: house,
        builder: (context, _) {
          final data = house.overview;
          if (house.loading && data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (data == null) {
            return _ErrorState(
                house: house, onSettings: onOpenSettings, onDemo: onEnableDemo);
          }
          return RefreshIndicator(
            onRefresh: house.refresh,
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 720;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(
                    horizontal: wide ? 28 : 16, vertical: 8),
                children: [
                  _Hero(house: house),
                  const SizedBox(height: 14),
                  if (!house.connected)
                    _OfflineNote(
                        message: house.error ?? 'Connection lost',
                        onSettings: onOpenSettings),
                  SmartInsightCard(house: house, data: data),
                  const SizedBox(height: 14),
                  for (final a in house.alerts)
                    AlertBanner(alert: a, onAskAi: () => onAskAi('overview')),
                  _SectionTitle('House overview'),
                  _Grid(columns: wide ? 4 : 2, data: data, house: house),
                  const SizedBox(height: 14),
                  _GasCard(house: house, data: data),
                  const SizedBox(height: 18),
                  _SectionTitle('Recent events',
                      trailing: TextButton(
                          onPressed: onOpenEvents,
                          child: const Text('See all'))),
                  if (house.events.isEmpty)
                    const Card(
                        child: ListTile(
                            leading: Icon(Icons.history),
                            title: Text('No events yet')))
                  else
                    Card(
                      child: Column(children: [
                        for (var i = 0;
                            i < house.events.take(4).length;
                            i++) ...[
                          if (i > 0) const Divider(indent: 64),
                          EventTile(event: house.events[i]),
                        ],
                      ]),
                    ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16))),
                    onPressed: () => onAskAi('overview'),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Ask AI for a house report'),
                  ),
                  const SizedBox(height: 24),
                ],
              );
            }),
          );
        },
      );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.house});
  final HouseController house;

  @override
  Widget build(BuildContext context) {
    final alerts = house.alerts.length;
    final summary = !house.connected
        ? 'Waiting for the Raspberry Pi'
        : alerts == 0
            ? 'Everything looks good'
            : '$alerts ${alerts == 1 ? 'alert needs' : 'alerts need'} your attention';
    final updated = house.lastUpdated;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: alerts > 0 && house.connected
              ? [const Color(0xFFB4382F), const Color(0xFF5A1F3A)]
              : [const Color(0xFF6C5CE7), const Color(0xFF283593)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _StatusPill(house: house),
          const Spacer(),
          if (updated != null)
            Text('Updated ${clock(updated)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
        const SizedBox(height: 18),
        Text(greeting(),
            style: const TextStyle(color: Colors.white70, fontSize: 15)),
        const SizedBox(height: 2),
        Text(summary,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                height: 1.15)),
      ]),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.house});
  final HouseController house;
  @override
  Widget build(BuildContext context) {
    final label = house.isDemo
        ? 'Demo mode'
        : house.connected
            ? 'Live'
            : 'Offline';
    final color = house.isDemo
        ? AppColors.warning
        : house.connected
            ? AppColors.ok
            : Colors.white54;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: Colors.black26, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5)),
      ]),
    );
  }
}

class _OfflineNote extends StatelessWidget {
  const _OfflineNote({required this.message, required this.onSettings});
  final String message;
  final VoidCallback onSettings;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        decoration: BoxDecoration(
            color: context.outlineColor.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const Icon(Icons.cloud_off, size: 18),
          const SizedBox(width: 10),
          Expanded(
              child: Text('$message Showing the last known values.',
                  style: Theme.of(context).textTheme.bodySmall)),
          TextButton(onPressed: onSettings, child: const Text('Settings')),
        ]),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Expanded(
              child: Text(text,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.data, required this.house});
  final int columns;
  final HouseOverview data;
  final HouseController house;

  @override
  Widget build(BuildContext context) {
    final gas = data.kitchen.gasLevel;
    final gasAlert = house.alerts.any((a) => a.id == 'gas');
    final rainAlert = house.alerts.any((a) => a.id == 'rain_open');
    final cards = [
      RoomStatusCard(
        title: 'Garage',
        icon: Icons.garage_outlined,
        value: data.garage.motionDetected ? 'Motion detected' : 'No motion',
        subtitle: 'PIR motion sensor',
        color: data.garage.motionDetected ? AppColors.info : AppColors.ok,
      ),
      RoomStatusCard(
        title: 'Kitchen',
        icon: Icons.kitchen_outlined,
        value: gas == null ? '--' : gas.toStringAsFixed(0),
        subtitle: gasAlert ? 'Above threshold' : 'Gas level normal',
        color: gasAlert ? AppColors.danger : AppColors.ok,
        alert: gasAlert,
      ),
      RoomStatusCard(
        title: 'Roof',
        icon:
            data.roof.rainDetected ? Icons.water_drop : Icons.wb_sunny_outlined,
        value: data.roof.rainDetected ? 'Rain detected' : 'Dry',
        subtitle: 'Rain sensor',
        color: rainAlert
            ? AppColors.warning
            : data.roof.rainDetected
                ? AppColors.info
                : AppColors.ok,
        alert: rainAlert,
      ),
      RoomStatusCard(
        title: 'Roof cover',
        icon: data.roof.covered ? Icons.roofing : Icons.roofing_outlined,
        value: data.roof.covered ? 'Closed' : 'Open',
        subtitle: 'Cover state',
        color: data.roof.covered ? AppColors.ok : AppColors.warning,
      ),
    ];
    return LayoutBuilder(builder: (context, box) {
      const gap = 10.0;
      final w = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final c in cards) SizedBox(width: w, height: 150, child: c)
      ]);
    });
  }
}

class _GasCard extends StatelessWidget {
  const _GasCard({required this.house, required this.data});
  final HouseController house;
  final HouseOverview data;

  @override
  Widget build(BuildContext context) {
    final gasAlert = house.alerts.any((a) => a.id == 'gas');
    final color = gasAlert ? AppColors.danger : AppColors.ok;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('Kitchen air quality',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800))),
            Text('threshold ${house.gasThreshold.toStringAsFixed(0)}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.mutedText)),
          ]),
          const SizedBox(height: 8),
          GasGauge(
              value: data.kitchen.gasLevel?.toDouble(),
              threshold: house.gasThreshold),
          if (data.kitchen.airQualityIndex != null ||
              data.kitchen.co2Ppm != null ||
              data.kitchen.pm25 != null ||
              data.kitchen.voc != null ||
              data.kitchen.temperatureC != null ||
              data.kitchen.humidity != null) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (data.kitchen.airQualityIndex != null)
                _metricChip('AQI', data.kitchen.airQualityIndex!, Icons.air),
              if (data.kitchen.co2Ppm != null)
                _metricChip('CO₂', data.kitchen.co2Ppm!, Icons.co2_outlined,
                    unit: ' ppm'),
              if (data.kitchen.pm25 != null)
                _metricChip('PM2.5', data.kitchen.pm25!, Icons.blur_on,
                    unit: ' µg/m³'),
              if (data.kitchen.voc != null)
                _metricChip('VOC', data.kitchen.voc!, Icons.science_outlined,
                    unit: ' ppb'),
              if (data.kitchen.temperatureC != null)
                _metricChip(
                    'Temp', data.kitchen.temperatureC!, Icons.thermostat,
                    unit: '°C'),
              if (data.kitchen.humidity != null)
                _metricChip('Humidity', data.kitchen.humidity!,
                    Icons.water_drop_outlined,
                    unit: '%'),
            ]),
          ],
          const SizedBox(height: 14),
          Text('Last ${house.gasHistory.length} readings',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.mutedText)),
          const SizedBox(height: 6),
          if (house.gasHistory.length < 2)
            SizedBox(
                height: 90,
                child: Center(
                    child: Text('Collecting data…',
                        style: TextStyle(color: context.mutedText))))
          else
            Sparkline(
                values: house.gasHistory,
                color: color,
                threshold: house.gasThreshold),
        ]),
      ),
    );
  }

  Widget _metricChip(String label, num value, IconData icon,
          {String unit = ''}) =>
      Chip(
        avatar: Icon(icon, size: 16),
        label: Text('$label ${value.toStringAsFixed(0)}$unit'),
        visualDensity: VisualDensity.compact,
      );
}

class EventTile extends StatelessWidget {
  const EventTile({super.key, required this.event});
  final HouseEvent event;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (event.level) {
      EventSeverity.critical => (Icons.warning_rounded, AppColors.danger),
      EventSeverity.warning => (Icons.error_outline_rounded, AppColors.warning),
      EventSeverity.info => (Icons.notifications_none_rounded, AppColors.info),
    };
    return ListTile(
      leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20)),
      title: Text(event.description,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${event.space} · ${relativeTime(event.timestamp)}'),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState(
      {required this.house, required this.onSettings, required this.onDemo});
  final HouseController house;
  final VoidCallback onSettings;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.cloud_off_rounded, size: 64, color: context.mutedText),
              const SizedBox(height: 16),
              Text('Can’t reach your house',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(house.error ?? 'No house data available',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.mutedText)),
              const SizedBox(height: 24),
              FilledButton.icon(
                  onPressed: house.refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again')),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Check server address')),
              TextButton.icon(
                  onPressed: onDemo,
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text('Explore with demo data')),
            ]),
          ),
        ),
      );
}
