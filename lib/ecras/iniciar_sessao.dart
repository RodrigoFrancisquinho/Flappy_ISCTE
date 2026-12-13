import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../servicos/servico_autenticacao.dart';
import 'registo.dart';

/// Ecrã de autenticação e início de sessão de utilizadores.
class IniciarSessao extends StatefulWidget {
  /// Constrói o ecrã de início de sessão com mensagem opcional.
  const IniciarSessao({super.key, this.mensagemInicial});

  final String? mensagemInicial;

  @override
  State<IniciarSessao> createState() => _IniciarSessaoState();
}

class _IniciarSessaoState extends State<IniciarSessao> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _servicoAutenticacao = ServicoAutenticacao();

  bool _carregando = false;
  String? _mensagemErro;

  @override
  void initState() {
    super.initState();
    _mensagemErro = widget.mensagemInicial;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Autentica o utilizador e redireciona para o ecrã principal.
  Future<void> _submeterLogin() async {
    setState(() {
      _mensagemErro = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _carregando = true;
    });

    try {
      await _servicoAutenticacao.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const MyHomePage(title: 'Flappy Game'),
          ),
          (route) => false,
        );
      }
    } on AuthException catch (e) {
      setState(() {
        _mensagemErro = e.message;
      });
    } catch (e) {
      setState(() {
        _mensagemErro = 'Ocorreu um erro ao iniciar sessão. Tenta novamente.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  /// Exibe a caixa de diálogo para enviar o e-mail de recuperação de palavra-passe.
  Future<void> _mostrarDialogRecuperarPalavraPasse() async {
    final emailDialogController = TextEditingController(text: _emailController.text.trim());
    final formKeyDialog = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool enviandoDialog = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Recuperar Palavra-passe'),
              content: Form(
                key: formKeyDialog,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: emailDialogController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: (valor) {
                        final v = valor?.trim() ?? '';
                        if (v.isEmpty) {
                          return 'Introduz o teu email.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: enviandoDialog
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                enviandoDialog
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.0),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : ElevatedButton(
                        onPressed: () async {
                          if (!formKeyDialog.currentState!.validate()) {
                            return;
                          }

                          final emailInput = emailDialogController.text.trim();

                          setDialogState(() {
                            enviandoDialog = true;
                          });

                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(dialogContext);

                          try {
                            await _servicoAutenticacao.recuperarPalavraPasse(emailInput);
                            if (!mounted) return;
                            navigator.pop();
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'E-mail de recuperação enviado! Verifica a tua caixa de entrada.',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            navigator.pop();
                            final mensagem = e.toString().replaceAll('Exception: ', '');
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(mensagem),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        child: const Text('Enviar'),
                      ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Header com logótipo e título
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
                        Icons.flutter_dash,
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
                  'Entra na tua conta para jogar',
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),

                // Cartão com formulário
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
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (valor) {
                            final v = valor?.trim() ?? '';
                            if (v.isEmpty) {
                              return 'Introduz o teu email.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16.0),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Palavra-passe',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: (valor) {
                            final v = valor ?? '';
                            if (v.isEmpty) {
                              return 'Introduz a tua palavra-passe.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24.0),
                        _carregando
                            ? const Center(child: CircularProgressIndicator())
                            : FilledButton(
                                onPressed: _submeterLogin,
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  backgroundColor: const Color(0xFFE11D48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Entrar',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                        const SizedBox(height: 12.0),
                        TextButton(
                          onPressed: _mostrarDialogRecuperarPalavraPasse,
                          child: const Text('Esqueci-me da palavra-passe?'),
                        ),
                        const SizedBox(height: 8.0),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const Registo()),
                            );
                          },
                          child: const Text('Ainda não tens conta? Regista-te aqui.'),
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
