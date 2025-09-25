# AI Chat Companion

Simple Flutter chat app with mocked AI integration. Uses Provider for state management and keeps chat history in memory during the session.

Structure:
- lib/models/chat_message.dart - Chat message model
- lib/providers/chat_provider.dart - Provider state management
- lib/services/ai_service.dart - Mock AI service (replaceable with OpenAI)
- lib/screens/chat_screen.dart - Main chat UI
- lib/main.dart - App entry

To run:

1. Ensure Flutter SDK is installed and working.
2. From the project root (same folder as `pubspec.yaml`), run:

```bash
flutter pub get
flutter run
```

Notes:
- `getAIResponse` in `lib/services/ai_service.dart` is a mock. Replace with real OpenAI HTTP calls if desired.
- Chat history is kept in memory and cleared when app restarts or user taps clear.

Using a real OpenAI API key (optional):

You can run the app with a real OpenAI API key at runtime by passing the key with
`--dart-define`. Example:

```bash
flutter run --dart-define=OPENAI_API_KEY=your_real_api_key_here
```

When `OPENAI_API_KEY` is set, the app will call the OpenAI Chat Completions API.
If not set, the app falls back to the built-in mock for development.

Note: This project added the `http` package as a dependency for actual API calls.
