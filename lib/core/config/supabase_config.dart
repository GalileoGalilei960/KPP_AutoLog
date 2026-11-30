/// Конфігурація для підключення до Supabase Storage.
///
/// Значення можна отримати у Supabase Dashboard:
/// Project Settings -> API -> Project URL та anon/public key.
///
/// Передається через --dart-define-from-file=secrets.json
/// або через --dart-define=SUPABASE_URL=... тощо.
class SupabaseConfig {
  /// URL проєкту Supabase (наприклад, https://xyzcompany.supabase.co)
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  /// Публічний (anon) ключ Supabase API
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Назва публічного bucket у Supabase Storage
  static const String bucket = String.fromEnvironment(
    'SUPABASE_STORAGE_BUCKET',
    defaultValue: 'autoservice-media',
  );

  /// Перевірка чи налаштовано Supabase Storage
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
