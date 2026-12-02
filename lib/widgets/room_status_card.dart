import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Status tile. When [alert] is true it gets a coloured outline and a gentle
/// pulsing glow so problems stand out at a glance.
class RoomStatusCard extends StatefulWidget {
  const RoomStatusCard({
    super.key,
    required this.title,
    required this.icon,
    required this.value,
    required this.subtitle,
    required this.color,
    this.alert = false,
    this.onTap,
  });
  final String title;
  final IconData icon;
  final String value;
  final String subtitle;
  final Color color;
  final bool alert;
  final VoidCallback? onTap;

  @override
  State<RoomStatusCard> createState() => _RoomStatusCardState();
}

class _RoomStatusCardState extends State<RoomStatusCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.alert) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(RoomStatusCard old) {
    super.didUpdateWidget(old);
    if (widget.alert && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.alert && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: widget.alert
              ? [BoxShadow(color: color.withValues(alpha: 0.12 + 0.28 * _pulse.value), blurRadius: 18, spreadRadius: 1)]
              : null,
        ),
        child: child,
      ),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: widget.alert ? color : context.outlineColor, width: widget.alert ? 1.6 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                  child: Icon(widget.icon, color: color, size: 22),
                ),
                const Spacer(),
                Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.title, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: context.mutedText)),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    widget.value,
                    key: ValueKey(widget.value),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(widget.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.mutedText)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
