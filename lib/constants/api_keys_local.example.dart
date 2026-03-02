/// Local API Keys Configuration Template
/// 
/// ⚠️ SECURITY: This is an EXAMPLE file. 
/// 
/// To use this for local development:
/// 1. Copy this file: cp lib/constants/api_keys_local.example.dart lib/constants/api_keys_local.dart
/// 2. Update lib/constants/api_keys_local.dart with your real API keys
/// 3. Never commit lib/constants/api_keys_local.dart (it's in .gitignore)
/// 4. For CI/CD, use environment variables or GitHub Secrets
///
/// NEVER share your API keys or commit them to version control!

class ApiKeysLocal {
  // Get your API key from https://openrouter.ai/keys
  static const String openRouterApiKey = 'sk-or-v1-YOUR-API-KEY-HERE';

  // Get your Firebase Web API key from Firebase Console → Settings
  static const String firebaseWebApiKey = 'YOUR-FIREBASE-WEB-API-KEY';

  // Google OAuth 2.0 credentials
  static const String googleOAuthClientId = 'YOUR-GOOGLE-CLIENT-ID';
  static const String googleOAuthClientSecret = 'YOUR-GOOGLE-CLIENT-SECRET';

  // Microsoft OAuth 2.0 credentials
  static const String microsoftOAuthClientId = 'YOUR-MICROSOFT-CLIENT-ID';
  static const String microsoftOAuthClientSecret = 'YOUR-MICROSOFT-CLIENT-SECRET';

  // OpenAI API Key (if using as backup)
  static const String openaiApiKey = 'sk-YOUR-OPENAI-KEY';
}
