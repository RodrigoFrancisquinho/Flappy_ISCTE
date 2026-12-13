import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jogo.dart';
import '../servicos/gestor_loja.dart';
import 'moeda.dart';
import 'tubo.dart';

/// Entidade do jogador com física de salto e colisões.
class Passaro extends SpriteComponent
    with CollisionCallbacks, HasGameReference<FlappyGame> {
  /// Constrói o componente do pássaro com dimensões padrão.
  Passaro() : super(size: Vector2.all(36), anchor: Anchor.center);

  static double gravity = 1200;
  static const double flapImpulse = -420;

  double velocity = 0;

  /// Carrega a skin selecionada e configura a caixa de colisão.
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

  /// Reinicia a posição e velocidade do pássaro.
  void reset(Vector2 startPosition) {
    position = startPosition;
    velocity = 0;
    angle = 0;
  }

  /// Aplica o impulso de salto ao pássaro.
  void flap() {
    velocity = flapImpulse;
    angle = -0.5;
  }

  /// Atualiza a física, rotação e validações de limites.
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

  /// Desenha o pássaro com efeito de piscar quando invencível.
  @override
  void render(Canvas canvas) {
    if (game.isInvencivel) {
      final piscar = (game.tempoInvencivel * 12).floor() % 2 == 0;
      if (piscar) return;
    }

    super.render(canvas);
  }

  /// Trata o contacto com obstáculos e elementos coletáveis.
  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (game.isPausedNotifier.value || game.isGameOver) return;
    if (other is Tubo) game.receberDano();
    if (other is Moeda) other.collect();
  }
}
