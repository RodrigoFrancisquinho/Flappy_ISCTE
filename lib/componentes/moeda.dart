import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../jogo.dart';
import 'passaro.dart';

class Moeda extends SpriteComponent
    with CollisionCallbacks, HasGameReference<FlappyGame> {
  Moeda({
    required Vector2 position,
    Vector2? size,
  }) : super(
          position: position,
          size: size ?? Vector2.all(24),
          anchor: Anchor.center,
        );

  bool _collected = false;

  @override
  Future<void> onLoad() async {
    sprite = await game.loadSprite('coin.png');
    add(CircleHitbox());
  }

  void collect() {
    if (_collected) return;
    _collected = true;
    game.collectCoin();
    removeFromParent();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.isGameOver) return;

    position.x -= FlappyGame.pipeSpeed * dt;

    if (position.x + size.x / 2 < 0) {
      removeFromParent();
    }
  }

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
