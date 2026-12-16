import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:musai/museum_artworks_screen.dart';
import 'package:musai/curator_auth_screen.dart';
import 'package:musai/curator_dashboard.dart';

class MuseumListScreen extends StatefulWidget {
  const MuseumListScreen({super.key});

  @override
  State<MuseumListScreen> createState() => _MuseumListScreenState();
}

class _MuseumListScreenState extends State<MuseumListScreen> {
  final _supabase = Supabase.instance.client;
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _allMuseums = [];
  List<Map<String, dynamic>> _filteredMuseums = [];

  bool _loading = true;
  bool _sortingByGps = false;

  Position? _userPosition;

  @override
  void initState() {
    super.initState();
    _loadMuseums();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // Caricamento dei musei da Supabase
  Future<void> _loadMuseums() async {
    setState(() => _loading = true);

    try {
      final data = await _supabase
          .from('museums')
          .select()
          .order('name', ascending: true);

      final list = (data as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (!mounted) return;

      setState(() {
        _allMuseums = list;
        _updateFilter();
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore caricamento musei: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // Aggiorna i risultati senza richiamare setState
  void _updateFilter() {
    final query = _searchCtrl.text.trim().toLowerCase();

    final filtered = _allMuseums.where((m) {
      final name = (m['name'] ?? '').toString().toLowerCase();
      final city = (m['city'] ?? '').toString().toLowerCase();

      return name.contains(query) || city.contains(query);
    }).toList();

    // Se abbiamo la posizione GPS, ordiniamo per distanza
    if (_userPosition != null) {
      filtered.sort((a, b) {
        final distA = _getMuseumDistance(a);
        final distB = _getMuseumDistance(b);

        // I musei senza coordinate vengono messi in fondo
        if (distA == null && distB == null) return 0;
        if (distA == null) return 1;
        if (distB == null) return -1;

        return distA.compareTo(distB);
      });
    }

    _filteredMuseums = filtered;
  }

  // Aggiornamento della ricerca dinamica
  void _applyFilter() {
    setState(() {
      _updateFilter();
    });
  }

  // Immagine del museo nella lista
  Widget _buildMuseumImage(Map<String, dynamic> museum) {
    final imageUrl = (museum['image_url'] ?? '').toString().trim();

    if (imageUrl.isEmpty) {
      return _museumImagePlaceholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        imageUrl,
        width: 76,
        height: 76,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;

          return Container(
            width: 76,
            height: 76,
            color: Colors.grey.shade200,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _museumImagePlaceholder();
        },
      ),
    );
  }

  // Immagine segnaposto se la foto non è disponibile
  Widget _museumImagePlaceholder() {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        Icons.museum_outlined,
        size: 36,
        color: Colors.grey.shade600,
      ),
    );
  }

  // Calcolo della distanza dal museo all'utente
  double? _getMuseumDistance(Map<String, dynamic> museum) {
    final latitude = museum['latitude'];
    final longitude = museum['longitude'];

    if (latitude == null ||
        longitude == null ||
        _userPosition == null) {
      return null;
    }

    return _distanceKm(
      _userPosition!.latitude,
      _userPosition!.longitude,
      (latitude as num).toDouble(),
      (longitude as num).toDouble(),
    );
  }

  // Formula di Haversine
  double _distanceKm(
      double lat1,
      double lon1,
      double lat2,
      double lon2,
      ) {
    const r = 6371.0;

    final dLat = (lat2 - lat1) * pi / 180.0;
    final dLon = (lon2 - lon1) * pi / 180.0;

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180.0) *
            cos(lat2 * pi / 180.0) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 *
        atan2(
          sqrt(a.clamp(0.0, 1.0)),
          sqrt((1 - a).clamp(0.0, 1.0)),
        );

    return r * c;
  }

  // Ordinamento dei musei in base alla posizione GPS
  Future<void> _sortByNearbyLocation() async {
    setState(() => _sortingByGps = true);

    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception(
          'Attiva il servizio di localizzazione del dispositivo.',
        );
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Permesso posizione negato. Usa la barra di ricerca.',
            ),
          ),
        );

        return;
      }

      final pos = await Geolocator.getCurrentPosition();

      if (!mounted) return;

      setState(() {
        _userPosition = pos;
        _updateFilter();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Musei ordinati dal più vicino a te.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossibile rilevare posizione: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sortingByGps = false);
      }
    }
  }

  // Accesso all'area riservata ai curatori
  void _openCuratorArea() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CuratorAuthScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(
              Icons.account_balance,
              color: Color(0xFF2E1F18),
              size: 22,
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'MusAI — Scegli il Museo',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFF2E1F18),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Material(
                color: const Color(0xFFFCF9F5),
                borderRadius: BorderRadius.circular(24),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: _openCuratorArea,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFD6C7B8),
                        width: 1,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.admin_panel_settings_outlined,
                          size: 18,
                          color: Color(0xFF2E1F18),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Curatori',
                          style: TextStyle(
                            color: Color(0xFF2E1F18),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => _applyFilter(),
                    decoration: InputDecoration(
                      hintText: 'Cerca museo o città...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: const Color(0xFFFCF9F5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: 'Ordina per vicinanza GPS',
                  child: Material(
                    color: const Color(0xFF6E4E3A),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _sortingByGps ? null : _sortByNearbyLocation,
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: Center(
                          child: _sortingByGps
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : const Icon(
                            Icons.my_location,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : _filteredMuseums.isEmpty
                ? const Center(
              child: Text('Nessun museo trovato.'),
            )
                : RefreshIndicator(
              onRefresh: _loadMuseums,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _filteredMuseums.length,
                itemBuilder: (context, index) {
                  final museum = _filteredMuseums[index];

                  final distance = _getMuseumDistance(museum);

                  final distanceLabel = distance != null
                      ? '${distance.toStringAsFixed(1)} km'
                      : null;

                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: 10,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      leading: _buildMuseumImage(museum),
                      title: Text(
                        (museum['name'] ?? '').toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        '${museum['city'] ?? ''} • '
                            '${museum['description'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: distanceLabel != null
                          ? Chip(
                        label: Text(distanceLabel),
                      )
                          : const Icon(
                        Icons.chevron_right,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MuseumArtworksScreen(
                              museum: museum,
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