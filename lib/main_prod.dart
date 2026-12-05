import 'main.dart';

/// Точка входу для production-середовища (`prod`).
Future<void> main(List<String> args) async {
  await runAutoLogApp(args, defaultEnv: 'prod');
}
