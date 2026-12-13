import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'iniciar_sessao.dart';

/// Ecrã de redefinição de palavra-passe após recuperação por e-mail.
class NovaPalavraPasse extends StatefulWidget {
  /// Constrói o ecrã de atualização de palavra-passe.
  const NovaPalavraPasse({super.key});

  @override
  State<NovaPalavraPasse> createState() => _NovaPalavraPasseState();
}

class _NovaPalavraPasseState extends State<NovaPalavraPasse> {
  final _formKey = GlobalKey<FormState>();
  final _novaPasswordController = TextEditingController();
  final _confirmarPasswordController = TextEditingController();

  bool _carregando = false;
  String? _mensagemErro;

  @override
  void dispose() {
    _novaPasswordController.dispose();
    _confirmarPasswordController.dispose();
    super.dispose();
  }

  /// Atualiza a palavra-passe do utilizador na conta Supabase.
  Future<void> _guardarPalavraPasse() async {
    setState(() {
      _mensagemErro = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_novaPasswordController.text != _confirmarPasswordController.text) {
      setState(() {
        _mensagemErro = 'As palavras-passe não coincidem.';
      });
      return;
    }

    setState(() {
      _carregando = true;
    });

    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _novaPasswordController.text),
      );

      await Supabase.instance.client.auth.signOut();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Palavra-passe atualizada com sucesso!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const IniciarSessao()),
          (route) => false,
        );
      }
    } on AuthException catch (e) {
      setState(() {
        _mensagemErro = e.message;
      });
    } catch (e) {
      setState(() {
        _mensagemErro = 'Erro ao atualizar a palavra-passe. Tenta novamente.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Nova Palavra-passe'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF371B24) : const Color(0xFFFFF1F2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? const Color(0xFF9F1239) : const Color(0xFFFDA4AF),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/logo.jpeg',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.lock_reset,
                        size: 44,
                        color: isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Flappy ISCTE',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Define a tua nova palavra-passe',
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),

                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? Colors.black26 : const Color(0x0A000000),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_mensagemErro != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12.0),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Text(
                              _mensagemErro!,
                              style: TextStyle(color: Colors.red.shade900),
                            ),
                          ),
                          const SizedBox(height: 16.0),
                        ],
                        TextFormField(
                          controller: _novaPasswordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Nova Palavra-passe',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: (valor) {
                            final v = valor ?? '';
                            if (v.isEmpty) {
                              return 'Introduz a nova palavra-passe.';
                            }
                            if (v.length < 6) {
                              return 'A palavra-passe deve ter pelo menos 6 caracteres.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16.0),
                        TextFormField(
                          controller: _confirmarPasswordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Confirmar Nova Palavra-passe',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.lock_reset),
                          ),
                          validator: (valor) {
                            final v = valor ?? '';
                            if (v.isEmpty) {
                              return 'Confirma a nova palavra-passe.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24.0),
                        _carregando
                            ? const Center(child: CircularProgressIndicator())
                            : FilledButton(
                                onPressed: _guardarPalavraPasse,
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  backgroundColor: const Color(0xFFE11D48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Guardar Palavra-passe',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
