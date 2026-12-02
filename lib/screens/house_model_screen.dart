import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../controllers/house_controller.dart';
import '../core/theme/app_theme.dart';
import '../widgets/house_scene_painter.dart';

class HouseModelScreen extends StatefulWidget {
  const HouseModelScreen({super.key, required this.house});
  final HouseController house;

  @override
  State<HouseModelScreen> createState() => _HouseModelScreenState();
}

class _HouseModelScreenState extends State<HouseModelScreen> {
  double _yaw = -.35;
  double _pitch = -.08;
  double _zoom = 1;
  double _gestureScale = 1;

  void _zoomBy(double amount) =>
      setState(() => _zoom = (_zoom + amount).clamp(.75, 1.8).toDouble());

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.house,
        builder: (context, _) {
          final data = widget.house.overview;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          onScaleStart: (_) => _gestureScale = 1,
                          onScaleUpdate: (details) => setState(() {
                            _yaw = (_yaw - details.focalPointDelta.dx * .009) %
                                (2 * math.pi);
                            _pitch = (_pitch + details.focalPointDelta.dy * .006)
                                .clamp(-.72, .72)
                                .toDouble();
                            if (details.scale != _gestureScale) {
                              _zoom = (_zoom * details.scale / _gestureScale)
                                  .clamp(.75, 1.8)
                                  .toDouble();
                              _gestureScale = details.scale;
                            }
                          }),
                          child: CustomPaint(
                            painter: HouseScenePainter(
                              yaw: _yaw,
                              pitch: _pitch,
                              zoom: _zoom,
                              connected: widget.house.connected,
                              garageMotion: data?.garage.motionDetected ?? false,
                              garageVehiclePresent: widget.house.vehiclePresent,
                              garageDoorOpen: data?.garage.doorOpen,
                              garageDistance: data?.garage.distanceCm,
                              gas: data?.kitchen.gasLevel,
                              gasThreshold: widget.house.gasThreshold,
                              buzzer: data?.kitchen.buzzerActive,
                              fan: data?.kitchen.fanActive,
                              livingMotion: data?.livingRoom.motionDetected,
                              livingFan: data?.livingRoom.fanActive,
                              rain: data?.roof.rainDetected ?? false,
                              covered: data?.roof.covered ?? false,
                              roofServo: data?.roof.servoActive,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Column(
                            children: [
                              _ViewButton(icon: Icons.add, onPressed: () => _zoomBy(.12)),
                              const SizedBox(height: 7),
                              _ViewButton(icon: Icons.remove, onPressed: () => _zoomBy(-.12)),
                              const SizedBox(height: 7),
                              _ViewButton(
                                icon: Icons.center_focus_strong,
                                onPressed: () => setState(() {
                                  _yaw = -.35;
                                  _pitch = -.08;
                                  _zoom = 1;
                                }),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .55),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                child: Text('Drag to rotate · Pinch or use + / − to zoom',
                                    style: TextStyle(color: Colors.white, fontSize: 11)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _HouseStatusPanel(house: widget.house),
              ],
            ),
          );
        },
      );
}

class _ViewButton extends StatelessWidget {
  const _ViewButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.black.withValues(alpha: .58),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(width: 40, height: 40, child: Icon(icon, color: Colors.white, size: 19)),
        ),
      );
}

class _HouseStatusPanel extends StatelessWidget {
  const _HouseStatusPanel({required this.house});
  final HouseController house;

  @override
  Widget build(BuildContext context) {
    final data = house.overview;
    final tiles = [
      _StatusData('Kitchen', Icons.sensors, 'Gas ${data?.kitchen.gasLevel?.toStringAsFixed(0) ?? '--'} · Fan ${_onOff(data?.kitchen.fanActive)}', data?.kitchen.gasLevel != null && data!.kitchen.gasLevel! >= house.gasThreshold ? AppColors.danger : AppColors.ok),
      _StatusData('Garage', Icons.garage_outlined, '${house.vehiclePresent ? 'Car detected' : 'No car'} · ${data?.garage.doorOpen == true ? 'Open' : data?.garage.doorOpen == false ? 'Closed' : 'Door --'}', house.vehiclePresent ? AppColors.warning : AppColors.ok),
      _StatusData('Living room', Icons.weekend_outlined, 'Fan ${_onOff(data?.livingRoom.fanActive)} · Motion ${_onOff(data?.livingRoom.motionDetected)}', data?.livingRoom.fanActive == true ? AppColors.info : AppColors.ok),
      _StatusData('Roof', Icons.roofing_outlined, '${data?.roof.rainDetected == true ? 'Rain' : 'Dry'} · Cover ${data?.roof.covered == true ? 'Closed' : 'Open'}', data?.roof.rainDetected == true ? AppColors.warning : AppColors.ok),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.sensors, size: 18, color: house.connected ? AppColors.ok : AppColors.warning),
              const SizedBox(width: 7),
              Text(house.connected ? 'Live sensor status' : 'Last sensor status', style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(house.connected ? 'CONNECTED' : 'OFFLINE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: house.connected ? AppColors.ok : AppColors.warning)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _StatusTile(data: tiles[0])),
              const SizedBox(width: 8),
              Expanded(child: _StatusTile(data: tiles[1])),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _StatusTile(data: tiles[2])),
              const SizedBox(width: 8),
              Expanded(child: _StatusTile(data: tiles[3])),
            ]),
          ],
        ),
      ),
    );
  }

  String _onOff(bool? value) => value == null ? '--' : value ? 'On' : 'Off';
}

class _StatusData {
  const _StatusData(this.title, this.icon, this.value, this.color);
  final String title;
  final IconData icon;
  final String value;
  final Color color;
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.data});
  final _StatusData data;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .45), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(data.icon, size: 17, color: data.color),
          const SizedBox(width: 7),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data.title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            Text(data.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: context.mutedText)),
          ])),
        ]),
      );
}
