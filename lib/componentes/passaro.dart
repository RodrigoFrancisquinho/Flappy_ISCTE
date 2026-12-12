import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jogo.dart';
import '../servicos/gestor_loja.dart';
import 'moeda.dart';
import 'tubo.dart';

class Passaro extends SpriteComponent
    with CollisionCallbacks, HasGameReference<FlappyGame> {
  Passaro() : super(size: Vector2.all(36), anchor: Anchor.center);

  static double gravity = 1200;
  static const double flapImpulse = -420;

  double velocity = 0;

  @override
  Future<void> onLoad() async {
    final assetName = GestorLoja().passaroEquipado.assetPath;
    try {
      sprite = await game.loadSprite(assetName);
    } catch (_) {
      sprite = await game.loadSprite('bird.png');
    }
    add(CircleHitbox());
  }

  void reset(Vector2 startPosition) {
    position = startPosition;
    velocity = 0;
    angle = 0;
  }

  void flap() {
    velocity = flapImpulse;
    angle = -0.5;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.started || game.isGameOver) return;

    velocity += gravity * dt;
    position.y += velocity * dt;
    angle = (velocity / 600).clamp(-0.5, 1.2);

    if (position.y < 0 || position.y > game.size.y) {
      game.receberDano();
    }
  }

  @override
  void render(Canvas canvas) {
    if (game.isInvencivel) {
      final piscar = (game.tempoInvencivel * 12).floor() % 2 == 0;
      if (piscar) return;
    }

    super.render(canvas);
  }

  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (game.isPausedNotifier.value || game.isGameOver) return;
    if (other is Tubo) game.receberDano();
    if (other is Moeda) other.collect();
  }
}
