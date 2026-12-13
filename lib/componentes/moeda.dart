import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../jogo.dart';
import 'passaro.dart';

/// Componente de moeda coletável no jogo.
class Moeda extends SpriteComponent
    with CollisionCallbacks, HasGameReference<FlappyGame> {
  /// Cria uma nova moeda numa posição definida.
  Moeda({
    required Vector2 position,
    Vector2? size,
  }) : super(
          position: position,
          size: size ?? Vector2.all(24),
          anchor: Anchor.center,
        );

  bool _collected = false;

  /// Carrega o sprite da moeda e a caixa de colisão.
  @override
  Future<void> onLoad() async {
    sprite = await game.loadSprite('coin.png');
    add(CircleHitbox());
  }

  /// Processa a recolha da moeda e notifica o jogo.
  void collect() {
    if (_collected) return;
    _collected = true;
    game.collectCoin();
    removeFromParent();
  }

  /// Desloca a moeda no ecrã e remove-a ao sair da vista.
  @override
  void update(double dt) {
    super.update(dt);
    if (game.isGameOver) return;

    position.x -= FlappyGame.pipeSpeed * dt;

    if (position.x + size.x / 2 < 0) {
      removeFromParent();
    }
  }

  /// Deteta o contacto com o pássaro para efetuar a recolha.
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
