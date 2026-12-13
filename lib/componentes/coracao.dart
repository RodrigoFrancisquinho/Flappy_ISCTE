import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jogo.dart';
import 'passaro.dart';

/// Componente de vida extra apanhável que flutua durante o jogo.
class Coracao extends PositionComponent
    with CollisionCallbacks, HasGameReference<FlappyGame> {
  /// Cria uma nova instância do coração numa posição específica.
  Coracao({
    required Vector2 position,
    Vector2? size,
  }) : super(
          position: position,
          size: size ?? Vector2.all(24),
          anchor: Anchor.center,
        );

  bool _collected = false;
  double _time = 0;
  double _offsetY = 0;

  final Paint _fillPaint = Paint()
    ..color = const Color(0xFFFF2A4B)
    ..style = PaintingStyle.fill;

  final Paint _strokePaint = Paint()
    ..color = const Color(0xFF881337)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  final Paint _glowPaint = Paint()
    ..color = const Color(0xFFFF8095).withValues(alpha: 0.4)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.5;

  final Paint _shinePaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.7)
    ..style = PaintingStyle.fill;

  /// Inicializa a caixa de colisão do coração.
  @override
  Future<void> onLoad() async {
    add(CircleHitbox());
  }

  /// Processa a recolha do coração e notifica o jogo.
  void collect() {
    if (_collected) return;
    _collected = true;
    game.coletarCoracao();
    removeFromParent();
  }

  /// Atualiza a deslocação e flutuação do coração.
  @override
  void update(double dt) {
    super.update(dt);
    if (game.isGameOver) return;

    position.x -= FlappyGame.pipeSpeed * dt;
    _time += dt;
    _offsetY = sin(_time * 4.0) * 3.0;

    if (position.x + size.x / 2 < 0) {
      removeFromParent();
    }
  }

  /// Renderiza o visual e os efeitos de brilho do coração.
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;

    canvas.save();
    canvas.translate(0, _offsetY);

    final path = Path();
    path.moveTo(w * 0.5, h * 0.85);
    path.cubicTo(w * 0.1, h * 0.55, 0, h * 0.3, w * 0.25, h * 0.1);
    path.cubicTo(w * 0.45, h * 0.1, w * 0.5, h * 0.3, w * 0.5, h * 0.3);
    path.cubicTo(w * 0.5, h * 0.3, w * 0.55, h * 0.1, w * 0.75, h * 0.1);
    path.cubicTo(w, h * 0.3, w * 0.9, h * 0.55, w * 0.5, h * 0.85);
    path.close();

    canvas.drawPath(path, _glowPaint);
    canvas.drawPath(path, _fillPaint);
    canvas.drawPath(path, _strokePaint);

    // Ligeiro brilho no topo esquerdo do coração
    canvas.drawCircle(Offset(w * 0.3, h * 0.28), 2.0, _shinePaint);

    canvas.restore();
  }

  /// Deteta a colisão com o pássaro para acionar a recolha.
  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (game.isPausedNotifier.value || game.isGameOver) return;
    if (other is Passaro) {
      collect();
    }
  }
}
