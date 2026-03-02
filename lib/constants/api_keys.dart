/// API Keys configuration
/// ⚠️ SECURITY: Never commit real API keys. Use environment variables in production.
/// 
/// For local development, create a lib/constants/api_keys_local.dart file with:
/// class ApiKeys {
///   static const String openRouterApiKey = 'your-key-here';
///   ... other keys
/// }
/// 
/// Add api_keys_local.dart to .gitignore to prevent accidental commits.

class ApiKeys {
  // OpenRouter API Key - Load from environment in production
  // In development, use api_keys_local.dart (which is .gitignored)
  static const String openRouterApiKey = String.fromEnvironment(
    'OPENROUTER_API_KEY',
    defaultValue: '', // Empty in repo - provide via env vars or local override
  );

  // OpenRouter Configuration
  static const String openRouterUrl =
      'https://openrouter.ai/api/v1/chat/completions';
  static const String openRouterModel = 'gpt-3.5-turbo';
  static const String openRouterReferer = 'scheduler-ai-app';

  // Fallback to local development file if environment variable not set
  // This allows developers to use api_keys_local.dart for local testing
  static String getOpenRouterApiKey() {
    if (openRouterApiKey.isNotEmpty) {
      return openRouterApiKey;
    }
    // In production, this should never be reached - use environment variables
    throw Exception(
      'OpenRouter API key not configured. '
      'Set OPENROUTER_API_KEY environment variable or create lib/constants/api_keys_local.dart',
    );
  }
}
