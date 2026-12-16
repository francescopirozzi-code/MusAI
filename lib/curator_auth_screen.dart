import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:musai/curator_dashboard.dart';

class CuratorAuthScreen extends StatefulWidget {
  const CuratorAuthScreen({super.key});

  @override
  State<CuratorAuthScreen> createState() =>
      _CuratorAuthScreenState();
}

class _CuratorAuthScreenState extends State<CuratorAuthScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final TextEditingController _emailCtrl =
  TextEditingController();

  final TextEditingController _passwordCtrl =
  TextEditingController();

  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci email e password.'),
        ),
      );
      return;
    }

    if (_loading) return;

    setState(() => _loading = true);

    try {
      final curator = await _supabase
          .from('curators')
          .select('*, museums(name)')
          .ilike('email', email)
          .eq('password', password)
          .maybeSingle();

      if (curator == null) {
        throw Exception('Email o password non validi.');
      }

      if (curator['museum_id'] == null) {
        throw Exception(
          'Questo curatore non è associato a nessun museo.',
        );
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CuratorDashboard(
            curator: Map<String, dynamic>.from(curator),
          ),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore Supabase: ${e.message}'),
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
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accesso Curatori'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE8D8C6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.museum,
                      size: 40,
                      color: Color(0xFF7D5A44),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Accedi per gestire il catalogo del tuo museo',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E1F18),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email istituzionale',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _loading ? null : _login,
                  child: _loading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text('Accedi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}