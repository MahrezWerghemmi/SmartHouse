class HouseOverview {
  const HouseOverview(
      {required this.garage,
      required this.kitchen,
      required this.roof,
      this.livingRoom = const LivingRoomStatus()});
  final GarageStatus garage;
  final KitchenStatus kitchen;
  final RoofStatus roof;
  final LivingRoomStatus livingRoom;

  factory HouseOverview.fromJson(Map<String, dynamic> json) => HouseOverview(
        garage: GarageStatus.fromJson(_map(json['garage'])),
        kitchen: KitchenStatus.fromJson(_map(json['kitchen'])),
        roof: RoofStatus.fromJson(_map(json['roof'])),
        livingRoom: LivingRoomStatus.fromJson(_map(json['living_room'])),
      );

  Map<String, dynamic> toContextJson() => {
        'garage': {
          'motion': garage.motionDetected,
          'door_open': garage.doorOpen,
          'servo_active': garage.servoActive,
          'distance_cm': garage.distanceCm,
          'vehicle_present': garage.vehiclePresent,
        },
        'kitchen': kitchen.toJson(),
        'roof': {
          'rain': roof.rainDetected,
          'covered': roof.covered,
          'servo_active': roof.servoActive,
        },
        'living_room': livingRoom.toJson(),
      };

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map<String, dynamic> ? value : <String, dynamic>{};
}

class GarageStatus {
  const GarageStatus({
    required this.motionDetected,
    this.doorOpen,
    this.distanceCm,
    this.servoActive,
    this.vehiclePresent,
  });
  final bool motionDetected;
  final bool? doorOpen;
  final num? distanceCm;
  final bool? servoActive;
  final bool? vehiclePresent;
  factory GarageStatus.fromJson(Map<String, dynamic> json) => GarageStatus(
      motionDetected:
          _boolean(json['motion'] ?? json['motion_detected']) == true,
      doorOpen: _boolean(json['door_open'] ?? json['opened']),
      distanceCm: _number(
          json['distance_cm'] ?? json['ultrasonic_cm'] ?? json['distance']),
      servoActive: _boolean(json['servo_active'] ?? json['motor_active']),
      vehiclePresent: _boolean(json['vehicle_present'] ?? json['car_present']));
}

class KitchenStatus {
  const KitchenStatus({
    required this.gasLevel,
    this.airQualityIndex,
    this.co2Ppm,
    this.pm25,
    this.voc,
    this.temperatureC,
    this.humidity,
    this.buzzerActive,
    this.fanActive,
  });
  final num? gasLevel;
  final num? airQualityIndex;
  final num? co2Ppm;
  final num? pm25;
  final num? voc;
  final num? temperatureC;
  final num? humidity;
  final bool? buzzerActive;
  final bool? fanActive;

  factory KitchenStatus.fromJson(Map<String, dynamic> json) {
    final air = HouseOverview._map(json['air_quality']);
    num? read(Iterable<String> keys, [Map<String, dynamic>? nested]) {
      for (final key in keys) {
        final raw = json[key] ?? nested?[key];
        if (raw is num) return raw;
        final parsed = num.tryParse('$raw');
        if (parsed != null) return parsed;
      }
      return null;
    }

    return KitchenStatus(
      gasLevel: read(['gas_level', 'gas', 'mq2', 'mq_2'], air),
      airQualityIndex: read(['aqi', 'air_quality_index', 'index'], air),
      co2Ppm: read(['co2_ppm', 'co2'], air),
      pm25: read(['pm2_5', 'pm25', 'pm2.5'], air),
      voc: read(['voc_ppb', 'voc'], air),
      temperatureC: read(['temperature_c', 'temperature', 'temp'], air),
      humidity: read(['humidity', 'humidity_percent'], air),
      buzzerActive: _boolean(json['buzzer_active'] ?? json['buzzer']),
      fanActive: _boolean(json['fan_active'] ?? json['fan']),
    );
  }

  Map<String, dynamic> toJson() => {
        'gas_level': gasLevel,
        'air_quality_index': airQualityIndex,
        'co2_ppm': co2Ppm,
        'pm2_5': pm25,
        'voc': voc,
        'temperature_c': temperatureC,
        'humidity': humidity,
        'buzzer_active': buzzerActive,
        'fan_active': fanActive,
      };
}

class RoofStatus {
  const RoofStatus(
      {required this.rainDetected, required this.covered, this.servoActive});
  final bool rainDetected;
  final bool covered;
  final bool? servoActive;
  factory RoofStatus.fromJson(Map<String, dynamic> json) => RoofStatus(
        rainDetected: _boolean(json['rain'] ?? json['rain_detected']) == true,
        covered: _boolean(json['covered']) == true,
        servoActive: _boolean(json['servo_active'] ?? json['motor_active']),
      );
}

class LivingRoomStatus {
  const LivingRoomStatus(
      {this.motionDetected, this.temperatureC, this.humidity, this.fanActive});
  final bool? motionDetected;
  final num? temperatureC;
  final num? humidity;
  final bool? fanActive;

  factory LivingRoomStatus.fromJson(Map<String, dynamic> json) =>
      LivingRoomStatus(
        motionDetected: _boolean(json['motion'] ?? json['motion_detected']),
        temperatureC: _number(json['temperature_c'] ?? json['temperature']),
        humidity: _number(json['humidity']),
        fanActive: _boolean(json['fan_active'] ?? json['fan']),
      );

  Map<String, dynamic> toJson() => {
        'motion': motionDetected,
        'temperature_c': temperatureC,
        'humidity': humidity,
        'fan_active': fanActive,
      };
}

num? _number(dynamic value) => value is num ? value : num.tryParse('$value');

bool? _boolean(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  switch ('$value'.toLowerCase()) {
    case 'true':
    case '1':
    case 'on':
    case 'active':
    case 'open':
    case 'detected':
      return true;
    case 'false':
    case '0':
    case 'off':
    case 'inactive':
    case 'closed':
    case 'clear':
    case 'dry':
      return false;
    default:
      return null;
  }
}
