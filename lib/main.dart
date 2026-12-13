import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'componentes/passaro.dart';
import 'configuracoes.dart';
import 'ecras/carteira.dart';
import 'ecras/classificacoes.dart';
import 'ecras/conquistas.dart';
import 'ecras/definicoes.dart';
import 'ecras/desafios_diarios.dart';
import 'ecras/gestao_jogo.dart';
import 'ecras/gestao_utilizadores.dart';
import 'ecras/iniciar_sessao.dart';
import 'ecras/nova_palavra_passe.dart';
import 'ecras/painel_admin.dart';
import 'ecras/registo.dart';
import 'ecras/resumo_carteira.dart';
import 'ecras/seletor_skins.dart';
import 'ecras/sobre.dart';
import 'jogo.dart';
import 'servicos/gestor_conquistas.dart';
import 'servicos/gestor_loja.dart';
import 'servicos/gestor_missoes_diarias.dart';
import 'servicos/gestor_tema.dart';
import 'servicos/servico_autenticacao.dart';
import 'servicos/servico_notificacoes.dart';
import 'servicos/servico_perfil.dart';
import 'servicos/servico_pontuacoes.dart';

/// Ponto de entrada principal da aplicação Flappy ISCTE.

/// Inicializa serviços, notificações, autenticação e arranca a aplicação.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: ConfiguracoesSupabase.url,
    publishableKey: ConfiguracoesSupabase.anonKey,
  );
  await GestorTema().init();
  await ServicoNotificacoes().init();
  await GestorMissoesDiarias().init();
  await GestorLoja().init();
  await GestorConquistas().init();
  ServicoNotificacoes().setupRealtimeGlobalNotifications();
  ServicoNotificacoes().checkRecentGlobalNotifications();

  ServicoNotificacoes.onNotificationTapped = (payload) {
    if (navigatorKey.currentContext != null) {
      DesafiosDiarios.show(navigatorKey.currentContext!);
    }
  };

  runApp(const MyApp());
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Widget raiz da aplicação com configuração de temas e rotas.
class MyApp extends StatefulWidget {
  /// Constrói o widget principal da aplicação.
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final StreamSubscription<AuthState> _authSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authSubscription =
        Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final AuthChangeEvent event = data.event;
      if (event == AuthChangeEvent.passwordRecovery) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (navigatorKey.currentState?.mounted ?? false) {
            navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const NovaPalavraPasse()),
              (route) => false,
            );
          }
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ServicoNotificacoes().checkRecentGlobalNotifications();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    return ListenableBuilder(
      listenable: GestorTema(),
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'Flappy ISCTE',
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFE11D48),
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: const Color(0xFFF8F9FA),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFFB7185),
              brightness: Brightness.dark,
              surface: const Color(0xFF1E1E1E),
            ),
            scaffoldBackgroundColor: const Color(0xFF121212),
          ),
          themeMode: GestorTema().themeMode,
          initialRoute: session == null ? '/login' : '/',
          onGenerateRoute: (settings) {
            final currentSession = Supabase.instance.client.auth.currentSession;
            final name = settings.name;

            if (currentSession == null &&
                name != '/login' &&
                name != '/registo' &&
                name != '/nova-palavra-passe') {
              return MaterialPageRoute(builder: (_) => const IniciarSessao());
            }

            switch (name) {
              case '/':
                return MaterialPageRoute(
                  builder: (_) => const MyHomePage(title: 'Flappy ISCTE'),
                );
              case '/login':
                return MaterialPageRoute(builder: (_) => const IniciarSessao());
              case '/registo':
                return MaterialPageRoute(builder: (_) => const Registo());
              case '/nova-palavra-passe':
                return MaterialPageRoute(
                    builder: (_) => const NovaPalavraPasse());
              case '/game':
                return MaterialPageRoute(builder: (_) => const GamePage());
              case '/leaderboard':
                return MaterialPageRoute(builder: (_) => const Classificacoes());
              case '/conquistas':
                return MaterialPageRoute(builder: (_) => const Conquistas());
              case '/wallet':
                return MaterialPageRoute(builder: (_) => const Carteira());
              case '/definicoes':
                return MaterialPageRoute(builder: (_) => const Definicoes());
              case '/skins':
                return MaterialPageRoute(builder: (_) => const SeletorSkins());
              case '/sobre':
                return MaterialPageRoute(builder: (_) => const Sobre());
              case '/admin':
                return MaterialPageRoute(builder: (_) => const PainelAdmin());
              case '/admin/users':
                return MaterialPageRoute(builder: (_) => const GestaoUtilizadores());
              case '/admin/game':
                return MaterialPageRoute(builder: (_) => const GestaoJogo());
              default:
                return MaterialPageRoute(
                  builder: (_) => const MyHomePage(title: 'Flappy ISCTE'),
                );
            }
          },
        );
      },
    );
  }
}

