import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'componentes/bird.dart';
import 'jogo.dart';
import 'screens/admin.dart';
import 'screens/admin_game.dart';
import 'screens/admin_users.dart';
import 'screens/dailys_bottom_sheet.dart';
import 'screens/definicoes.dart';
import 'screens/leaderboard.dart';
import 'screens/login.dart';
import 'screens/nova_palavra_passe.dart';
import 'screens/registo.dart';
import 'screens/sobre.dart';
import 'screens/wallet_bottom_sheet.dart';
import 'screens/wallet_screen.dart';
import 'services/auth_service.dart';
import 'services/daily_mission_manager.dart';
import 'services/notification_service.dart';
import 'services/perfil_service.dart';
import 'services/score_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );
  await NotificationService().init();
  await DailyMissionManager().init();
  NotificationService().setupRealtimeGlobalNotifications();
  NotificationService().checkRecentGlobalNotifications();

  NotificationService.onNotificationTapped = (payload) {
    if (navigatorKey.currentContext != null) {
      DailysBottomSheet.show(navigatorKey.currentContext!);
    }
  };

  runApp(const MyApp());
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatefulWidget {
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
        // Pequeno atraso para garantir que a UI original (Login) terminou o build
        Future.delayed(const Duration(milliseconds: 200), () {
          if (navigatorKey.currentState?.mounted ?? false) {
            navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const NovaPalavraPasseScreen()),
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
      NotificationService().checkRecentGlobalNotifications();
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

    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Flappy Game',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      initialRoute: session == null ? '/login' : '/',
      onGenerateRoute: (settings) {
        final currentSession = Supabase.instance.client.auth.currentSession;
        final name = settings.name;

        // Guard: Proteger rotas autenticadas
        if (currentSession == null &&
            name != '/login' &&
            name != '/registo' &&
            name != '/nova-palavra-passe') {
          return MaterialPageRoute(builder: (_) => const LoginScreen());
        }

        switch (name) {
          case '/':
            return MaterialPageRoute(
              builder: (_) => const MyHomePage(title: 'Flappy Game'),
            );
          case '/login':
            return MaterialPageRoute(builder: (_) => const LoginScreen());
          case '/registo':
            return MaterialPageRoute(builder: (_) => const RegistoScreen());
          case '/nova-palavra-passe':
            return MaterialPageRoute(
                builder: (_) => const NovaPalavraPasseScreen());
          case '/game':
            return MaterialPageRoute(builder: (_) => const GamePage());
          case '/leaderboard':
            return MaterialPageRoute(builder: (_) => const LeaderboardPage());
          case '/wallet':
            return MaterialPageRoute(builder: (_) => const WalletScreen());
          case '/definicoes':
            return MaterialPageRoute(builder: (_) => const DefinicoesPage());
          case '/sobre':
            return MaterialPageRoute(builder: (_) => const SobrePage());
          case '/admin':
            return MaterialPageRoute(builder: (_) => const AdminPage());
          case '/admin/users':
            return MaterialPageRoute(builder: (_) => const AdminUsersPage());
          case '/admin/game':
            return MaterialPageRoute(builder: (_) => const AdminGamePage());
          default:
            return MaterialPageRoute(
              builder: (_) => const MyHomePage(title: 'Flappy Game'),
            );
        }
      },
    );
  }
}

