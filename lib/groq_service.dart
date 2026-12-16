import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:musai/config.dart';

class GroqService {
  static const String _endpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  static const String _model = 'openai/gpt-oss-120b';

  // Metodo principale per comunicare con Groq
  static Future<String> _chatCompletion({
    required String systemPrompt,
    required String userPrompt,
    List<Map<String, dynamic>> history = const [],
  }) async {
    final messages = <Map<String, dynamic>>[
      {
        'role': 'system',
        'content': systemPrompt,
      },
      ...history,
      {
        'role': 'user',
        'content': userPrompt,
      },
    ];

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${AppConfig.groqApiKey}',
      },
      body: jsonEncode({
        'model': _model,
        'messages': messages,
        'temperature': 0.5,
        'max_tokens': 700,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Errore Groq (${response.statusCode}): ${response.body}',
      );
    }

    final data = jsonDecode(
      utf8.decode(response.bodyBytes),
    ) as Map<String, dynamic>;

    final choices = data['choices'] as List<dynamic>;

    if (choices.isEmpty) {
      throw Exception('Groq non ha restituito alcuna risposta.');
    }

    final message =
    choices.first['message'] as Map<String, dynamic>;

    return (message['content'] ?? '').toString().trim();
  }

  // 1. Chat contestuale per il visitatore sull'opera
  static Future<String> askAboutArtwork({
    required Map<String, dynamic> artwork,
    required String question,
    required List<Map<String, dynamic>> history,
  }) async {
    final systemPrompt = '''
Sei MusAI, la guida museale intelligente.

Rispondi alle domande del visitatore sull'opera seguente usando come riferimento principale i dati curati dal museo, arricchendoli con contesto storico-artistico accurato se utile.

Rispondi SEMPRE nella stessa lingua usata dal visitatore nella sua domanda.

Sii chiaro, coinvolgente e conciso.

DATI DELL'OPERA:
- Titolo: ${artwork['title']}
- Artista: ${artwork['artist']}
- Periodo: ${artwork['period']}
- Riassunto: ${artwork['summary']}
- Scheda curata: ${artwork['description']}
''';

    return _chatCompletion(
      systemPrompt: systemPrompt,
      userPrompt: question,
      history: history,
    );
  }

  // 2. Assistente AI per i curatori:
  // genera riassunto e scheda completa da appunti
  static Future<Map<String, String>> generateArtworkDraft({
    required String title,
    required String artist,
    required String period,
    required String notes,
  }) async {
    const systemPrompt = '''
Sei un assistente editoriale per curatori museali.

Dato il titolo, l'artista, il periodo e alcuni appunti grezzi (o un testo lungo), genera:

1) Un RIASSUNTO breve (massimo 2 frasi, chiaro e divulgativo per il cartellino).
2) Una SCHEDA COMPLETA (6-10 righe ben strutturate, autorevoli ma accessibili ai visitatori).

Restituisci SOLO un oggetto JSON valido con due chiavi:
"summary" e "description", senza markdown o testo extra.

Non inventare informazioni storiche o attributi dell'opera non presenti nei dati forniti.
Se mancano informazioni, mantieni una formulazione prudente.
''';

    final userPrompt = '''
Titolo: $title
Artista: $artist
Periodo: $period
Appunti / Testo di partenza: $notes
''';

    final raw = await _chatCompletion(
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
    );

    final cleaned = raw
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final parsed = jsonDecode(cleaned) as Map<String, dynamic>;

    return {
      'summary': (parsed['summary'] ?? '').toString().trim(),
      'description':
      (parsed['description'] ?? '').toString().trim(),
    };
  }

  // 3. Analisi AI dei dubbi ricorrenti dei visitatori per il curatore
  static Future<String> summarizeVisitorQuestions({
    required String artworkTitle,
    required List<String> questions,
  }) async {
    const systemPrompt = '''
Sei un analista museale.

Analizza l'elenco delle domande poste dai visitatori sull'opera e sintetizza in 3-4 punti elenco:

- I dubbi più ricorrenti e gli aspetti che suscitano maggiore curiosità.
- Un suggerimento pratico su cosa aggiungere alla scheda dell'opera per chiarire questi dubbi.

Rispondi in italiano in modo sintetico.
''';

    final userPrompt = '''
Opera: $artworkTitle

Domande dei visitatori:
${questions.map((q) => '- $q').join('\n')}
''';

    return _chatCompletion(
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
    );
  }
}