# AH AI — Core + Android (v0.5.2)

## What's new in v0.5.2
- Loads server `.env` settings reliably while preserving environment-variable overrides.
- Updates Gemini to `gemini-3.8-flash` and removes the Gemini 3.x temperature setting.
- Prevents late chat/image responses from appearing in a different conversation after navigation.
- Applies Android network and microphone permissions independently; permits HTTP only in debug builds.
- Aligns backend, Flutter, APK, and CI artifact versions to 0.5.2.
- Chat sessions retain their conversation ID, so turns stay in the same thread.
- Session is validated on app launch; expired tokens return to sign-in.
- Conversation drawer: list, reopen, rename, and delete chats.
- Image picker supports gallery and camera; image analysis is saved into the selected conversation.
- Server URL is validated and stored securely alongside the access token.
- Backend adds conversation rename/delete endpoints, SQLite WAL/busy timeout, expired-session cleanup, and a basic per-account failed-login throttle.
- Provider keys remain server-side only.

## Backend setup
Python 3.11+:

```bash
python -m venv .venv
# Windows: .venv\Scripts\activate
# macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8000 --env-file .env
```

Set provider keys only in the server `.env` file:

```env
AH_AI_PROVIDER=hybrid
GEMINI_API_KEY=your_gemini_key
GEMINI_MODEL=gemini-3.8-flash
GROQ_API_KEY=your_groq_key
```

Never put provider keys in Flutter code, the APK, or source control. Gemini is used for image analysis; Groq is text-only in this build.

## Android build
Install Flutter stable and Android SDK (including Android build-tools and an accepted SDK license), then run:

```bash
cd mobile_voice
./build_android.sh
```

The script runs `flutter pub get`, `flutter analyze`, and `flutter build apk --release`. If successful, output is `mobile_voice/build_output/AH_AI_v0.5.2.apk`.

Alternatively:

```bash
flutter pub get
flutter analyze
flutter build apk --release
```

## Server URL
- Android emulator with backend on the same computer: `http://10.0.2.2:8000`.
- Physical phone: use the server's public HTTPS URL, or a LAN address only while both devices are on the same trusted Wi-Fi.
- Cleartext HTTP is enabled only by the generated debug manifest for local testing. Release builds keep cleartext traffic disabled and should use HTTPS.

## Voice and image support
- Speech input and text-to-speech request the `ar_EG` / `ar-EG` locale. Actual availability depends on Android speech services and installed language data.
- Gallery/camera selection uses `image_picker`; images are sent to the backend and limited to 8 MB. Gemini must be configured on the server.

## Security and deployment notes
- Passwords use PBKDF2-HMAC-SHA256; session tokens are stored hashed in SQLite and the client stores its token with Android secure storage.
- Failed sign-ins are throttled by normalized email identity (8 failed attempts per 15 minutes). For an internet-facing deployment, also add reverse-proxy/IP rate limiting, HTTPS, backups, monitoring, and a privacy policy. The included per-account limiter is a basic safeguard, not a substitute for edge protection.
- SQLite is suitable for a small single-instance deployment. Use a managed database for multi-instance or higher-traffic deployment.
- Set a strong unique database volume and protect `.env`; never commit real API keys.

## Verification status
The source archive includes the complete Flutter and FastAPI source. APK generation requires a working Flutter SDK and Android SDK. The build environment used to prepare this archive does not contain Flutter or the Android SDK, so no APK can honestly be claimed as compiled or tested here.

## Cloud APK build (when Flutter is not installed locally)
The repository includes `.github/workflows/android-apk.yml`. Upload the project to a GitHub repository, open **Actions → Build AH AI Android APK → Run workflow**, and download the `AH_AI_v0.5.2_APK` artifact after the workflow succeeds. This workflow compiles the APK in GitHub's Android build environment; it does not deploy the backend or configure API keys.