/// Ecrã principal / Menu do jogo Flappy ISCTE.
class MyHomePage extends StatefulWidget {
  /// Constrói o menu principal da aplicação.
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  bool _isAdmin = false;
  int _moedas = 0;
  int _recorde = 0;

  @override
  void initState() {
    super.initState();
    _carregarPerfil();
    GestorMissoesDiarias().addListener(_onMissionsChanged);
  }

  @override
  void dispose() {
    GestorMissoesDiarias().removeListener(_onMissionsChanged);
    super.dispose();
  }

  void _onMissionsChanged() {
    _carregarPerfil();
  }

  /// Carrega o perfil do utilizador, moedas e verifica o estado de bloqueio.
  Future<void> _carregarPerfil() async {
    try {
      final perfil = await ServicoPerfil().obterPerfil();

      if (perfil['bloqueado'] == true) {
        await ServicoAutenticacao().logout();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => const IniciarSessao(
                mensagemInicial: 'Esta conta está bloqueada.',
              ),
            ),
            (route) => false,
          );
        }
        return;
      }

      final recordeSupabase = await ServicoPontuacoes().obterMelhorPontuacao();

      if (mounted) {
        setState(() {
          _isAdmin = perfil['is_admin'] == true;
          _moedas = (perfil['moedas'] as int?) ?? 0;
          _recorde = recordeSupabase;
          FlappyGame.somAtivo = (perfil['som_ativo'] as bool?) ?? true;
        });
        GestorConquistas().atualizarProgressoExterno(moedas: _moedas);
      }
    } catch (_) {}
  }

  /// Abre a página do jogo e recarrega o perfil no regresso.
  Future<void> _openGame() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GamePage()),
    );
    _carregarPerfil();
  }

  /// Abre o ecrã de classificação global.
  void _openLeaderboard() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const Classificacoes()),
    );
  }

  /// Abre o ecrã de conquistas e atualiza o estado.
  Future<void> _openConquistas() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const Conquistas()),
    );
    _carregarPerfil();
  }

  /// Abre o seletor de skins de pássaros.
  Future<void> _openSkins() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SeletorSkins()),
    );
    _carregarPerfil();
  }

  /// Abre a folha modal com o resumo da carteira de moedas.
  void _openCarteira() {
    ResumoCarteira.show(
      context,
      initialMoedas: _moedas,
      onMoedasUpdated: (novoSaldo) {
        if (mounted) {
          setState(() {
            _moedas = novoSaldo;
          });
        }
      },
    );
  }

  /// Abre o ecrã de definições e atualiza o estado.
  Future<void> _openDefinicoes() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const Definicoes()),
    );
    _carregarPerfil();
  }

  /// Exibe a folha modal de opções de administração.
  void _openAdmin() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Menu de Administração',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.people_outline,
                    color: isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48)),
                title: const Text('Gestão de Utilizadores & Métricas'),
                subtitle: const Text('Bloquear contas e consultar estatísticas'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GestaoUtilizadores()),
                  );
                },
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.tune_outlined,
                    color: isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48)),
                title: const Text('Administração do Jogo'),
                subtitle: const Text('Moderar pontuações, física e notificações globais'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GestaoJogo()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black26 : const Color(0x0A000000),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 34, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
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
                              size: 28,
                              color: isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Flappy ISCTE',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Melhor Recorde: $_recorde pts',
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: _openCarteira,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark ? Colors.black26 : const Color(0x05000000),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.monetization_on_rounded,
                            color: Colors.amber,
                            size: 22,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$_moedas',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              GestureDetector(
                onTap: _openGame,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE11D48), Color(0xFFFB7185)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x25E11D48),
                        blurRadius: 16,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jogar Agora',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Desafia a gravidade e ganha moedas',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 32,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              ListenableBuilder(
                listenable: GestorMissoesDiarias(),
                builder: (context, _) {
                  final gestor = GestorMissoesDiarias();
                  final completed = gestor.completedCount;
                  final allDone = gestor.allCompleted;

                  return GestureDetector(
                    onTap: () => DesafiosDiarios.show(context),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: allDone
                              ? Colors.green.shade500
                              : (isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB)),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark ? Colors.black26 : const Color(0x05000000),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: allDone
                                  ? (isDark ? Colors.green.shade900.withValues(alpha: 0.3) : Colors.green.shade50)
                                  : (isDark ? const Color(0xFF371B24) : const Color(0xFFFFF1F2)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              allDone ? Icons.check_circle : Icons.task_alt,
                              color: allDone
                                  ? Colors.green.shade500
                                  : (isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48)),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Missões Diárias & Streak',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  allDone
                                      ? 'Todas concluídas! Streak: ${gestor.streakDays} dias'
                                      : '$completed/3 concluídas • Streak de ${gestor.streakDays} dias',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: allDone
                                        ? Colors.green.shade500
                                        : theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  _buildNavCard(
                    icon: Icons.emoji_events_outlined,
                    label: 'Classificação',
                    onTap: _openLeaderboard,
                  ),
                  const SizedBox(width: 12),
                  _buildNavCard(
                    icon: Icons.workspace_premium_outlined,
                    label: 'Conquistas',
                    onTap: _openConquistas,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildNavCard(
                    icon: Icons.checkroom_outlined,
                    label: 'Skins',
                    onTap: _openSkins,
                  ),
                  const SizedBox(width: 12),
                  _buildNavCard(
                    icon: Icons.settings_outlined,
                    label: 'Definições',
                    onTap: _openDefinicoes,
                  ),
                  if (_isAdmin) ...[
                    const SizedBox(width: 12),
                    _buildNavCard(
                      icon: Icons.admin_panel_settings_outlined,
                      label: 'Admin',
                      onTap: _openAdmin,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ecrã da partida do jogo com widgets de sobreposição e estatísticas.
class GamePage extends StatefulWidget {
  /// Constrói o ecrã envolvente do jogo.
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  bool _carregandoConfig = true;
  Future<void>? _saveFuture;
  late final FlappyGame _game;
  int _melhorRecorde = 0;

  @override
  void initState() {
    super.initState();
    _game = FlappyGame(onGameOver: _aoTerminarJogo);
    _carregandoConfiguracoesJogo();
  }

  @override
  void dispose() {
    _game.pararMusicaFundo();
    super.dispose();
  }

  /// Alterna a preferência de áudio e atualiza o perfil.
  Future<void> _alternarSom() async {
    final novoValor = !FlappyGame.somAtivo;
    setState(() {
      FlappyGame.somAtivo = novoValor;
    });
    try {
      await ServicoPerfil().atualizarSom(novoValor);
    } catch (_) {}
  }

  /// Carrega recordes e definições de física remota.
  Future<void> _carregandoConfiguracoesJogo() async {
    try {
      _melhorRecorde = await ServicoPontuacoes().obterMelhorPontuacao();
    } catch (_) {}

    try {
      final perfil = await ServicoPerfil().obterPerfil();
      FlappyGame.somAtivo = (perfil['som_ativo'] as bool?) ?? true;

      final config = await ServicoPontuacoes().obterConfiguracaoJogo();
      final boost = (config['boost_moedas'] as num?)?.toInt();
      final vidas = (config['vidas_extra'] as num?)?.toInt();
      final grav = (config['gravidade'] as num?)?.toDouble();

      if (boost != null && boost >= 1 && boost <= 4) {
        FlappyGame.boostMoedas = boost;
      } else {
        FlappyGame.boostMoedas = 1;
      }

      if (vidas != null && vidas >= 0) {
        FlappyGame.maxVidasExtra = vidas;
      } else {
        FlappyGame.maxVidasExtra = 0;
      }

      if (grav != null && grav > 0) {
        Passaro.gravity = grav;
      } else {
        Passaro.gravity = 1200.0;
      }
    } catch (_) {
      FlappyGame.boostMoedas = 1;
      FlappyGame.maxVidasExtra = 0;
      Passaro.gravity = 1200.0;
    } finally {
      if (mounted) {
        setState(() {
          _carregandoConfig = false;
        });
      }
    }
  }

  /// Trata a conclusão de uma partida e inicia a gravação do resultado.
  void _aoTerminarJogo(int score, int coins) {
    setState(() {
      _saveFuture = _guardarResultadoPartida(score, coins);
    });
  }

  /// Regista a pontuação obtida e adiciona moedas ganhas.
  Future<void> _guardarResultadoPartida(int score, int coins) async {
    if (score > 0) {
      try {
        await ServicoPontuacoes().guardarPontuacao(score);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível guardar a pontuação.'),
            ),
          );
        }
      }
    }

    if (coins > 0) {
      try {
        await ServicoPerfil().adicionarMoedas(coins);
      } catch (e) {
        debugPrint('ERRO SUPABASE MOEDAS: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível guardar as moedas apanhadas.'),
            ),
          );
        }
      }
    }
  }

  /// Garante a gravação dos dados e regressa ao menu principal.
  Future<void> _voltarParaMenu() async {
    _game.pararMusicaFundo();
    if (_saveFuture != null) {
      await _saveFuture;
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_carregandoConfig) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _voltarParaMenu();
      },
      child: Scaffold(
        body: Stack(
          children: [
            GameWidget(game: _game),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 14, left: 16, right: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 26),
                          onPressed: _voltarParaMenu,
                          tooltip: 'Voltar',
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<int>(
                          valueListenable: _game.livesNotifier,
                          builder: (context, vidas, _) {
                            return ValueListenableBuilder<double>(
                              valueListenable: _game.shieldNotifier,
                              builder: (context, invencivel, _) {
                                if (vidas <= 0 && invencivel <= 0) {
                                  return const SizedBox.shrink();
                                }
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.favorite, color: Colors.redAccent, size: 18),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$vidas',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (invencivel > 0) ...[
                                        const SizedBox(width: 6),
                                        const Icon(Icons.shield, color: Colors.amber, size: 16),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<int>(
                          valueListenable: _game.coinsNotifier,
                          builder: (context, moedasPartida, _) {
                            if (moedasPartida <= 0) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$moedasPartida',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            FlappyGame.somAtivo ? Icons.volume_up : Icons.volume_off,
                            color: Colors.white,
                            size: 24,
                          ),
                          onPressed: _alternarSom,
                          tooltip: 'Som',
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.pause_circle_outline, color: Colors.white, size: 28),
                          onPressed: () => _game.alternarPausa(),
                          tooltip: 'Pausar',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ValueListenableBuilder<int>(
              valueListenable: _game.scoreNotifier,
              builder: (context, score, _) {
                return Positioned(
                  top: 70,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                      '$score',
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            offset: Offset(0, 3),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _game.isPausedNotifier,
              builder: (context, isPaused, _) {
                if (!isPaused) return const SizedBox.shrink();
                return Container(
                  color: Colors.black.withValues(alpha: 0.65),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 32),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Jogo Em Pausa',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _game.retomarJogoComContagem(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFE11D48),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Retomar'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                _game.retomarJogo();
                                _game.reset();
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Theme.of(context).colorScheme.onSurface,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reiniciar'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              onPressed: () {
                                _game.retomarJogo();
                                Navigator.of(context).pop();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                              icon: const Icon(Icons.exit_to_app_rounded),
                              label: const Text('Sair para o Menu'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // Overlay de Contagem Decrescente ao Retomar
            ValueListenableBuilder<int>(
              valueListenable: _game.countdownNotifier,
              builder: (context, count, _) {
                if (count <= 0) return const SizedBox.shrink();
                return Container(
                  color: Colors.black.withValues(alpha: 0.6),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 72,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                offset: Offset(0, 4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Prepara-te...',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Overlay de Fim de Jogo (Game Over)
            ValueListenableBuilder<bool>(
              valueListenable: _game.gameOverNotifier,
              builder: (context, isGameOver, _) {
                if (!isGameOver) return const SizedBox.shrink();
                final theme = Theme.of(context);
                final isDark = theme.brightness == Brightness.dark;

                return Container(
                  color: Colors.black.withValues(alpha: 0.8),
                  child: Center(
                    child: SingleChildScrollView(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 28),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark ? const Color(0xFF9F1239) : const Color(0xFFFDA4AF),
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x40000000),
                              blurRadius: 16,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF371B24) : const Color(0xFFFFF1F2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.emoji_events_rounded,
                                size: 48,
                                color: Color(0xFFE11D48),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'FIM DE JOGO',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _game.level.name,
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Painel com Estatísticas da Partida
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF8F9FA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.star, color: Colors.amber, size: 20),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Pontuação:',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${_game.score} pts',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.workspace_premium, color: Color(0xFFE11D48), size: 20),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Melhor Recorde:',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${max(_melhorRecorde, _game.score)} pts',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.monetization_on, color: Colors.amber, size: 20),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Moedas Apanhadas:',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '+${_game.coins}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.amber,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Botões de Ação
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () {
                                  _game.reset();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFE11D48),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.replay_rounded, size: 22),
                                label: const Text(
                                  'Jogar Novamente',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _voltarParaMenu,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  side: BorderSide(
                                    color: isDark ? Colors.grey.shade700 : const Color(0xFFE5E7EB),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.home_rounded, size: 20),
                                label: Text(
                                  'Voltar ao Menu',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
