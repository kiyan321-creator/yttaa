import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const MaterialApp(
      title: 'R.S.O AI',
      debugShowCheckedModeBanner: false,
      home: ChatPage(),
    ));

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final List> _messages = [];
  final TextEditingController _controller = TextEditingController();
  String _apiKey = '';
  bool _isLoading = false;

  void _aturApiKey() {
    final keyController = TextEditingController(text: _apiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Masukkan Gemini API Key'),
        content: TextField(
          controller: keyController,
          decoration: const InputDecoration(hintText: 'AQ.Ab8R...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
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

  Future<void> _kirimPesan() async {
    final teks = _controller.text.trim();
    if (teks.isEmpty) return;

    if (_apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi API Key dulu lewat ikon kunci di atas!')),
      );
      return;
    }

    setState(() {
      _messages.add({'role': 'user', 'text': teks});
      _isLoading = true;
    });
    _controller.clear();

    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_apiKey',
      );
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': teks}
              ]
            }
          ]
        }),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('R.S.O AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.vpn_key),
            onPressed: _aturApiKey,
            tooltip: 'Atur API Key',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final isUser = _messages[i]['role'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blue[100] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(_messages[i]['text'] ?? ''),
                  ),
                );
              },
            ),
          ),
          if (_isLoading) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Tanya sesuatu ke R.S.O AI...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isLoading ? null : _kirimPesan,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
