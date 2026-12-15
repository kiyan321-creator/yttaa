import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

void main() => runApp(MaterialApp(
      title: 'R.S.O AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E0C15),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFC77DFF),
          secondary: Color(0xFF9D4EDD),
        ),
      ),
      home: const ChatPage(),
    ));

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final List _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _apiKey = '';
  bool _isLoading = false;

  final List _saranPrompt = [
    '✨ Rekomendasi anime seru',
    '💡 Jelaskan materi sulit dengan simpel',
    '📖 Buatkan cerita pendek vibes anime',
    '💻 Bantu ide bikin proyek keren',
  ];

  void _aturApiKey() {
    final keyController = TextEditingController(text: _apiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1625),
        title: const Text('Gemini API Key', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: keyController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Tempel kunci AQ.Ab8R...',
            hintStyle: TextStyle(color: Colors.white38),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF7B2CBF)),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFFC77DFF)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9D4EDD),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              setState(() => _apiKey = keyController.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _chatBaru() {
    setState(() => _messages.clear());
  }

  void _scrollKeBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _kirimPesan([String? teksSaran]) async {
    final teks = (teksSaran ?? _controller.text).trim();
    if (teks.isEmpty) return;

    if (_apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF2D1E4F),
          content: Text('Isi API Key dulu lewat ikon kunci di kanan atas!'),
        ),
      );
      return;
    }

    setState(() {
      _messages.add({'role': 'user', 'text': teks});
      _isLoading = true;
    });
    if (teksSaran == null) _controller.clear();
    _scrollKeBawah();

    try {
      final contents = _messages.map((m) {
        return {
          'role': m['role'] == 'user' ? 'user' : 'model',
          'parts': [
            {'text': m['text']?.toString() ?? ''}
          ]
        };
      }).toList();

      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$_apiKey',
      );
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'contents': contents}),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        final balasan = data['candidates'][0]['content']['parts'][0]['text'];
        setState(() => _messages.add({'role': 'model', 'text': balasan}));
      } else {
        final err = data['error']?['message'] ?? 'Gagal menghubungi Gemini';
        setState(() => _messages.add({'role': 'model', 'text': 'Error: $err'}));
      }
    } catch (e) {
      setState(() => _messages.add({'role': 'model', 'text': 'Koneksi gagal: $e'}));
    } finally {
      setState(() => _isLoading = false);
      _scrollKeBawah();
    }
  }

  Widget _tampilanAwal() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E1633),
                border: Border.all(color: const Color(0xFF9D4EDD), width: 1.5),
              ),
              child: const Icon(Icons.auto_awesome, size: 40, color: Color(0xFFC77DFF)),
            ),
            const SizedBox(height: 18),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFFE0AAFF), Color(0xFF9D4EDD), Color(0xFF72EFDD)],
              ).createShader(bounds),
              child: const Text(
                'Halo! Aku R.S.O AI',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ada yang bisa kubantu hari ini?',
              style: TextStyle(fontSize: 15, color: Colors.white60),
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: _saranPrompt.map((saran) {
                final teksSaran = saran.toString();
                return ActionChip(
                  backgroundColor: const Color(0xFF1A1625),
                  side: const BorderSide(color: Color(0xFF3C2A63)),
                  label: Text(teksSaran, style: const TextStyle(color: Color(0xFFE0AAFF))),
                  onPressed: () => _kirimPesan(teksSaran),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E0C15),
        elevation: 0,
        title: Row(
          children: const [
            Icon(Icons.auto_awesome, color: Color(0xFFC77DFF), size: 20),
            SizedBox(width: 8),
            Text('R.S.O AI', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_comment_outlined, color: Colors.white70),
            onPressed: _chatBaru,
            tooltip: 'Chat Baru',
          ),
          IconButton(
            icon: const Icon(Icons.vpn_key_outlined, color: Color(0xFFC77DFF)),
            onPressed: _aturApiKey,
            tooltip: 'Atur API Key',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? _tampilanAwal()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final isUser = _messages[i]['role'] == 'user';
                        final teks = _messages[i]['text']?.toString() ?? '';
                        if (isUser) {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.78,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2B1E4A),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(18),
                                  topRight: Radius.circular(18),
                                  bottomLeft: Radius.circular(18),
                                  bottomRight: Radius.circular(4),
                                ),
                                border: Border.all(color: const Color(0xFF5A3E9E)),
                              ),
                              child: SelectableText(
                                teks,
                                style: const TextStyle(color: Colors.white, fontSize: 15),
                              ),
                            ),
                          );
                        } else {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 2, right: 10),
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xFF23193B),
                                  ),
                                  child: const Icon(
                                    Icons.auto_awesome,
                                    size: 16,
                                    color: Color(0xFFC77DFF),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SelectableText(
                                        teks,
                                        style: const TextStyle(
                                          color: Color(0xFFEDE9FE),
                                          fontSize: 15,
                                          height: 1.45,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      InkWell(
                                        onTap: () {
                                          Clipboard.setData(ClipboardData(text: teks));
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              duration: Duration(seconds: 1),
                                              content: Text('Teks disalin'),
                                            ),
                                          );
                                        },
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(vertical: 4),
                                          child: Icon(Icons.copy, size: 15, color: Colors.white38),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                      },
                    ),
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: LinearProgressIndicator(
                  color: Color(0xFFC77DFF),
                  backgroundColor: Color(0xFF1E1633),
                ),
              ),
            Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1625),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xFF3C2A63)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      maxLines: 4,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Tanya R.S.O AI...',
                        hintStyle: TextStyle(color: Colors.white38),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isLoading ? null : () => _kirimPesan(),
                    icon: const Icon(Icons.send_rounded, color: Color(0xFFC77DFF)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
