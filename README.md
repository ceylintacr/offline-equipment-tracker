# Offline Equipment Tracker

[![Tests](https://github.com/ceylintacr/offline-equipment-tracker/actions/workflows/test.yml/badge.svg)](https://github.com/ceylintacr/offline-equipment-tracker/actions/workflows/test.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.44-0F857C)
![Dart](https://img.shields.io/badge/Dart-3-6B3FA0)
![SQLite](https://img.shields.io/badge/SQLite-local-C43E4E)

**English** · [Türkçe](README.tr.md)

A tablet app for lending lab equipment that keeps working without a connection. Each tablet saves what happens on it and sends it later. When two tablets lend the same item while offline, everyone still ends up with the same result.

<p align="center"><img src="docs/demo.gif" alt="Lending a Raspberry Pi while offline, sending it later and seeing it rolled back because another tablet lent it first" width="860"></p>

In the demo, a Raspberry Pi is lent while the tablet is offline. After the second sync it turns out that another tablet had lent it earlier, so the action is rolled back and the timeline shows why.

## What it does

- **Lend and return with QR codes.** Each code has check digits, so a misread code is refused.
- **Work offline.** Actions are saved on the device first and wait there until they can be sent.
- **Agree on one order.** Every tablet sorts the actions the same way, even if they arrive late.
- **Show what happened.** Each action is marked as on the device, on the server or refused, and rolled back actions are explained.
- **Go easy on the device.** It sends small batches on mobile data, waits longer after each network error and does not sync on low battery.
- **Try the hard cases.** A test panel can cut the network, lower the battery, lose a reply or close the app during a write.

It fits phones and tablets and follows the light or dark setting of the device. The interface is in Turkish.

<p align="center">
  <img src="docs/phone.png" alt="Main screen on a phone" width="250">
  <img src="docs/lend.png" alt="Choosing who borrows an item" width="250">
  <img src="docs/timeline.png" alt="Timeline of actions from three tablets" width="250">
</p>

## Run

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.44 or newer. Start the server first:

```bash
cd server
dart pub get
dart run bin/server.dart
```

Then the app, in a second terminal:

```bash
cd app
flutter pub get
flutter run
```

On first start, enter the server address and choose which tablet this is. The Android emulator reaches your computer at `http://10.0.2.2:8080`. A real phone on the same Wi-Fi uses the address the server prints. On Windows, turn on Developer Mode and use `flutter run -d windows`.

The server keeps its records in memory and has no login, so use it only on a network you trust.

## How the tablets agree

1. Every device has a counter that goes up with each action and catches up with the server on every sync.
2. Actions are sorted by that counter. If two are equal, the device with the lower number comes first.
3. When a late action arrives, the server replays the whole list from the start. An action that was fine before can be refused now, and the other way around.
4. Every action has its own ID, so sending it twice after a lost reply does not count it twice.

## How it is put together

```
├── engine/       the rules, plain Dart, no interface
├── server/       a small HTTP server around the engine
├── app/          the Flutter app
│   └── lib/
│       ├── data/         SQLite, server requests, network and battery
│       ├── controller/   connects the engine to the device
│       └── ui/           screens
├── scenarios/    commands with their expected results
└── tools/        scripts that run the scenarios
```

The app, the server and the scenarios all use the same engine. File names are in English, names inside the code are in Turkish.

## Tests

```bash
python tools/run_scenarios.py     # 9 scenarios against the engine
python tools/mutation_test.py     # adds 18 small bugs one by one, each must be caught
cd app && flutter test            # database, sync and screens
```

## License

[MIT](LICENSE)
