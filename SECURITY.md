# Security Policy & Best Practices

## Critical Security Alert

❌ **DO NOT** commit API keys, secrets, or credentials to this repository.

If you accidentally commit a secret:
1. **Immediately** revoke/rotate the exposed key
2. Rewrite git history to remove it from all commits
3. Never rely on just deleting it in a new commit (it's still in history)

## Exposed Keys Response

If a secret is exposed, follow these steps:

### 1. Revoke the Exposed Key Immediately
- OpenRouter: https://openrouter.ai/keys → Disable the key
- Firebase: Firebase Console → Manage API Keys
- Google: Google Cloud Console → API & Services → Credentials
- Microsoft: Azure AD → App Registrations → Delete credentials

### 2. Remove Secret from History

```bash
# Remove a file from all git history (careful - this rewrites history!)
git filter-branch --tree-filter 'rm -f lib/constants/api_keys.dart' HEAD

# Or use BFG Repo-Cleaner for large repositories
bfg --delete-files lib/constants/api_keys.dart
```

### 3. Create New Credentials
- Generate new API keys from each service
- Update local development setup
- Deploy with new keys

### 4. Notify GitHub & Affected Services
- GitHub will likely detect and notify automatically
- Services like OpenRouter also detect and auto-disable

## Secure Configuration

### For Local Development

1. Copy the template:
```bash
cp lib/constants/api_keys_local.example.dart lib/constants/api_keys_local.dart
```

2. Edit `lib/constants/api_keys_local.dart` with your real keys

3. This file is in `.gitignore` and will never be committed

### For Production / CI/CD

Use environment variables:

```bash
# GitHub Actions example
export OPENROUTER_API_KEY="sk-or-v1-..."
export FIREBASE_WEB_API_KEY="..."
export GOOGLE_OAUTH_CLIENT_ID="..."
```

Update `lib/constants/api_keys.dart` to read from environment:

```dart
static String getOpenRouterApiKey() {
  final key = String.fromEnvironment('OPENROUTER_API_KEY');
  if (key.isEmpty) {
    throw Exception('OPENROUTER_API_KEY environment variable not set');
  }
  return key;
}
```

### For Firebase

Create `lib/firebase_options_local.dart` (in .gitignore):

```dart
import 'package:firebase_core/firebase_core.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: 'your-api-key',
  projectId: 'your-project-id',
  // ... other options
);
```

## Pre-Commit Hooks

Prevent accidental commits of secrets with a git hook:

```bash
#!/bin/bash
# .git/hooks/pre-commit

# Check for common secret patterns
if git diff --cached | grep -E "(sk-|api.?key|secret|token)" > /dev/null; then
  echo "❌ ERROR: Potential secret detected in staged changes"
  echo "Please review the changes below:"
  git diff --cached | grep -E "(sk-|api.?key|secret|token)"
  echo ""
  echo "If this is intentional, force commit with: git commit --no-verify"
  exit 1
fi

exit 0
```

Make it executable:
```bash
chmod +x .git/hooks/pre-commit
```

## Secrets Management Best Practices

1. ✅ **DO**:
   - Use environment variables for production
   - Use `.gitignore` for local development files
   - Rotate keys regularly
   - Use separate keys for development, testing, and production
   - Document which services need which keys
   - Use GitHub Secrets for CI/CD pipelines

2. ❌ **DON'T**:
   - Ever commit real API keys
   - Share secrets via email or chat
   - Use the same key for multiple environments
   - Store secrets in comments or documentation
   - Log secrets in error messages or debug output
   - Hardcode secrets in code

## Services & Credentials Needed

| Service | Purpose | Credential Type | Storage |
|---------|---------|-----------------|---------|
| OpenRouter | Fallback AI provider | API Key | Environment var |
| Firebase | Database & Auth | Web API Key | Environment var |
| Google Calendar | Calendar sync | OAuth 2.0 Client ID/Secret | Environment var |
| Microsoft Outlook | Calendar sync | OAuth 2.0 Client ID/Secret | Environment var |
| OpenAI (optional) | Alternative AI | API Key | Environment var |

## For Contributors

Before contributing:

1. Never commit API keys or secrets
2. Create a local configuration file from the example template
3. Use `.gitignore` properly
4. Run pre-commit hooks
5. Review your changes before pushing

```bash
# Review changes before committing
git diff --cached

# Don't see any secrets? Good!
git commit -m "your message"

# Push to GitHub
git push
```

## Incident Response

If you suspect a breach or exposed secret:

1. **Immediately** open a GitHub Security Advisory
2. Rotate all exposed credentials
3. Document what was exposed and for how long
4. Check access logs for unauthorized activity
5. Communicate with team members
6. Update this policy based on lessons learned

## References

- [GitHub Secret Scanning](https://docs.github.com/en/code-security/secret-scanning)
- [OWASP: Secrets Management](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)
- [Dart Environment Variables](https://dart.dev/guides/environment-variables)
- [Flutter Secure Storage](https://pub.dev/packages/flutter_secure_storage)

---

**Last Updated**: March 2, 2026
**Status**: ⚠️ In Effect - Critical for Production Security
