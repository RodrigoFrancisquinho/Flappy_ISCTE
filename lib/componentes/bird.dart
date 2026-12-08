import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jogo.dart';
import 'coin.dart';
import 'pipe.dart';

class Bird extends SpriteComponent
    with CollisionCallbacks, HasGameReference<FlappyGame> {
  Bird() : super(size: Vector2.all(36), anchor: Anchor.center);

  static double gravity = 1200;
  static const double flapImpulse = -420;

  double velocity = 0;

  @override
  Future<void> onLoad() async {
    sprite = await game.loadSprite('bird.png');
    add(CircleHitbox());
  }

  void reset(Vector2 startPosition) {
    position = startPosition;
    velocity = 0;
    angle = 0;
  }

  void flap() {
    velocity = flapImpulse;
    angle = -0.5; // Inclinado para cima ao dar o impulso de voo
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
      // Efeito pisca-pisca visual durante a invencibilidade temporária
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
    if (other is Pipe) game.receberDano();
    if (other is Coin) other.collect();
  }
}
