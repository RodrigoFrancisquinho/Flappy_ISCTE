import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jogo.dart';

/// Obstáculo de cano no jogo Flappy.
class Tubo extends PositionComponent with HasGameReference<FlappyGame> {
  /// Cria um tubo com a posição, tamanho e indicador de pontuação.
  Tubo({
    required Vector2 position,
    required Vector2 size,
    this.isScorer = false,
  }) : super(position: position, size: size);

  final bool isScorer;
  bool _scored = false;

  final _fill = Paint()..color = const Color(0xFF3FA34D);
  final _stroke = Paint()
    ..color = const Color(0xFF2B7A36)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  /// Inicializa a caixa de colisão do tubo.
  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
  }

  /// Move o tubo e valida a ultrapassagem para atribuição de pontos.
  @override
  void update(double dt) {
    super.update(dt);
    if (game.isGameOver) return;

    position.x -= FlappyGame.pipeSpeed * dt;

    if (isScorer && !_scored && position.x + size.x < game.passaro.position.x) {
      _scored = true;
      game.addPoint();
    }
    if (position.x + size.x < 0) removeFromParent();
  }

  /// Renderiza a forma e os contornos do tubo.
  @override
  void render(Canvas canvas) {
    canvas.drawRect(size.toRect(), _fill);
    canvas.drawRect(size.toRect(), _stroke);
  }
}
