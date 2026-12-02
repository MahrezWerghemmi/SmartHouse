# Smart House AI — Flutter V1.1

A modular Flutter client for the Smart House project (Garage, Kitchen and Roof), with a dashboard and an AI assistant.

## What's new in V1.1

- **Demo mode** (Settings): simulated sensors, events and AI replies, so the app can be presented without the Raspberry Pi.
- **Server address editable in the app** with a "Save & test" button. No more recompiling to change the IP.
- **Light / dark / auto theme**, redesigned Material 3 look, responsive layout (bottom bar on phones, side rail on tablets, desktop and web).
- **Smart alerts**: gas above a configurable threshold and "rain while the roof cover is open", shown as banners with haptic feedback and an "Ask the AI" shortcut.
- **Kitchen gas gauge and live chart** (custom painted, no extra chart package).
- **Kitchen air quality metrics**: reads gas, AQI, CO₂, PM2.5, VOC, temperature and humidity when the Pi API supplies them.
- **Smart House Insight**: on-device sensor pattern checks for rising gas readings, configured thresholds, garage motion and rain with the roof open.
- **Live 3D apartment**: an open-top, furnished four-zone scene. Drag sideways for a 360° rotation or vertically to tilt. Live Pi values show in the Kitchen (gas, buzzer, fan), Garage (motion, ultrasonic, servo), Living room, and Roof control (rain, cover servo).
- **Garage access**: asks for a code for each open request and sends it to the Pi for verification. The app does not store the code.
- **Controls page**: toggles the kitchen fan and buzzer, living-room fan, roof cover servo, and protected garage opener.
- **Garage arrival prompt**: while the app is open, a newly detected car triggers haptic feedback and a code prompt; the distance threshold is adjustable in Settings. It triggers once per arrival, not on every sensor poll.
- **Alert delivery**: vehicle detection uses the app's live polling, so the prompt appears while Smart House AI is open. Alerts while the app is closed require the Raspberry Pi server to send a push notification.
- **Connection setup**: entering only the Pi IP automatically uses API port `8000`; an explicitly entered port is preserved.
- **Events tab** with filters by severity and room, relative times ("5 min ago") and an AI summary action.
- **AI assistant**: typing indicator, saved conversation history, long-press to copy, clear chat, clearer error messages.
- **Robustness**: friendly network errors, no overlapping refreshes, stale data kept visible when the connection drops.

## Architecture

- `main.dart` / `app.dart`: startup, dependency wiring, themes.
- `core/`: `config` (defaults), `network` (HTTP client), `theme` (colours and Material 3 themes), `utils`.
- `models`: house status, events, alerts, chat messages.
- `repositories`: `HouseRepository` (REST API, or the demo data source).
- `services`: `DemoDataSource` (simulation).
- `controllers`: `ChangeNotifier` state: settings (persisted), house (polling, history, alerts), assistant (chat).
- `screens`: home shell, dashboard, events, assistant, settings.
- `widgets`: status cards, gauge, sparkline, alert banner, chat bubbles.

## Requirements and setup

1. Install Flutter (Dart SDK constraint: `>=3.3.0 <4.0.0`).
2. Open this folder in Android Studio or VS Code.
3. Run:

   ```bash
   flutter pub get
   dart run flutter_launcher_icons
   flutter run
   ```

4. In the app, open **Settings**, enter the Raspberry Pi IP (e.g. `192.168.1.100`) and tap **Save & test**. Port `8000` is added automatically when no port is entered. Keep the iPhone and Pi on the same Wi-Fi, and allow Smart House AI under **Settings → Privacy & Security → Local Network** on iPhone. Demo mode can be used separately; it does not prevent the connection test.

## Backend API contract

This refactor preserves the endpoints found in the uploaded V0 source:

- `GET /api/house/status` — expected JSON object with `garage`, `kitchen`, `roof`, and optional `living_room` objects. Garage supports `motion`/`motion_detected`, `door_open`, `servo_active`, `distance_cm` (or `ultrasonic_cm`), and optional `vehicle_present`/`car_present`. If the explicit vehicle flag is absent, the app compares the distance with the configurable Settings threshold. Kitchen supports `gas_level`, `buzzer_active`, `fan_active`, and optional `air_quality_index`, `co2_ppm`, `pm2_5`, `voc`, `temperature_c`, and `humidity` (also accepted inside a nested `air_quality` object). Roof supports `rain`/`rain_detected`, `covered`, and `servo_active`. Living room supports optional `motion`, `temperature_c`, `humidity`, and `fan_active`.
- `POST /api/garage/open` — request `{ "code": "..." }`. The Raspberry Pi must verify the code, activate the garage servo, and return a success response such as `{ "success": true, "opened": true }`. The app intentionally does not unlock the door locally.
- `POST /api/controls/kitchen/fan`, `/api/controls/kitchen/buzzer`, and `/api/controls/living_room/fan` — request `{ "enabled": true }` (or `false`).
- `POST /api/controls/roof/cover` — request `{ "covered": true }` (or `false`); the Pi drives the roof servo and reports the new state on the next status read.
- `GET /api/history` — expected `{ "events": [...] }`.
- `POST /api/ai/chat` — request `{ "message": "..." }`; response should contain `response` or `answer`.

The five assistant actions (house overview, natural-language chat, sensor explanation, event summary and recommendations) currently use the existing `/api/ai/chat` endpoint with task instructions and current sensor/event context. They do not assume additional backend endpoints exist. For accurate analysis, the Raspberry Pi AI service should use calibrated sensor metadata, timestamps and the event history. The AI is advisory only; hardware interlocks and alarms must remain independent of the LLM.

## App icon

The Smart House AI icon is stored at `assets/icon/app_icon.png`. Launcher generation is configured in `pubspec.yaml` for Android and iOS using `flutter_launcher_icons`.

## Notes

- Chat history and settings are stored on the device (`shared_preferences`). The gas threshold is a raw sensor value: calibrate your MQ-2 before trusting it.
- Verify the backend response schema before deployment.
- For production, use an authenticated and encrypted connection rather than exposing an unauthenticated plain-HTTP service.
