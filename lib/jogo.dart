import 'dart:async' as async;
import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'componentes/coracao.dart';
import 'componentes/moeda.dart';
import 'componentes/passaro.dart';
import 'componentes/tubo.dart';
import 'servicos/gestor_conquistas.dart';
import 'servicos/gestor_missoes_diarias.dart';

/// Motor de jogo principal baseado em Flame para controlo de física, níveis e colisões.

/// Definição de parâmetros de dificuldade e visuais de um nível.
class LevelConfig {
  const LevelConfig({
    required this.name,
    required this.minScore,
    required this.pipeSpeed,
    required this.gapHeight,
    required this.background,
  });

  final String name;
  final int minScore; // score needed to enter this level
  final double pipeSpeed; // px / second
  final double gapHeight; // px between top and bottom Tubo
  final Color background;
}

/// Gerencia a cena principal do jogo, spawn de tubos, colisões e ciclo de vida Flame.
class FlappyGame extends FlameGame with TapCallbacks, HasCollisionDetection {
  /// Cria uma nova instância do jogo com callbacks de terminação e alteração de estado.
  FlappyGame({this.onGameOver, this.onStateChanged});

  final void Function(int score, int coins)? onGameOver;
  final void Function(int score, int coins, int vidas, double invencivel)?
      onStateChanged;

  /// Configurações remotas/globais do jogo
  static int boostMoedas = 1;
  static int maxVidasExtra = 0;
  static bool somAtivo = true;

  static const double pipeSpacing = 320.0;
  static const double pipeWidth = 60.0;
  static const double gapHeight = 160.0;
  static const double pipeSpeed = 200.0;

  static const List<LevelConfig> levels = [
    LevelConfig(
      name: 'Nível 1 • Manhã Calma',
      minScore: 0,
      pipeSpeed: 200.0,
      gapHeight: 400.0,
      background: Color(0xFF4EC0CA),
    ),
    LevelConfig(
      name: 'Nível 2 • Pôr do Sol',
      minScore: 15,
      pipeSpeed: 230.0,
      gapHeight: 300.0,
      background: Color(0xFFE27B58),
    ),
    LevelConfig(
      name: 'Nível 3 • Crepúsculo',
      minScore: 35,
      pipeSpeed: 260.0,
      gapHeight: 200.0,
      background: Color(0xFF6B4226),
    ),
    LevelConfig(
      name: 'Nível 4 • Noite Estrelada',
      minScore: 60,
      pipeSpeed: 290.0,
      gapHeight: 160.0,
      background: Color(0xFF1A1D29),
    ),
    LevelConfig(
      name: 'Nível 5 • Modo Inferno',
      minScore: 90,
      pipeSpeed: 330.0,
      gapHeight: 140.0,
      background: Color(0xFF881337),
    ),
  ];

  int levelIndex = 0;
  int vidasRestantes = 0;
  double tempoInvencivel = 0;

  bool get isInvencivel => tempoInvencivel > 0;
  bool started = false;
  bool isGameOver = false;
  double _bannerTimeLeft = 0;

  // Current sky color, eased towards the level's color every frame.
  Color _bgColor = levels.first.background;
  final Paint _bgPaint = Paint();

  LevelConfig get level => levels[levelIndex];

  // backgroundColor() is only re-read when the GameWidget rebuilds (e.g. on
  // game over), so the sky is painted manually in render() instead.
  @override
  Color backgroundColor() => const Color(0x00000000);

  /// Renderiza o fundo com transição suave de cor entre níveis.
  @override
  void render(Canvas canvas) {
    _bgPaint.color = _bgColor;
    canvas.drawRect(size.toRect(), _bgPaint);
    super.render(canvas);
  }

  final scoreNotifier = ValueNotifier<int>(0);
  final coinsNotifier = ValueNotifier<int>(0);
  final livesNotifier = ValueNotifier<int>(0);
  final shieldNotifier = ValueNotifier<double>(0.0);
  final isPausedNotifier = ValueNotifier<bool>(false);
  final gameOverNotifier = ValueNotifier<bool>(false);
  final countdownNotifier = ValueNotifier<int>(0);
  async.Timer? _countdownTimer;

  // GESTÃO DE PAUSA E CONTAGEM DECRESCENTE

  /// Pausa o motor de jogo e o gerador de obstáculos.
  void pausarJogo() {
    if (isGameOver || !started) return;
    _countdownTimer?.cancel();
    countdownNotifier.value = 0;
    pauseEngine();
    spawner.timer.stop();
    pausarMusicaFundo();
    isPausedNotifier.value = true;
  }

