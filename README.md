# Batt ⚡

A Flutter app that displays your battery charge cycle count with a Material You home screen widget and real-time charging speed monitor.

**Requires Android 14 (API 34)+**

## Features

### v1.1.0
- 🔋 **Battery cycle count** — displayed prominently in the app
- ⚡ **Charging speed** — real-time wattage, voltage, and current
- 📱 **Home screen widget** — Material You themed, shows cycle count
- 🔄 **Background monitor** — optional foreground service to keep widget updated when app is closed
- 🌗 **Dark/Light mode** — follows system theme
- 🎨 **Material You** — widget adapts to your wallpaper colors

## Architecture

```
Flutter App (Dart)
    ├── MethodChannel  → one-shot data reads
    ├── EventChannel   → real-time battery stream
    └── SharedPreferences sync → widget data

Kotlin (Android)
    ├── MainActivity        → platform channels
    ├── BatteryCycleWidget  → AppWidgetProvider
    └── BatteryMonitorService → foreground service (optional)
```

## How It Works

- **Cycle count**: Read from `ACTION_BATTERY_CHANGED` intent extra (`android.os.extra.CYCLE_COUNT`)
- **Charging speed**: Calculated from `BatteryManager.EXTRA_VOLTAGE` × `BatteryManager.BATTERY_PROPERTY_CURRENT_NOW`
- **Widget updates**: Via power connect/disconnect broadcasts + optional foreground service
- **No special permissions needed** for cycle count and charging speed

## Build & Run

```bash
flutter run
```

## License

MIT
