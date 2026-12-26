# AH AI v0.5.0

## Fixed
- Repaired the Android build script's malformed Python heredoc.
- Preserved the active conversation ID between chat turns.
- Validated stored sessions at app startup and returned expired sessions to login.
- Corrected provider availability reporting for the selected provider mode.

## Added
- Conversation history drawer with open, rename, and delete actions.
- Gallery and camera image selection in the Android app.
- Persisted image-analysis prompts and answers in the selected conversation.
- Secure persistence and validation of the backend URL.
- Basic failed-login throttling and expired-session cleanup.
- SQLite WAL mode, busy timeout, and integration smoke test.

## Notes
- Gemini is required for vision; Groq remains text-only.
- A production deployment must use HTTPS and should add IP-level rate limiting, backups, monitoring, and privacy disclosures.
- APK compilation still requires Flutter and Android SDK.