class MyHomePage extends StatefulWidget {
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
    DailyMissionManager().addListener(_onMissionsChanged);
  }

  @override
  void dispose() {
    DailyMissionManager().removeListener(_onMissionsChanged);
    super.dispose();
  }

  void _onMissionsChanged() {
    _carregarPerfil();
  }

  Future<void> _carregarPerfil() async {
    try {
      final perfil = await PerfilService().obterPerfil();

      if (perfil['bloqueado'] == true) {
        await AuthService().logout();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => const LoginScreen(
                mensagemInicial: 'Esta conta está bloqueada.',
              ),
            ),
            (route) => false,
          );
        }
        return;
      }

      final recordeSupabase = await ScoreService().obterMelhorPontuacao();

      if (mounted) {
        setState(() {
          _isAdmin = perfil['is_admin'] == true;
          _moedas = (perfil['moedas'] as int?) ?? 0;
          _recorde = recordeSupabase;
          FlappyGame.somAtivo = (perfil['som_ativo'] as bool?) ?? true;
        });
      }
    } catch (_) {}
  }

  Future<void> _openGame() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GamePage()),
    );
    _carregarPerfil();
  }

  void _openLeaderboard() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LeaderboardPage()),
    );
  }

  void _openCarteira() {
    WalletBottomSheet.show(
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

  Future<void> _openDefinicoes() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DefinicoesPage()),
    );
    _carregarPerfil();
  }

  void _openAdmin() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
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
              const Text(
                'Menu de Administração',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1D29),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.people_outline, color: Color(0xFFE11D48)),
                title: const Text('Gestão de Utilizadores & Métricas'),
                subtitle: const Text('Bloquear contas e consultar estatísticas'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdminUsersPage()),
                  );
                },
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune_outlined, color: Color(0xFFE11D48)),
                title: const Text('Administração do Jogo'),
                subtitle: const Text('Moderar pontuações, física e notificações globais'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdminGamePage()),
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
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB), width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 34, color: const Color(0xFF6C757D)),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1A1D29),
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
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              // Topo: Dailys Badge (Esquerda) + Recorde / Admin (Direita)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: ListenableBuilder(
                  listenable: DailyMissionManager(),
                  builder: (context, _) {
                    final manager = DailyMissionManager();
                    final completed = manager.completedCount;
                    final streak = manager.streakDays;
                    final mult = manager.streakMultiplier;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Dailys Pill (Esquerda)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: GestureDetector(
                              onTap: () => DailysBottomSheet.show(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFDA4AF),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.task_alt_outlined,
                                      size: 18,
                                      color: Color(0xFFE11D48),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Dailys: $completed/3 • $streak Dias (x${mult.toStringAsFixed(1)})',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFE11D48),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Admin Icon + Badge de Recorde (Direita)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isAdmin) ...[
                                  IconButton(
                                    icon: const Icon(
                                      Icons.admin_panel_settings_outlined,
                                      color: Color(0xFF6C757D),
                                    ),
                                    onPressed: _openAdmin,
                                    tooltip: 'Administracao',
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF1F2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFFDA4AF),
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.emoji_events_outlined,
                                        size: 18,
                                        color: Color(0xFF6C757D),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Recorde: $_recorde',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF1A1D29),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const Spacer(),

              // B. Bloco Central (Título + Botão Principal)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Flappy ISCTE',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: Color(0xFF1A1D29),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _openGame,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(195, 54),
                      backgroundColor: const Color(0xFFE11D48),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 26,
                          color: Colors.white,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'JOGAR',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // C. Faixa Inferior (3 Cartões de Navegação)
              Padding(
                padding: const EdgeInsets.only(bottom: 24.0),
                child: Row(
                  children: [
                    _buildNavCard(
                      icon: Icons.leaderboard_outlined,
                      label: 'Classificação',
                      onTap: _openLeaderboard,
                    ),
                    const SizedBox(width: 10),
                    _buildNavCard(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Carteira',
                      onTap: _openCarteira,
                    ),
                    const SizedBox(width: 10),
                    _buildNavCard(
                      icon: Icons.settings_outlined,
                      label: 'Definições',
                      onTap: _openDefinicoes,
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

/// Full-screen game with a back button on top.
class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  bool _carregandoConfig = true;
  Future<void>? _saveFuture;
  late final FlappyGame _game;

  int _countdown = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _game = FlappyGame(onGameOver: _aoTerminarJogo);
    _carregarConfiguracoesJogo();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _game.pararMusicaFundo();
    super.dispose();
  }

  void _pausarJogo() {
    _countdownTimer?.cancel();
    setState(() {
      _countdown = 0;
    });
    _game.pausarJogo();
  }

  void _iniciarContagemEContinuar() {
    _game.isPausedNotifier.value = false;
    _countdownTimer?.cancel();
    setState(() {
      _countdown = 3;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_countdown > 1) {
          _countdown--;
        } else {
          _countdown = 0;
          timer.cancel();
          _game.retomarJogo();
        }
      });
    });
  }

  Future<void> _alternarSom() async {
    final novoValor = !FlappyGame.somAtivo;
    setState(() {
      FlappyGame.somAtivo = novoValor;
    });
    try {
      await PerfilService().atualizarSom(novoValor);
    } catch (_) {}
  }

  Future<void> _carregarConfiguracoesJogo() async {
    try {
      final perfil = await PerfilService().obterPerfil();
      FlappyGame.somAtivo = (perfil['som_ativo'] as bool?) ?? true;
    } catch (_) {}

    try {
      final config = await ScoreService().obterConfiguracaoJogo();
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
        Bird.gravity = grav;
      } else {
        Bird.gravity = 1200.0;
      }
    } catch (_) {
      // Usa os valores padrão em caso de falha na leitura ou rede indisponível
      FlappyGame.boostMoedas = 1;
      FlappyGame.maxVidasExtra = 0;
      Bird.gravity = 1200.0;
    } finally {
      if (mounted) {
        setState(() {
          _carregandoConfig = false;
        });
      }
    }
  }

  void _aoTerminarJogo(int score, int coins) {
    setState(() {
      _saveFuture = _guardarResultadoPartida(score, coins);
    });
  }

  Future<void> _guardarResultadoPartida(int score, int coins) async {
    if (score > 0) {
      try {
        await ScoreService().guardarPontuacao(score);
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
        await PerfilService().adicionarMoedas(coins);
      } catch (e) {
        print('ERRO SUPABASE MOEDAS: $e');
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

    return PopScope( // UI do Jogo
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
                                      const Icon(Icons.favorite, color: Colors.redAccent, size: 18), // coração
                                      const SizedBox(width: 4),
                                      Text(
                                        '$vidas',
                                        style: const TextStyle( // número de vidas restantes
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      if (invencivel > 0) ...[ // se levar dano o pássaro fica invencível, e aparece o tempo de invencibilidade
                                        const SizedBox(width: 8),
                                        const Icon(Icons.security, color: Colors.lightBlueAccent, size: 18),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${invencivel.toStringAsFixed(1)}s',
                                          style: const TextStyle(
                                            color: Colors.lightBlueAccent,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container( // SCOREBOARD DO JOGO, Pontos e Moedas
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star, color: Colors.amber, size: 20), // icon pontos
                              const SizedBox(width: 6),
                              ValueListenableBuilder<int>(
                                valueListenable: _game.scoreNotifier,
                                builder: (context, score, _) {
                                  return Text(
                                    '$score pts',
                                    style: const TextStyle( // pontos
                                      color: Colors.amber,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 12),
                              const Icon(Icons.monetization_on, color: Colors.amber, size: 20), // icon moedas
                              const SizedBox(width: 6),
                              ValueListenableBuilder<int>(
                                valueListenable: _game.coinsNotifier,
                                builder: (context, coins, _) {
                                  return Text( // moedas
                                    '$coins',
                                    style: const TextStyle(
                                      color: Colors.amber,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<bool>(
                          valueListenable: _game.isPausedNotifier,
                          builder: (context, isPaused, _) {
                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                icon: Icon(
                                  isPaused
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                onPressed: isPaused
                                    ? _iniciarContagemEContinuar
                                    : _pausarJogo,
                                tooltip: isPaused ? 'Continuar' : 'Pausar',
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Overlay de Pausa
            ValueListenableBuilder<bool>(
              valueListenable: _game.isPausedNotifier,
              builder: (context, isPaused, _) {
                if (!isPaused) return const SizedBox.shrink();
                return Container(
                  color: Colors.black.withValues(alpha: 0.75),
                  child: Center(
                    child: Container(
                      width: 300,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 16,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.pause_circle_filled_rounded,
                            size: 56,
                            color: Color(0xFFE11D48),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Jogo Pausado',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1D29),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Continuar (com contagem decrescente de 3 segundos)
                          FilledButton.icon(
                            onPressed: _iniciarContagemEContinuar,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              backgroundColor: const Color(0xFFE11D48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 22),
                            label: const Text(
                              'Continuar',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Alternar som
                          OutlinedButton.icon(
                            onPressed: _alternarSom,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: Icon(
                              FlappyGame.somAtivo
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              size: 20,
                            ),
                            label: Text(
                              FlappyGame.somAtivo
                                  ? 'Som: Ativado'
                                  : 'Som: Desativado',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Sair do jogo
                          OutlinedButton.icon(
                            onPressed: () {
                              _countdownTimer?.cancel();
                              _game.retomarJogo();
                              _voltarParaMenu();
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.exit_to_app_rounded, size: 20),
                            label: const Text(
                              'Sair do Jogo',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // Overlay de Contagem Decrescente (3... 2... 1...) ao Retomar
            if (_countdown > 0)
              Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: Center(
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE11D48),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 16,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '$_countdown',
                        style: const TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