  /// Inicia a contagem decrescente antes de retomar a física do jogo.
  void retomarJogoComContagem() {
    isPausedNotifier.value = false;
    pauseEngine();
    spawner.timer.stop();
    pararMusicaFundo();

    int currentCount = 3;
    countdownNotifier.value = currentCount;

    _countdownTimer?.cancel();
    _countdownTimer = async.Timer.periodic(const Duration(seconds: 1), (timer) {
      currentCount--;
      if (currentCount > 0) {
        countdownNotifier.value = currentCount;
      } else {
        timer.cancel();
        countdownNotifier.value = 0;
        resumeEngine();
        if (started && !isGameOver) {
          spawner.timer.start();
          retomarMusicaFundo();
        }
      }
    });
  }

  /// Retoma imediatamente o motor de jogo e os temporizadores.
  void retomarJogo() {
    _countdownTimer?.cancel();
    countdownNotifier.value = 0;
    resumeEngine();
    if (started && !isGameOver) {
      spawner.timer.start();
      retomarMusicaFundo();
    }
    isPausedNotifier.value = false;
  }

  /// Comuta o estado de pausa do jogo.
  void alternarPausa() {
    if (isGameOver) return;
    if (isPausedNotifier.value) {
      retomarJogo();
    } else {
      pausarJogo();
    }
  }

  /// Reinicia a partida e os componentes em cena.
  void reset() {
    _reset();
  }

