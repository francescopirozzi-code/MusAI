import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:musai/artwork_detail_screen.dart';

class MuseumArtworksScreen extends StatefulWidget {
  final Map<String, dynamic> museum;

  const MuseumArtworksScreen({
    super.key,
    required this.museum,
  });

  @override
  State<MuseumArtworksScreen> createState() =>
      _MuseumArtworksScreenState();
}

class _MuseumArtworksScreenState
    extends State<MuseumArtworksScreen> {
  final _supabase = Supabase.instance.client;
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _allArtworks = [];
  List<Map<String, dynamic>> _filteredArtworks = [];

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadArtworks();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadArtworks() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final museumId = widget.museum['id'];

      if (museumId == null) {
        throw StateError('ID del museo mancante.');
      }

      final data = await _supabase
          .from('artworks')
          .select()
          .eq('museum_id', museumId)
          .order('catalog_code', ascending: true);

      final list = (data as List)
          .map((item) =>
      Map<String, dynamic>.from(item as Map))
          .toList();

      if (!mounted) return;

      setState(() {
        _allArtworks = list;
        _updateFilter();
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore caricamento opere: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _updateFilter() {
    final query = _searchCtrl.text.trim().toLowerCase();

    _filteredArtworks = _allArtworks.where((art) {
      final code =
      (art['catalog_code'] ?? '').toString().toLowerCase();

      final title =
      (art['title'] ?? '').toString().toLowerCase();

      final artist =
      (art['artist'] ?? '').toString().toLowerCase();

      return code.contains(query) ||
          title.contains(query) ||
          artist.contains(query);
    }).toList();
  }

  void _applyFilter() {
    setState(_updateFilter);
  }

  Widget _buildArtworkThumbnail(
      Map<String, dynamic> art) {
    final imageUrl =
    (art['image_url'] ?? '').toString().trim();

    final code =
    (art['catalog_code'] ?? '').toString();

    Widget placeholder() {
      return Container(
        color: const Color(0xFFE8D8C6),
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_not_supported_outlined,
          size: 30,
          color: Color(0xFF7D5A44),
        ),
      );
    }

    Widget buildImage() {
      if (imageUrl.isEmpty) {
        return placeholder();
      }

      if (imageUrl.startsWith('data:image/')) {
        final commaIndex = imageUrl.indexOf(',');

        if (commaIndex == -1) {
          return placeholder();
        }

        try {
          final bytes = base64Decode(
            imageUrl.substring(commaIndex + 1),
          );

          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return placeholder();
            },
          );
        } catch (_) {
          return placeholder();
        }
      }

      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) {
            return child;
          }

          return Container(
            color: const Color(0xFFE8D8C6),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return placeholder();
        },
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 76,
        height: 76,
        child: Stack(
          fit: StackFit.expand,
          children: [
            buildImage(),

            if (code.isNotEmpty)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 3,
                    horizontal: 4,
                  ),
                  color: const Color(0xCC5C3E2E),
                  child: Text(
                    code,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final museumName =
    (widget.museum['name'] ?? 'Museo').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(museumName),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              14,
              16,
              8,
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => _applyFilter(),
              decoration: InputDecoration(
                hintText:
                'Cerca opera, artista o codice cartellino (es. 001)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    _applyFilter();
                  },
                )
                    : null,
              ),
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : _filteredArtworks.isEmpty
                ? RefreshIndicator(
              onRefresh: _loadArtworks,
              child: ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Center(
                    child: Text(
                      'Nessuna opera trovata.',
                    ),
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadArtworks,
              child: ListView.builder(
                physics:
                const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount:
                _filteredArtworks.length,
                itemBuilder: (context, index) {
                  final art =
                  _filteredArtworks[index];

                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: 10,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding:
                      const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      leading:
                      _buildArtworkThumbnail(art),
                      title: Text(
                        (art['title'] ?? '').toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E1F18),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Padding(
                        padding:
                        const EdgeInsets.only(top: 4),
                        child: Text(
                          '${art['artist'] ?? ''} • '
                              '${art['period'] ?? ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF6B5649),
                          ),
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: Color(0xFF7D5A44),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ArtworkDetailScreen(
                                  artwork: art,
                                ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}