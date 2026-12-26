import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// On-device speech helper for AH AI.
/// Egyptian Arabic locale is requested as ar_EG; actual availability depends
/// on the Android device's installed speech services and language packs.
class AhVoiceService {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;
  bool get isListening => _speech.isListening;

  Future<bool> initialize({
    void Function(String text, bool isFinal)? onResult,
    void Function(String error)? onError,
  }) async {
    _initialized = await _speech.initialize(
      onStatus: (_) {},
      onError: (error) => onError?.call(error.errorMsg),
    );

    await _tts.setLanguage('ar-EG');
    await _tts.setSpeechRate(0.46);
    await _tts.setPitch(1.0);
    await _tts.awaitSpeakCompletion(true);

    return _initialized;
  }

  Future<bool> listen({
    required void Function(String text, bool isFinal) onResult,
    Duration listenFor = const Duration(seconds: 30),
  }) async {
    if (!_initialized) {
      final ready = await initialize();
      if (!ready) return false;
    }

    await _speech.listen(
      localeId: 'ar_EG',
      listenFor: listenFor,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
      ),
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
    );
    return true;
  }

  Future<void> stopListening() async {
    await _speech.stop();
  }

  Future<void> speak(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    await _tts.stop();
    await _tts.setLanguage('ar-EG');
    await _tts.speak(clean);
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  Future<void> dispose() async {
    await _speech.cancel();
    await _tts.stop();
  }
}
