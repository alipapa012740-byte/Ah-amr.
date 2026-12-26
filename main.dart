import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'ah_api_client.dart';
import 'ah_voice_service.dart';

void main() => runApp(const AhAiApp());

class AhAiApp extends StatelessWidget {
  const AhAiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AH AI',
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C5CFF), brightness: Brightness.dark),
      scaffoldBackgroundColor: const Color(0xFF0B0D14),
      cardColor: const Color(0xFF171A26),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    ),
    home: const HomeGate(),
  );
}

class HomeGate extends StatefulWidget {
  const HomeGate({super.key});
  @override State<HomeGate> createState() => _HomeGateState();
}
class _HomeGateState extends State<HomeGate> {
  final api = AhApiClient();
  bool ready = false;
  bool authenticated = false;
  @override void initState() { super.initState(); _init(); }
  Future<void> _init() async {
    await api.loadToken();
    authenticated = await api.validateSession();
    if (mounted) setState(() => ready = true);
  }
  @override Widget build(BuildContext context) {
    if (!ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return authenticated ? ChatScreen(api: api) : LoginScreen(api: api);
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.api});
  final AhApiClient api;
  @override State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final server = TextEditingController();
  bool busy = false, register = false, showServer = false, hidePassword = true;
  String? error;
  @override void initState() { super.initState(); server.text = widget.api.baseUrl; }
  Future<void> submit() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      await widget.api.setServer(server.text);
      if (register) {
        if (password.text.length < 10) throw Exception('كلمة المرور لازم تكون 10 أحرف على الأقل.');
        await widget.api.register(email.text.trim(), password.text);
      } else {
        await widget.api.login(email.text.trim(), password.text);
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ChatScreen(api: widget.api)));
    } catch (e) { if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override void dispose() { email.dispose(); password.dispose(); server.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.auto_awesome, size: 66, color: Color(0xFF9B83FF)),
        const SizedBox(height: 12),
        const Text('AH AI', textAlign: TextAlign.center, style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
        const Text('مساعدك الذكي — عربي مصري', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 32),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined))),
        const SizedBox(height: 12),
        TextField(controller: password, obscureText: hidePassword, autofillHints: [register ? AutofillHints.newPassword : AutofillHints.password], decoration: InputDecoration(labelText: register ? 'كلمة المرور (10 أحرف على الأقل)' : 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword), icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)))),
        if (showServer) ...[const SizedBox(height: 12), TextField(controller: server, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'رابط الخادم', hintText: 'https://your-server.example.com'))],
        Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => showServer = !showServer), child: Text(showServer ? 'إخفاء إعداد الخادم' : 'إعداد رابط الخادم'))),
        if (error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
        FilledButton(onPressed: busy ? null : submit, child: Padding(padding: const EdgeInsets.all(12), child: Text(busy ? 'جارٍ الاتصال...' : register ? 'إنشاء حساب' : 'تسجيل الدخول'))),
        TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = null; }), child: Text(register ? 'لديك حساب؟ سجّل الدخول' : 'مستخدم جديد؟ أنشئ حسابًا')),
        const SizedBox(height: 14),
        const Text('للمحاكي: 10.0.2.2:8000. للهاتف الحقيقي استخدم عنوان الخادم المنشور أو عنوان الكمبيوتر على نفس شبكة Wi-Fi.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white38)),
      ]),
    ))),
  );
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.api});
  final AhApiClient api;
  @override State<ChatScreen> createState() => _ChatScreenState();
}
class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final voice = AhVoiceService();
  final picker = ImagePicker();
  final List<_ChatMessage> messages = [];
  List<Map<String, dynamic>> chats = [];
  int? conversationId;
  int _viewRevision = 0;
  bool sending = false, listening = false, loadingChats = false;
  Map<String, dynamic>? status;
  String? error;

  @override void initState() { super.initState(); refreshStatus(); loadChats(); }

  Future<void> refreshStatus() async {
    try { final value = await widget.api.status(); if (mounted) setState(() => status = value); }
    catch (e) { if (mounted) setState(() => error = e.toString()); }
  }

  Future<void> loadChats() async {
    setState(() => loadingChats = true);
    try { final value = await widget.api.conversations(); if (mounted) setState(() => chats = value); }
    catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => loadingChats = false); }
  }

  Future<void> openChat(int id) async {
    Navigator.pop(context);
    final revision = ++_viewRevision;
    setState(() { conversationId = id; messages.clear(); error = null; });
    try {
      final rows = await widget.api.messages(id);
      if (!mounted || revision != _viewRevision) return;
      setState(() => messages.addAll(rows.map((row) => _ChatMessage('${row['content']}', row['role'] == 'user'))));
      _scrollDown();
    } catch (e) {
      if (mounted && revision == _viewRevision) setState(() => error = e.toString());
    }
  }

  void newChat({bool closeDrawer = false}) {
    if (closeDrawer) Navigator.pop(context);
    _viewRevision++;
    setState(() { conversationId = null; messages.clear(); error = null; });
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || sending) return;
    input.clear();
    final revision = _viewRevision;
    final requestConversationId = conversationId;
    setState(() { messages.add(_ChatMessage(text, true)); sending = true; error = null; });
    _scrollDown();
    try {
      final result = await widget.api.chat(text, conversationId: requestConversationId);
      if (!mounted) return;
      if (revision == _viewRevision) {
        setState(() {
          conversationId = result['conversation_id'] as int;
          messages.add(_ChatMessage('${result['reply']}', false));
        });
        _scrollDown();
      }
      await loadChats();
    } catch (e) {
      if (mounted && revision == _viewRevision) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> chooseImage(ImageSource source) async {
    if (sending) return;
    final pickerRevision = _viewRevision;
    try {
      final picked = await picker.pickImage(source: source, imageQuality: 88, maxWidth: 2048, maxHeight: 2048);
      if (picked == null || !mounted || pickerRevision != _viewRevision) return;
      final revision = _viewRevision;
      final requestConversationId = conversationId;
      setState(() { sending = true; error = null; messages.add(_ChatMessage('📷 صورة: ${picked.name}', true)); });
      _scrollDown();
      final result = await widget.api.analyzeImage(File(picked.path), conversationId: requestConversationId);
      if (!mounted) return;
      if (revision == _viewRevision) {
        setState(() {
          conversationId = result['conversation_id'] as int;
          messages.add(_ChatMessage('${result['answer']}', false));
        });
        _scrollDown();
      }
      await loadChats();
    } catch (e) {
      if (mounted && pickerRevision == _viewRevision) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  });

  Future<void> toggleVoice() async {
    if (listening) { await voice.stopListening(); if (mounted) setState(() => listening = false); return; }
    final ok = await voice.initialize();
    if (!ok) { if (mounted) setState(() => error = 'خدمة التعرف على الصوت غير متاحة على الجهاز.'); return; }
    if (mounted) setState(() => listening = true);
    await voice.listen(onResult: (text, done) {
      if (!mounted) return;
      input.text = text;
      input.selection = TextSelection.collapsed(offset: text.length);
      if (done) setState(() => listening = false);
    });
  }

  Future<void> showApiSetup(String provider) async {
    final gemini = provider == 'Gemini';
    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: const Color(0xFF171A26), builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(22, 24, 22, 24 + MediaQuery.of(ctx).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('$provider API', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Text(gemini ? 'يُستخدم Gemini للمحادثة وتحليل الصور.' : 'يُستخدم Groq للمحادثة النصية كمسار بديل.'),
        const SizedBox(height: 12),
        const Text('لا تضع مفتاح API داخل التطبيق. أضفه في ملف .env على الخادم فقط ثم أعد تشغيل الخادم.', style: TextStyle(color: Colors.orangeAccent)),
        const SizedBox(height: 10),
        SelectableText(gemini ? 'GEMINI_API_KEY=ضع_المفتاح_على_الخادم' : 'GROQ_API_KEY=ضع_المفتاح_على_الخادم', style: const TextStyle(fontFamily: 'monospace')),
        const SizedBox(height: 14),
        FilledButton(onPressed: () { Navigator.pop(ctx); refreshStatus(); }, child: const Text('تحديث حالة الاتصال')),
      ]),
    ));
  }

  Future<void> renameChat(Map<String, dynamic> chat) async {
    final controller = TextEditingController(text: '${chat['title'] ?? ''}');
    final title = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('إعادة تسمية المحادثة'),
      content: TextField(controller: controller, autofocus: true, maxLength: 120, decoration: const InputDecoration(hintText: 'اسم المحادثة')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('حفظ'))],
    ));
    controller.dispose();
    if (title == null || title.isEmpty) return;
    try { await widget.api.renameConversation(chat['id'] as int, title); await loadChats(); }
    catch (e) { if (mounted) setState(() => error = e.toString()); }
  }

  Future<void> deleteChat(Map<String, dynamic> chat) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حذف المحادثة؟'), content: const Text('سيتم حذف رسائل هذه المحادثة نهائيًا.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف'))],
    ));
    if (yes != true) return;
    try {
      await widget.api.deleteConversation(chat['id'] as int);
      if (conversationId == chat['id']) setState(() { conversationId = null; messages.clear(); });
      await loadChats();
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
  }

  @override void dispose() { input.dispose(); scroll.dispose(); voice.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Row(children: [Icon(Icons.auto_awesome, color: Color(0xFF9B83FF)), SizedBox(width: 9), Text('AH AI')]),
      actions: [
        IconButton(tooltip: 'محادثة جديدة', onPressed: () => newChat(), icon: const Icon(Icons.add_comment_outlined)),
        IconButton(tooltip: 'حالة API', onPressed: refreshStatus, icon: const Icon(Icons.cloud_sync_outlined)),
        IconButton(tooltip: 'تسجيل الخروج', onPressed: () async { await widget.api.logout(); if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => LoginScreen(api: widget.api))); }, icon: const Icon(Icons.logout)),
      ],
    ),
    drawer: Drawer(child: SafeArea(child: ListView(padding: const EdgeInsets.all(12), children: [
      const Padding(padding: EdgeInsets.all(8), child: Text('AH AI', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
      ListTile(leading: const Icon(Icons.add), title: const Text('محادثة جديدة'), onTap: () => newChat(closeDrawer: true)),
      const Divider(),
      const Padding(padding: EdgeInsets.all(8), child: Text('المحادثات', style: TextStyle(color: Colors.white60))),
      if (loadingChats) const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
      if (!loadingChats && chats.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد محادثات سابقة.', style: TextStyle(color: Colors.white54))),
      ...chats.map((chat) => ListTile(
        selected: chat['id'] == conversationId,
        leading: const Icon(Icons.chat_bubble_outline),
        title: Text('${chat['title'] ?? 'محادثة'}', maxLines: 1, overflow: TextOverflow.ellipsis),
        onTap: () => openChat(chat['id'] as int),
        trailing: PopupMenuButton<String>(onSelected: (v) { if (v == 'rename') renameChat(chat); if (v == 'delete') deleteChat(chat); }, itemBuilder: (_) => const [PopupMenuItem(value: 'rename', child: Text('إعادة تسمية')), PopupMenuItem(value: 'delete', child: Text('حذف'))]),
      )),
      const Divider(),
      const Padding(padding: EdgeInsets.all(8), child: Text('إعدادات الذكاء الاصطناعي', style: TextStyle(color: Colors.white60))),
      _ApiTile(name: 'Gemini API', configured: (status?['available_providers'] as List?)?.contains('gemini') ?? false, onTap: () => showApiSetup('Gemini')),
      _ApiTile(name: 'Groq API', configured: (status?['available_providers'] as List?)?.contains('groq') ?? false, onTap: () => showApiSetup('Groq')),
      ListTile(leading: const Icon(Icons.refresh), title: const Text('تحديث حالة APIs'), onTap: () { Navigator.pop(context); refreshStatus(); }),
      if (status != null) Padding(padding: const EdgeInsets.all(12), child: Text('الوضع: ${status!['mode'] ?? 'غير معروف'}\nالمزوّدات: ${(status!['available_providers'] as List? ?? []).join(', ')}\n${status!['fallback'] != null ? 'يعمل حاليًا بوضع Demo' : ''}', style: const TextStyle(color: Colors.white60))),
    ]))),
    body: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), color: const Color(0xFF171A26), child: Row(children: [
        Icon(Icons.circle, color: status?['configured'] == true ? Colors.greenAccent : Colors.orangeAccent, size: 10),
        const SizedBox(width: 9),
        Expanded(child: Text(status == null ? 'جارٍ فحص الاتصال...' : status!['configured'] == true ? 'خدمات الذكاء الاصطناعي متاحة' : 'لم تتم إضافة مفاتيح API — وضع Demo', style: const TextStyle(fontSize: 12))),
        Builder(builder: (ctx) => TextButton(onPressed: () => Scaffold.of(ctx).openDrawer(), child: const Text('القائمة'))),
      ])),
      if (error != null) Container(width: double.infinity, padding: const EdgeInsets.all(8), color: Colors.red.withOpacity(.15), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      Expanded(child: messages.isEmpty ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.forum_outlined, size: 54, color: Colors.white24), SizedBox(height: 12),
        Text('أهلاً بيك في AH AI', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        Text('اكتب سؤالك أو ابعت صورة وابدأ المحادثة', style: TextStyle(color: Colors.white54)),
      ])) : ListView.builder(controller: scroll, padding: const EdgeInsets.all(14), itemCount: messages.length + (sending ? 1 : 0), itemBuilder: (ctx, i) {
        if (i >= messages.length) return const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))));
        final message = messages[i];
        return Align(alignment: message.user ? Alignment.centerRight : Alignment.centerLeft, child: Container(
          constraints: const BoxConstraints(maxWidth: 340), margin: const EdgeInsets.symmetric(vertical: 6), padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: message.user ? const Color(0xFF5140A0) : const Color(0xFF202433), borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SelectableText(message.text),
            if (!message.user) Align(alignment: Alignment.centerLeft, child: IconButton(tooltip: 'استمع للرد', onPressed: () => voice.speak(message.text), icon: const Icon(Icons.volume_up_outlined, size: 18))),
          ]),
        ));
      })),
      SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(8, 7, 8, 9), child: Row(children: [
        IconButton(tooltip: 'التحدث', onPressed: toggleVoice, icon: Icon(listening ? Icons.mic : Icons.mic_none, color: listening ? Colors.redAccent : null)),
        IconButton(tooltip: 'إرفاق صورة', onPressed: sending ? null : () => showModalBottomSheet(context: context, builder: (ctx) => SafeArea(child: Wrap(children: [
          ListTile(leading: const Icon(Icons.photo_library), title: const Text('اختيار من المعرض'), onTap: () { Navigator.pop(ctx); chooseImage(ImageSource.gallery); }),
          ListTile(leading: const Icon(Icons.camera_alt), title: const Text('التقاط صورة'), onTap: () { Navigator.pop(ctx); chooseImage(ImageSource.camera); }),
        ]))), icon: const Icon(Icons.image_outlined)),
        Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5, onSubmitted: (_) => send(), decoration: InputDecoration(hintText: 'اكتب رسالتك...', filled: true, fillColor: const Color(0xFF171A26), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)))),
        const SizedBox(width: 5), IconButton.filled(onPressed: sending ? null : send, icon: const Icon(Icons.send)),
      ]))),
    ]),
  );
}

class _ChatMessage { _ChatMessage(this.text, this.user); final String text; final bool user; }
class _ApiTile extends StatelessWidget {
  const _ApiTile({required this.name, required this.configured, required this.onTap});
  final String name; final bool configured; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Card(child: ListTile(onTap: onTap, leading: Icon(Icons.api, color: configured ? Colors.greenAccent : Colors.orangeAccent), title: Text(name), subtitle: Text(configured ? 'مُفعّل على الخادم' : 'يحتاج إعداد المفتاح على الخادم'), trailing: const Icon(Icons.chevron_right)));
}
