import 'main.dart';

/// Точка входу для середовища розробки (`dev`).
Future<void> main(List<String> args) async {
  await runAutoLogApp(args, defaultEnv: 'dev');
}
