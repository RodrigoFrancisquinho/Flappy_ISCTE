import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'componentes/bird.dart';
import 'componentes/coin.dart';
import 'componentes/pipe.dart';
import 'services/daily_mission_manager.dart';

/// Difficulty settings for one level.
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
  final double gapHeight; // px between top and bottom pipe
  final Color background;
}

/// The game: owns state, spawns pipes, handles taps.
class FlappyGame extends FlameGame with TapCallbacks, HasCollisionDetection {
  FlappyGame({this.onGameOver, this.onStateChanged});

  final void Function(int score, int coins)? onGameOver;
  final void Function(int score, int coins, int vidas, double invencivel)?
      onStateChanged;

  /// Configurações remotas/globais do jogo
  static int boostMoedas = 1; // 1 a 4
  static int maxVidasExtra = 0; // 0 = sem vidas extra
  static bool somAtivo = true; // Define se os efeitos sonoros estão ativos

  /// Levels get faster and tighter. The last one is endless.
  static const List<LevelConfig> levels = [
    LevelConfig(
      name: 'Level 1',
      minScore: 0,
      pipeSpeed: 160,
      gapHeight: 300,
      background: Color(0xFF70C5CE), // day
    ),
    LevelConfig(
      name: 'Level 2',
      minScore: 15,
      pipeSpeed: 190,
      gapHeight: 270,
      background: Color(0xFFF4A261), // sunset
    ),
    LevelConfig(
      name: 'Level 3',
      minScore: 45,
      pipeSpeed: 220,
      gapHeight: 240,
      background: Color(0xFF3D348B), // dusk
    ),
    LevelConfig(
      name: 'Level 4',
      minScore: 75,
      pipeSpeed: 250,
      gapHeight: 220,
      background: Color(0xFF14213D), // night
    ),
    LevelConfig(
      name: 'Level 5',
      minScore: 120,
      pipeSpeed: 280,
      gapHeight: 200,
      background: Color(0xFF6B0F1A), // hell mode
    ),
  ];

  // Kept static because the Pipe component reads FlappyGame.pipeSpeed.
  static double pipeSpeed = 160;
  static const double pipeWidth = 70;
  static double gapHeight = 300;

  /// Horizontal distance between pipe pairs stays constant (in px), so the
  /// spawn period shrinks as the pipes get faster.
  static const double pipeSpacing = 272;

  late final Bird bird;
  late final TextComponent messageText;
  late final TimerComponent spawner;

  final _rng = Random();
  int score = 0;
  int coins = 0;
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

  void pausarJogo() {
    if (isGameOver || !started) return;
    pauseEngine();
    spawner.timer.stop();
    pararMusicaFundo();
    isPausedNotifier.value = true;
  }

  void retomarJogo() {
    resumeEngine();
    if (started && !isGameOver) {
      spawner.timer.start();
      iniciarMusicaFundo();
    }
    isPausedNotifier.value = false;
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

  @override
  Future<void> onLoad() async {
    try {
      await FlameAudio.audioCache.loadAll(['Coin.mp3', 'Fly.mp3']);
    } catch (_) {}

    bird = Bird();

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

    await addAll([bird, messageText, spawner]);
    _reset();
  }

  /// Applies a level's speed / gap / spawn rate.
  void _applyLevel(int index) {
    levelIndex = index;
    pipeSpeed = level.pipeSpeed;
    gapHeight = level.gapHeight;
    // Timer.limit is mutable; the new period applies from the next cycle.
    spawner.timer.limit = pipeSpacing / pipeSpeed;
  }

  void _reset() {
    isPausedNotifier.value = false;
    if (paused) resumeEngine();
    children.whereType<Pipe>().toList().forEach((p) => p.removeFromParent());
    children.whereType<Coin>().toList().forEach((c) => c.removeFromParent());
    bird.reset(Vector2(size.x * 0.25, size.y / 2));
    score = 0;
    coins = 0;
    vidasRestantes = maxVidasExtra;
    tempoInvencivel = 0;
    _notifyState();
    started = false;
    isGameOver = false;
    _bannerTimeLeft = 0;
    spawner.timer.stop();
    _applyLevel(0);
    _bgColor = level.background;
    messageText.text = 'Tap to start';
  }

  void _spawnPipes() {
    const margin = 80.0;
    final maxTop = max(0.0, size.y - margin * 2 - gapHeight);
    final topHeight = margin + _rng.nextDouble() * maxTop;
    final bottomY = topHeight + gapHeight;
    final gapCenterY = topHeight + (gapHeight / 2);
    final coinX = size.x + (pipeWidth / 2);

    addAll([
      Pipe(
        position: Vector2(size.x, 0),
        size: Vector2(pipeWidth, topHeight),
        isScorer: true, // only one pipe per pair awards the point
      ),
      Pipe(
        position: Vector2(size.x, bottomY),
        size: Vector2(pipeWidth, size.y - bottomY),
      ),
      Coin(
        position: Vector2(coinX, gapCenterY),
      ),
    ]);
  }

  void addPoint() {
    score++;
    _notifyState();
    DailyMissionManager().onPipePassed(score);
    _checkLevelUp();
  }

  void _checkLevelUp() {
    // Find the highest level whose threshold has been reached.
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

  /// Recolhe uma moeda aplicando o boost_moedas (sorteio entre 1 e N)
  void collectCoin() {
    final boost = boostMoedas.clamp(1, 4);
    final obtidas = _rng.nextInt(boost) + 1;
    coins += obtidas;
    _notifyState();
    DailyMissionManager().onCoinCollected(coins);
    tocarSomMoeda();
  }

  /// Processa o dano ao embater contra obstáculos ou limites
  void receberDano() {
    if (isGameOver || isInvencivel) return;

    if (vidasRestantes > 0) {
      vidasRestantes--;
      tempoInvencivel = 2.0;
      bird.velocity = 0; // Estabiliza a velocidade ao levar dano
      tocarSomDano();
      _notifyState();
    } else {
      endGame();
    }
  }

  /// Reproduz o efeito sonoro ao recolher uma moeda
  void tocarSomMoeda() {
    if (!somAtivo) return;
    try {
      FlameAudio.play('Coin.mp3');
    } catch (_) {}
  }

  /// Reproduz o efeito sonoro ao sofrer dano/perder vida
  void tocarSomDano() {
    if (!somAtivo) return;
    try {
      FlameAudio.play('Fly.mp3');
    } catch (_) {}
  }

  void iniciarMusicaFundo() {
    if (!somAtivo) return;
    try {
      FlameAudio.bgm.play('Fly.mp3', volume: 0.3);
    } catch (_) {}
  }

  void pararMusicaFundo() {
    try {
      FlameAudio.bgm.stop();
    } catch (_) {}
  }

  void _atualizarLivesText() {
    _notifyState();
  }

  void endGame() {
    if (isGameOver) return;
    isGameOver = true;
    _bannerTimeLeft = 0;
    spawner.timer.stop();
    pararMusicaFundo();
    messageText.text = 'Game over\n${level.name}\nTap to retry';
    DailyMissionManager().onGameOver(score, coins, Duration.zero);
    onGameOver?.call(score, coins);
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Smooth sky transition between levels.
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
      DailyMissionManager().onGameStarted();
    }
    bird.flap();
  }
}
