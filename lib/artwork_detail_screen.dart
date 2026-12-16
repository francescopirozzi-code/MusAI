import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:musai/groq_service.dart';

class ArtworkDetailScreen extends StatefulWidget {
  final Map<String, dynamic> artwork;

  const ArtworkDetailScreen({
    super.key,
    required this.artwork,
  });

  @override
  State<ArtworkDetailScreen> createState() =>
      _ArtworkDetailScreenState();
}

class _ArtworkDetailScreenState
    extends State<ArtworkDetailScreen> {
  final _supabase = Supabase.instance.client;
  final _questionCtrl = TextEditingController();

  // CORRETTO: dichiarazione della lista dei messaggi
  final List<Map<String, dynamic>> _messages = [];

  bool _sending = false;

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  Widget _buildArtworkImage(String imageUrl) {
    if (imageUrl.isEmpty) {
      return _imagePlaceholder(
        'Nessuna immagine disponibile',
      );
    }

    if (imageUrl.startsWith('data:image/')) {
      final commaIndex = imageUrl.indexOf(',');

      if (commaIndex == -1) {
        return _imagePlaceholder('Immagine non disponibile');
      }

      try {
        final bytes = base64Decode(
          imageUrl.substring(commaIndex + 1),
        );

        return Image.memory(
          bytes,
          width: double.infinity,
          height: 280,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return _imagePlaceholder(
              'Immagine non disponibile',
            );
          },
        );
      } catch (_) {
        return _imagePlaceholder(
          'Immagine non disponibile',
        );
      }
    }

    return Image.network(
      imageUrl,
      width: double.infinity,
      height: 280,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;

        return const SizedBox(
          height: 280,
          child: Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return _imagePlaceholder(
          'Immagine non disponibile',
        );
      },
    );
  }

  Widget _imagePlaceholder(String message) {
    return Container(
      width: double.infinity,
      height: 180,
      color: const Color(0xFFE8D8C6),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.image_not_supported_outlined,
            size: 42,
            color: Color(0xFF7D5A44),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: Color(0xFF6B5649),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendQuestion() async {
    final text = _questionCtrl.text.trim();

    if (text.isEmpty || _sending) return;

    setState(() {
      _messages.add({
        'role': 'user',
        'content': text,
      });

      _questionCtrl.clear();
      _sending = true;
    });

    try {
      await _supabase.from('visitor_questions').insert({
        'artwork_id': widget.artwork['id'],
        'question': text,
      });

      // Recupera la cronologia precedente alla domanda corrente.
      final historyWithoutLast = _messages.sublist(
        0,
        _messages.length - 1,
      );

      final answer = await GroqService.askAboutArtwork(
        artwork: widget.artwork,
        question: text,
        history: historyWithoutLast,
      );

      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': answer,
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'assistant',
          'content':
          'Si è verificato un errore nel contattare MusAI: $e',
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.artwork;
    final imageUrl =
    (art['image_url'] ?? '').toString().trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          (art['title'] ?? 'Dettaglio Opera').toString(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        color: const Color(0xFFEDE2D5),
                        child: _buildArtworkImage(imageUrl),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Chip(
                                  label: Text(
                                    'Cod. ${art['catalog_code'] ?? '-'}',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    (art['period'] ?? '')
                                        .toString(),
                                    style: const TextStyle(
                                      color: Color(0xFF6B5649),
                                      fontWeight:
                                      FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              (art['title'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2E1F18),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              (art['artist'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 16,
                                fontStyle: FontStyle.italic,
                                color: Color(0xFF7D5A44),
                              ),
                            ),
                            const Divider(height: 24),
                            if ((art['summary'] ?? '')
                                .toString()
                                .isNotEmpty) ...[
                              Container(
                                width: double.infinity,
                                padding:
                                const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color:
                                  const Color(0xFFF3E9DD),
                                  borderRadius:
                                  BorderRadius.circular(10),
                                ),
                                child: Text(
                                  (art['summary'] ?? '')
                                      .toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2E1F18),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            Text(
                              (art['description'] ?? '')
                                  .toString(),
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.45,
                                color: Color(0xFF2E1F18),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: Color(0xFF7D5A44),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Chiedi a MusAI su quest\'opera',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E1F18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Fai qualsiasi domanda nella tua lingua '
                      'su storia, tecnica o simboli.',
                  style: TextStyle(
                    color: Color(0xFF6B5649),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),

                ..._messages.map((msg) {
                  final isUser = msg['role'] == 'user';

                  return Align(
                    alignment: isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin:
                      const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      constraints:
                      const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: isUser
                            ? const Color(0xFF7D5A44)
                            : const Color(0xFFE8D8C6),
                        borderRadius:
                        BorderRadius.circular(14),
                        border: isUser
                            ? null
                            : Border.all(
                          color:
                          const Color(0xFFD9C5B0),
                        ),
                      ),
                      child: Text(
                        (msg['content'] ?? '').toString(),
                        style: TextStyle(
                          color: isUser
                              ? Colors.white
                              : const Color(0xFF2E1F18),
                          height: 1.35,
                        ),
                      ),
                    ),
                  );
                }),

                if (_sending)
                  const Padding(
                    padding:
                    EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'MusAI sta elaborando la risposta...',
                          style: TextStyle(
                            color: Color(0xFF6B5649),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Container(
              padding:
              const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Color(0xFFEDE2D5),
                border: Border(
                  top: BorderSide(
                    color: Color(0xFFD9C5B0),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendQuestion(),
                      decoration: InputDecoration(
                        hintText:
                        'Scrivi una domanda sull\'opera...',
                        border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(24),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: Color(0xFFD9C5B0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: Color(0xFF7D5A44),
                            width: 1.6,
                          ),
                        ),
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed:
                    _sending ? null : _sendQuestion,
                    style: IconButton.styleFrom(
                      backgroundColor:
                      const Color(0xFF7D5A44),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}