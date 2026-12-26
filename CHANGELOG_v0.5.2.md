# AH AI v0.5.2

- Load server `.env` values explicitly with `python-dotenv`; process environment values retain precedence.
- Update the default Gemini model to `gemini-3.8-flash` and remove the unsupported/unrecommended Gemini 3.x temperature setting.
- Prevent late chat/image responses from being inserted into a different conversation view.
- Apply Android INTERNET and RECORD_AUDIO permissions independently.
- Allow cleartext HTTP only in Android debug builds; release builds require HTTPS.
- Align backend, Flutter, APK, workflow, and documentation version strings to 0.5.2.
