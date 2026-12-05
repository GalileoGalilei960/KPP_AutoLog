# kpp_haladii_ostap_opt_3_autoservice

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Запуск середовищ (dev / prod)

Запуск у режимі розробки (`dev` — банер `DEV`, діагностичне логування, назва `AutoLog (DEV)`):
```bash
flutter run -d linux -t lib/main_dev.dart --dart-define-from-file=config/env.dev.json --dart-define-from-file=secrets.json
```

Запуск у `production`-режимі (`prod` — без банера та зайвого логування, назва `AutoLog`):
```bash
flutter run -d linux -t lib/main_prod.dart --dart-define-from-file=config/env.prod.json --dart-define-from-file=secrets.json
```

Збирання релізної версії для Linux:
```bash
flutter build linux --release -t lib/main_prod.dart --dart-define-from-file=config/env.prod.json --dart-define-from-file=secrets.json
```
