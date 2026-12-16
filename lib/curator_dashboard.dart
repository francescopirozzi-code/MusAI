import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:musai/groq_service.dart';

class CuratorDashboard extends StatefulWidget {
  final Map<String, dynamic> curator;

  const CuratorDashboard({
    super.key,
    required this.curator,
  });

  @override
  State<CuratorDashboard> createState() =>
      _CuratorDashboardState();
}

class _CuratorDashboardState extends State<CuratorDashboard> {
  final _supabase = Supabase.instance.client;

  Map<String, dynamic>? _curator;
  List<Map<String, dynamic>> _artworks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCuratorAndArtworks();
  }


  Future<void> _loadCuratorAndArtworks() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      // Recupera il curatore autenticato dalla schermata precedente.
      final curatorData =
      Map<String, dynamic>.from(widget.curator);

      final museumId = curatorData['museum_id'];

      if (museumId == null) {
        throw Exception(
          'Il curatore non è associato a nessun museo.',
        );
      }

      // Carica esclusivamente le opere del museo del curatore.
      final artworksData = await _supabase
          .from('artworks')
          .select()
          .eq('museum_id', museumId)
          .order('catalog_code', ascending: true);

      final artworksList = (artworksData as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (!mounted) return;

      setState(() {
        _curator = curatorData;
        _artworks = artworksList;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _curator = null;
        _artworks = [];
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore caricamento profilo/opere: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }


  // Il login è simulato tramite la tabella curators:
  // non viene utilizzata una sessione Supabase Auth.
  Future<void> _logout() async {
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _artworkPlaceholder(String code) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: const Color(0xFFE8D8C6),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        code,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Color(0xFF7D5A44),
        ),
      ),
    );
  }

  Widget _buildArtworkThumbnail(Map<String, dynamic> artwork) {
    final imageUrl = (artwork['image_url'] ?? '').toString().trim();
    final code = (artwork['catalog_code'] ?? '#').toString();

    if (imageUrl.isEmpty) {
      return _artworkPlaceholder(code);
    }

    if (imageUrl.startsWith('data:image/')) {
      final commaIndex = imageUrl.indexOf(',');
      if (commaIndex == -1) return _artworkPlaceholder(code);
      try {
        final bytes = base64Decode(imageUrl.substring(commaIndex + 1));
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            bytes,
            width: 68,
            height: 68,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                _artworkPlaceholder(code),
          ),
        );
      } catch (_) {
        return _artworkPlaceholder(code);
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        imageUrl,
        width: 68,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _artworkPlaceholder(code);
        },
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;

          return Container(
            width: 68,
            height: 68,
            color: const Color(0xFFE8D8C6),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openArtworkEditor({
    Map<String, dynamic>? existing,
  }) async {
    if (_curator == null) return;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return ScaffoldMessenger(
          child: ArtworkEditorDialog(
            museumId: _curator!['museum_id'],
            existing: existing,
          ),
        );
      },
    );

    if (saved == true && mounted) {
      await _loadCuratorAndArtworks();
    }
  }

  Future<void> _openVisitorQuestions(Map<String, dynamic> artwork) async {
    try {
      final data = await _supabase
          .from('visitor_questions')
          .select()
          .eq('artwork_id', artwork['id'])
          .order('created_at', ascending: false);

      final questions = (data as List)
          .map((e) => (e['question'] ?? '').toString())
          .where((q) => q.isNotEmpty)
          .toList();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (_) => VisitorQuestionsDialog(
          artworkTitle: (artwork['title'] ?? '').toString(),
          questions: questions,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento domande: $e')),
      );
    }
  }


  Future<void> _deleteArtwork(
      Map<String, dynamic> artwork) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare l’opera?'),
        content: Text(
          'Vuoi eliminare "${artwork['title'] ?? 'questa opera'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final museumId = _curator?['museum_id'];
      final artworkId = artwork['id'];

      if (museumId == null || artworkId == null) {
        throw Exception(
          'ID del museo o dell’opera non disponibile.',
        );
      }

      final deleted = await _supabase
          .from('artworks')
          .delete()
          .eq('id', artworkId)
          .eq('museum_id', museumId)
          .select('id');

      if ((deleted as List).isEmpty) {
        throw Exception(
          'Opera non eliminata. Controlla le policy RLS '
              'e il museo associato all’opera.',
        );
      }

      if (!mounted) return;

      setState(() {
        _artworks.removeWhere(
              (item) => item['id'] == artworkId,
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Opera eliminata correttamente.'),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Errore database (${e.code}): ${e.message}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final curatorName =
    '${_curator?['name'] ?? ''} ${_curator?['surname'] ?? ''}'.trim();

    final museumName =
    (_curator?['museums']?['name'] ?? 'Il tuo Museo').toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Area Curatore'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _curator == null ? null : () => _openArtworkEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Nuova Opera'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEBE0D3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD9C5B0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Benvenuto, $curatorName',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E1F18),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  museumName,
                  style: const TextStyle(
                    color: Color(0xFF6B5649),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _artworks.isEmpty
                ? const Center(
              child: Text(
                'Nessuna opera nel catalogo. Premi +.',
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 80),
              itemCount: _artworks.length,
              itemBuilder: (context, index) {
                final art = _artworks[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    leading: _buildArtworkThumbnail(art),
                    title: Text(
                      (art['title'] ?? '').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E1F18),
                      ),
                    ),
                    subtitle: Text(
                      '${art['catalog_code'] ?? ''} • '
                          '${art['artist'] ?? ''} • '
                          '${art['period'] ?? ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF6B5649),
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Dubbi dei visitatori',
                          icon: const Icon(
                            Icons.question_answer_outlined,
                            color: Color(0xFF7D5A44),
                          ),
                          onPressed: () =>
                              _openVisitorQuestions(art),
                        ),
                        IconButton(
                          tooltip: 'Modifica scheda',
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: Color(0xFF7D5A44),
                          ),
                          onPressed: () =>
                              _openArtworkEditor(existing: art),
                        ),
                        IconButton(
                          tooltip: 'Elimina opera',
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.red.shade700,
                          ),
                          onPressed: () => _deleteArtwork(art),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FINESTRA AUTONOMA PER CREARE E MODIFICARE UN'OPERA
// ============================================================

class ArtworkEditorDialog extends StatefulWidget {
  final dynamic museumId;
  final Map<String, dynamic>? existing;

  const ArtworkEditorDialog({
    super.key,
    required this.museumId,
    this.existing,
  });

  @override
  State<ArtworkEditorDialog> createState() => _ArtworkEditorDialogState();
}

class _ArtworkEditorDialogState extends State<ArtworkEditorDialog> {
  final _supabase = Supabase.instance.client;
  final _picker = ImagePicker();

  late final TextEditingController codeCtrl;
  late final TextEditingController titleCtrl;
  late final TextEditingController artistCtrl;
  late final TextEditingController periodCtrl;
  late final TextEditingController imageUrlCtrl;
  late final TextEditingController notesCtrl;
  late final TextEditingController summaryCtrl;
  late final TextEditingController descCtrl;

  Uint8List? selectedImageBytes;
  String? selectedImageName;

  bool generatingAi = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    final artwork = widget.existing;

    codeCtrl = TextEditingController(
      text: (artwork?['catalog_code'] ?? '').toString(),
    );
    titleCtrl = TextEditingController(
      text: (artwork?['title'] ?? '').toString(),
    );
    artistCtrl = TextEditingController(
      text: (artwork?['artist'] ?? '').toString(),
    );
    periodCtrl = TextEditingController(
      text: (artwork?['period'] ?? '').toString(),
    );
    imageUrlCtrl = TextEditingController(
      text: (artwork?['image_url'] ?? '').toString(),
    );
    notesCtrl = TextEditingController();
    summaryCtrl = TextEditingController(
      text: (artwork?['summary'] ?? '').toString(),
    );
    descCtrl = TextEditingController(
      text: (artwork?['description'] ?? '').toString(),
    );
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    titleCtrl.dispose();
    artistCtrl.dispose();
    periodCtrl.dispose();
    imageUrlCtrl.dispose();
    notesCtrl.dispose();
    summaryCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _pickImageFromDevice() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (picked == null) return;

      final bytes = await picked.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedImageBytes = bytes;
        selectedImageName = picked.name;
        imageUrlCtrl.clear();
      });
    } catch (e) {
      _showMessage('Errore selezione immagine: $e');
    }
  }

  Future<void> _generateWithAi() async {
    if (titleCtrl.text.trim().isEmpty) {
      _showMessage('Inserisci almeno il titolo dell’opera.');
      return;
    }

    setState(() => generatingAi = true);

    try {
      final draft = await GroqService.generateArtworkDraft(
        title: titleCtrl.text.trim(),
        artist: artistCtrl.text.trim(),
        period: periodCtrl.text.trim(),
        notes: notesCtrl.text.trim().isEmpty
            ? descCtrl.text.trim()
            : notesCtrl.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        summaryCtrl.text = draft['summary'] ?? '';
        descCtrl.text = draft['description'] ?? '';
      });
    } catch (e) {
      _showMessage('Errore generazione AI: $e');
    } finally {
      if (mounted) {
        setState(() => generatingAi = false);
      }
    }
  }

  Future<String?> _resolveFinalImageUrl() async {
    if (selectedImageBytes != null) {
      // Il curatore è gestito dall'app tramite la tabella curators,
      // quindi non viene controllata una sessione Supabase Auth.
      // Percorso distinto per museo: utile anche per applicare le policy Storage.
      final fileName =
          '${widget.museumId}/${DateTime.now().microsecondsSinceEpoch}.jpg';

      await _supabase.storage.from('artworks').uploadBinary(
        fileName,
        selectedImageBytes!,
        fileOptions: const FileOptions(
          contentType: 'image/jpeg',
          upsert: false,
        ),
      );

      return _supabase.storage.from('artworks').getPublicUrl(fileName);
    }

    final url = imageUrlCtrl.text.trim();
    return url.isEmpty ? null : url;
  }

  Future<void> _saveArtwork() async {
    if (titleCtrl.text.trim().isEmpty) {
      _showMessage('Inserisci il titolo dell’opera.');
      return;
    }

    if (descCtrl.text.trim().isEmpty) {
      _showMessage('Inserisci la descrizione dell’opera.');
      return;
    }

    if (widget.museumId == null) {
      _showMessage('Museo non associato al profilo curatore.');
      return;
    }

    final code = codeCtrl.text.trim();

    if (code.isEmpty) {
      _showMessage('Inserisci il codice dell’opera.');
      return;
    }

    final duplicate = await _supabase
        .from('artworks')
        .select('id')
        .eq('museum_id', widget.museumId)
        .ilike('catalog_code', code);

    final alreadyExists = (duplicate as List).any(
          (art) => art['id'] != widget.existing?['id'],
    );

    if (alreadyExists) {
      _showMessage('Esiste già un’opera con questo codice. Inserisci un codice diverso.');
      return;
    }
    // Nessun controllo Supabase Auth: il login del curatore è simulato.
    setState(() => saving = true);

    try {
      final finalImageUrl = await _resolveFinalImageUrl();

      final payload = <String, dynamic>{
        'museum_id': widget.museumId,
        'catalog_code': codeCtrl.text.trim(),
        'title': titleCtrl.text.trim(),
        'artist': artistCtrl.text.trim(),
        'period': periodCtrl.text.trim(),
        'summary': summaryCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'image_url': finalImageUrl,
      };

      if (widget.existing == null) {
        await _supabase.from('artworks').insert(payload).select('id').single();
      } else {
        final updated = await _supabase
            .from('artworks')
            .update(payload)
            .eq('id', widget.existing!['id'])
            .eq('museum_id', widget.museumId)
            .select('id');
        if ((updated as List).isEmpty) {
          throw Exception(
            'Nessuna opera modificata: controlla la policy UPDATE su artworks.',
          );
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      _showMessage(
        'Errore database (${e.code}): ${e.message}'
            '${e.details == null ? '' : '\n${e.details}'}',
      );
    } catch (e) {
      _showMessage('Errore salvataggio: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _buildImagePreview() {
    if (selectedImageBytes != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              selectedImageBytes!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xCC5C3E2E),
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: 'Rimuovi foto selezionata',
                icon: const Icon(Icons.close, size: 18, color: Colors.white),
                onPressed: saving || generatingAi
                    ? null
                    : () {
                  setState(() {
                    selectedImageBytes = null;
                    selectedImageName = null;
                  });
                },
              ),
            ),
          ),
        ],
      );
    }

    final url = imageUrlCtrl.text.trim();

    if (url.isEmpty) {
      return Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFEFE6DC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD9C5B0)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 32,
              color: Color(0xFF7D5A44),
            ),
            SizedBox(height: 6),
            Text(
              'Nessuna fotografia selezionata',
              style: TextStyle(color: Color(0xFF6B5649)),
            ),
          ],
        ),
      );
    }

    if (url.startsWith('data:image/')) {
      final commaIndex = url.indexOf(',');
      if (commaIndex != -1) {
        try {
          final bytes = base64Decode(url.substring(commaIndex + 1));
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              bytes,
              height: 180,
              width: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 120,
                  color: const Color(0xFFE8D8C6),
                  alignment: Alignment.center,
                  child: const Text(
                    'Impossibile caricare questa immagine',
                    textAlign: TextAlign.center,
                  ),
                );
              },
            ),
          );
        } catch (_) {}
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        key: ValueKey(url),
        height: 180,
        width: double.infinity,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 120,
            color: const Color(0xFFE8D8C6),
            alignment: Alignment.center,
            child: const Text(
              'Impossibile caricare questa immagine',
              textAlign: TextAlign.center,
            ),
          );
        },
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;

          return const SizedBox(
            height: 180,
            child: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final screenHeight = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 24,
        ),
        child: SizedBox(
          width: 560,
          height: screenHeight * 0.85,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEditing ? 'Modifica Scheda Opera' : 'Nuova Opera',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: const Color(0xFF2E1F18),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    TextField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Codice cartellino (es. 003)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Titolo opera',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: artistCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Artista / Autore',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: periodCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Periodo / Data',
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: saving || generatingAi
                            ? null
                            : _pickImageFromDevice,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(
                          selectedImageName != null
                              ? 'Foto selezionata: $selectedImageName'
                              : 'Scegli immagine dal dispositivo',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: imageUrlCtrl,
                      keyboardType: TextInputType.url,
                      onChanged: (_) {
                        setState(() {
                          selectedImageBytes = null;
                          selectedImageName = null;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'Oppure inserisci URL immagine',
                        hintText: 'https://...',
                        prefixIcon: const Icon(Icons.image_outlined),
                        suffixIcon: imageUrlCtrl.text.trim().isNotEmpty
                            ? IconButton(
                          tooltip: 'Rimuovi immagine',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            imageUrlCtrl.clear();
                            setState(() {});
                          },
                        )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildImagePreview(),
                    const SizedBox(height: 18),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Appunti grezzi per l’AI (opzionale)',
                        hintText: 'Scrivi parole chiave o informazioni sull’opera',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed:
                        generatingAi || saving ? null : _generateWithAi,
                        icon: generatingAi
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          generatingAi
                              ? 'Generazione in corso...'
                              : 'Genera / Riassumi Scheda con AI',
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: summaryCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Riassunto breve',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Scheda completa dell’opera',
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: saving || generatingAi
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Annulla'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: saving || generatingAi ? null : _saveArtwork,
                      icon: saving
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.save),
                      label: Text(saving ? 'Salvataggio...' : 'Salva'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// FINESTRA DOMANDE DEI VISITATORI
// ============================================================

class VisitorQuestionsDialog extends StatefulWidget {
  final String artworkTitle;
  final List<String> questions;

  const VisitorQuestionsDialog({
    super.key,
    required this.artworkTitle,
    required this.questions,
  });

  @override
  State<VisitorQuestionsDialog> createState() =>
      _VisitorQuestionsDialogState();
}

class _VisitorQuestionsDialogState extends State<VisitorQuestionsDialog> {
  String? aiSummary;
  bool analyzing = false;

  Future<void> _summarize() async {
    setState(() => analyzing = true);

    try {
      final result = await GroqService.summarizeVisitorQuestions(
        artworkTitle: widget.artworkTitle,
        questions: widget.questions,
      );

      if (!mounted) return;

      setState(() => aiSummary = result);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore analisi AI: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => analyzing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Dubbi su: ${widget.artworkTitle}',
        style: const TextStyle(
          color: Color(0xFF2E1F18),
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.questions.isEmpty)
                const Text(
                  'Nessuna domanda ricevuta finora dai visitatori.',
                )
              else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: analyzing ? null : _summarize,
                    icon: analyzing
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.analytics_outlined),
                    label: Text(
                      analyzing
                          ? 'Analisi in corso...'
                          : 'Sintetizza dubbi ricorrenti con AI',
                    ),
                  ),
                ),
                if (aiSummary != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFE4D6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFD9C5B0)),
                    ),
                    child: Text(
                      aiSummary!,
                      style: const TextStyle(color: Color(0xFF2E1F18)),
                    ),
                  ),
                ],
                const Divider(height: 20),
                const Text(
                  'Ultime domande dei visitatori:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E1F18),
                  ),
                ),
                const SizedBox(height: 6),
                ...widget.questions.map(
                      (question) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '• $question',
                      style: const TextStyle(color: Color(0xFF2E1F18)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Chiudi'),
        ),
      ],
    );
  }
}