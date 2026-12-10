class AppConfig {
  static const String supabaseUrl = 'https://suyazakfpyhwethhvszg.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN1eWF6YWtmcHlod2V0aGh2c3pnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc5NTYzNjMsImV4cCI6MjA5MzUzMjM2M30.H519cjXv3zVGoqsaRva9DUvy7I16UkhXhwwSzZ29lZc';
  
  static const String projectId = 'suyazakfpyhwethhvszg';
  static const String apiBase =
      'https://$projectId.supabase.co/functions/v1/make-server-ca64c5bf';

  static Map<String, String> apiHeaders(String? token) => {
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
}