  void _notifyState() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scoreNotifier.value = score;
        coinsNotifier.value = coins;
        livesNotifier.value = vidasRestantes;
        shieldNotifier.value = tempoInvencivel;
      });
    } else {
      scoreNotifier.value = score;
      coinsNotifier.value = coins;
      livesNotifier.value = vidasRestantes;
      shieldNotifier.value = tempoInvencivel;
    }
    onStateChanged?.call(score, coins, vidasRestantes, tempoInvencivel);
  }

  /// Carrega os recursos de áudio, cria o pássaro e inicializa os temporizadores.
  @override
  Future<void> onLoad() async {
    try {
      await FlameAudio.audioCache.loadAll(['Moeda.mp3', 'Fly.mp3']);
    } catch (_) {}

    passaro = Passaro();

    messageText = TextComponent(
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y * 0.35),
      priority: 10,
      textRenderer: TextPaint(
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );

    spawner = TimerComponent(
      period: pipeSpacing / levels.first.pipeSpeed,
      repeat: true,
      autoStart: false,
      onTick: _spawnPipes,
    );

    await addAll([passaro, messageText, spawner]);
    _reset();
  }

  /// Aplica a velocidade e espaçamento de obstáculos correspondente ao nível.
  void _applyLevel(int index) {
    levelIndex = index;
    spawner.timer.limit = pipeSpacing / level.pipeSpeed;
  }

  void _reset() {
    _countdownTimer?.cancel();
    countdownNotifier.value = 0;
    isPausedNotifier.value = false;
    gameOverNotifier.value = false;
    if (paused) resumeEngine();
    children.whereType<Tubo>().toList().forEach((p) => p.removeFromParent());
    children.whereType<Moeda>().toList().forEach((c) => c.removeFromParent());
    children.whereType<Coracao>().toList().forEach((c) => c.removeFromParent());
    passaro.reset(Vector2(size.x * 0.25, size.y / 2));
    score = 0;
    coins = 0;
    vidasRestantes = maxVidasExtra;
    tempoInvencivel = 0;
    _notifyState();
    started = false;
    isGameOver = false;
    _bannerTimeLeft = 0;
    spawner.timer.stop();
    pararMusicaFundo();
    _applyLevel(0);
    _bgColor = level.background;
    messageText.text = 'Tap to start';
  }

  // GERAÇÃO DE OBSTÁCULOS E PONTUAÇÃO

  /// Gera o par de tubos (superior e inferior) e um item coletável no espaço intermédio.
  void _spawnPipes() {
    const margin = 80.0;
    final maxTop = max(0.0, size.y - margin * 2 - gapHeight);
    final topHeight = margin + _rng.nextDouble() * maxTop;
    final bottomY = topHeight + gapHeight;
    final gapCenterY = topHeight + (gapHeight / 2);
    final coinX = size.x + (pipeWidth / 2);

    final PositionComponent item = (_rng.nextDouble() < 0.05)
        ? Coracao(position: Vector2(coinX, gapCenterY))
        : Moeda(position: Vector2(coinX, gapCenterY));

    addAll([
      Tubo(
        position: Vector2(size.x, 0),
        size: Vector2(pipeWidth, topHeight),
        isScorer: true,
      ),
      Tubo(
        position: Vector2(size.x, bottomY),
        size: Vector2(pipeWidth, size.y - bottomY),
      ),
      item,
    ]);
  }

  /// Incremente a pontuação do jogador e verifica a subida de nível.
  void addPoint() {
    score++;
    _notifyState();
    GestorMissoesDiarias().onPipePassed(score);
    _checkLevelUp();
  }

  /// Transita de nível caso a pontuação alcance o patamar exigido.
  void _checkLevelUp() {
    var target = levelIndex;
    while (target + 1 < levels.length &&
        score >= levels[target + 1].minScore) {
      target++;
    }
    if (target != levelIndex) {
      _applyLevel(target);
      messageText.text = level.name;
      _bannerTimeLeft = 1.5;
    }
  }

  // FÍSICA, DANO E RECOLHAS

  /// Processa a recolha de moedas aplicando o boost sorteado.
  void collectCoin() {
    final boost = boostMoedas.clamp(1, 4);
    final obtidas = _rng.nextInt(boost) + 1;
    coins += obtidas;
    _notifyState();
    GestorMissoesDiarias().onCoinCollected(coins);
    tocarSomMoeda();
  }

  /// Adiciona uma vida extra ao jogador.
  void coletarCoracao() {
    vidasRestantes++;
    _bannerTimeLeft = 1.0;
    messageText.text = '+1 Vida!';
    _notifyState();
    tocarSomVidaExtra();
    GestorConquistas().registarCoracaoApanhado(vidasRestantes);
  }

  /// Processa a perda de vida ou aciona a derrota ao sofrer dano.
  void receberDano() {
    if (isGameOver || isInvencivel) return;

    if (vidasRestantes > 0) {
      vidasRestantes--;
      tempoInvencivel = 2.0;
      passaro.velocity = 0;
      tocarSomDano();
      _notifyState();
    } else {
      endGame();
    }
  }

  // REPRODUÇÃO DE ÁUDIO

  /// Reproduz o efeito sonoro ao recolher uma moeda.
  void tocarSomMoeda() {
    if (!somAtivo) return;
    try {
      FlameAudio.play('Moeda.mp3');
    } catch (_) {}
  }

  /// Reproduz o efeito sonoro ao apanhar um coração.
  void tocarSomVidaExtra() {
    if (!somAtivo) return;
    try {
      FlameAudio.play('Moeda.mp3');
    } catch (_) {}
  }

  /// Reproduz o efeito sonoro de colisão ou dano.
  void tocarSomDano() {
    if (!somAtivo) return;
    try {
      FlameAudio.play('Fly.mp3');
    } catch (_) {}
  }

  /// Inicia a reprodução em loop da música de fundo.
  void iniciarMusicaFundo() {
    if (!somAtivo) return;
    try {
      FlameAudio.bgm.play('musica.mp3', volume: 0.25);
    } catch (_) {
      try {
        FlameAudio.bgm.play('Fly.mp3', volume: 0.2);
      } catch (_) {}
    }
  }

  /// Pausa a reprodução da música de fundo.
  void pausarMusicaFundo() {
    try {
      FlameAudio.bgm.pause();
    } catch (_) {}
  }

  /// Retoma a música de fundo caso o som esteja ativo.
  void retomarMusicaFundo() {
    if (!somAtivo) return;
    try {
      FlameAudio.bgm.resume();
    } catch (_) {
      iniciarMusicaFundo();
    }
  }

  /// Interrompe a reprodução da música de fundo.
  void pararMusicaFundo() {
    try {
      FlameAudio.bgm.stop();
    } catch (_) {}
  }

  void _atualizarLivesText() {
    _notifyState();
  }

  /// Finaliza a partida e notifica os gestores de missões e conquistas.
  void endGame() {
    if (isGameOver) return;
    isGameOver = true;
    gameOverNotifier.value = true;
    _bannerTimeLeft = 0;
    spawner.timer.stop();
    pararMusicaFundo();
    messageText.text = '';
    GestorMissoesDiarias().onGameOver(score, coins, Duration.zero);
    GestorConquistas().registarFimDePartida(
      score: score,
      nivel: levelIndex + 1,
      canosPassados: score,
    );
    onGameOver?.call(score, coins);
  }

  /// Atualiza a cor de fundo, temporizador de invencibilidade e animações.
  @override
  void update(double dt) {
    super.update(dt);
    _bgColor = Color.lerp(_bgColor, level.background, min(1.0, dt * 3))!;
    if (_bannerTimeLeft > 0) {
      _bannerTimeLeft -= dt;
      if (_bannerTimeLeft <= 0 && !isGameOver) {
        messageText.text = '';
      }
    }

    if (tempoInvencivel > 0) {
      tempoInvencivel -= dt;
      if (tempoInvencivel < 0) tempoInvencivel = 0;
      _atualizarLivesText();
    }
  }

  /// Processa o toque no ecrã para iniciar a partida ou fazer o pássaro saltar.
  @override
  void onTapDown(TapDownEvent event) {
    if (isPausedNotifier.value) return;
    if (isGameOver) {
      _reset();
      return;
    }
    if (!started) {
      started = true;
      messageText.text = '';
      spawner.timer.start();
      _spawnPipes();
      iniciarMusicaFundo();
      GestorMissoesDiarias().onGameStarted();
    }
    passaro.flap();
  }

  int score = 0;
  int coins = 0;
  late final Passaro passaro;
  late final TextComponent messageText;
  late final TimerComponent spawner;
  final Random _rng = Random();
}
