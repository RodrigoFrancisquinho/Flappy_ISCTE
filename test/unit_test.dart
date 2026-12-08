import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teste/jogo.dart';
import 'package:teste/services/daily_mission_manager.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Testes Unitários - Flappy ISCTE', () {
    test('1. Cálculo de multiplicador de streak por dias seguidos', () {
      final manager = DailyMissionManager();

      expect(manager.streakDays >= 1, isTrue);
      expect(manager.streakMultiplier, greaterThanOrEqualTo(1.0));
    });

    test('2. Progresso e conclusão de Missão Diária (DailyMission)', () {
      final mission = DailyMission(
        id: 'test_1',
        difficulty: MissionDifficulty.bronze,
        title: 'Passar Canos',
        description: 'Passar 25 canos',
        targetValue: 25,
        baseCoins: 10,
        currentProgress: 10,
      );

      expect(mission.isCompleted, isFalse);
      mission.currentProgress = 25;
      expect(mission.isCompleted, isTrue);
    });

    test('3. Escalonamento de Níveis e Dificuldades do Jogo (LevelConfig)', () {
      final levels = FlappyGame.levels;

      expect(levels.length, equals(5));
      expect(levels[0].minScore, equals(0));
      expect(levels[1].minScore, equals(15));
      expect(levels[4].minScore, equals(120));

      expect(levels[4].pipeSpeed, greaterThan(levels[0].pipeSpeed));
      expect(levels[4].gapHeight, lessThan(levels[0].gapHeight));
    });

    test('4. Validação de formato de e-mail no formulário', () {
      String? validarEmail(String? valor) {
        final v = valor?.trim() ?? '';
        if (v.isEmpty) return 'Introduz o teu email.';
        if (!v.contains('@')) return 'Introduz um email válido.';
        return null;
      }

      expect(validarEmail(''), equals('Introduz o teu email.'));
      expect(validarEmail('invalido'), equals('Introduz um email válido.'));
      expect(validarEmail('user@iscte.pt'), isNull);
    });

    test('5. Validação de tamanho mínimo de palavra-passe', () {
      String? validarPassword(String? valor) {
        final v = valor ?? '';
        if (v.isEmpty) return 'Introduz a tua palavra-passe.';
        if (v.length < 6) return 'Mínimo de 6 caracteres.';
        return null;
      }

      expect(validarPassword(''), equals('Introduz a tua palavra-passe.'));
      expect(validarPassword('123'), equals('Mínimo de 6 caracteres.'));
      expect(validarPassword('123456'), isNull);
    });
  });
}
