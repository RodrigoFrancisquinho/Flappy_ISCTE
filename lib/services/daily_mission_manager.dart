import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';
import 'perfil_service.dart';
import 'score_service.dart';

enum MissionDifficulty { bronze, prata, ouro }

class DailyMission {
  final String id;
  final MissionDifficulty difficulty;
  final String title;
  final String description;
  final int targetValue;
  final int baseCoins;
  int currentProgress;
  bool isClaimed;

  DailyMission({
    required this.id,
    required this.difficulty,
    required this.title,
    required this.description,
    required this.targetValue,
    required this.baseCoins,
    this.currentProgress = 0,
    this.isClaimed = false,
  });

  bool get isCompleted => currentProgress >= targetValue;

  Map<String, dynamic> toJson() => {
        'id': id,
        'difficulty': difficulty.name,
        'title': title,
        'description': description,
        'targetValue': targetValue,
        'baseCoins': baseCoins,
        'currentProgress': currentProgress,
        'isClaimed': isClaimed,
      };

  factory DailyMission.fromJson(Map<String, dynamic> json) => DailyMission(
        id: json['id'] as String,
        difficulty: MissionDifficulty.values.firstWhere(
          (e) => e.name == json['difficulty'],
          orElse: () => MissionDifficulty.bronze,
        ),
        title: json['title'] as String,
        description: json['description'] as String,
        targetValue: json['targetValue'] as int,
        baseCoins: json['baseCoins'] as int,
        currentProgress: json['currentProgress'] as int? ?? 0,
        isClaimed: json['isClaimed'] as bool? ?? false,
      );
}

class DailyMissionManager extends ChangeNotifier {
  static final DailyMissionManager _instance = DailyMissionManager._internal();
  factory DailyMissionManager() => _instance;
  DailyMissionManager._internal();

  List<DailyMission> _missions = [];
  int _streakDays = 1;
  bool _wasStreakReset = false;
  bool _initialized = false;
  int _highScoreSnapshot = 0;

  List<DailyMission> get missions => List.unmodifiable(_missions);
  int get streakDays => _streakDays;
  bool get wasStreakReset => _wasStreakReset;

  int get completedCount => _missions.where((m) => m.isCompleted).length;
  int get pendingCount => _missions.where((m) => !m.isCompleted).length;
  bool get allCompleted => _missions.isNotEmpty && _missions.every((m) => m.isCompleted);

  double get streakMultiplier {
    if (_streakDays >= 6) return 2.0;
    if (_streakDays >= 4) return 1.5;
    if (_streakDays >= 2) return 1.2;
    return 1.0;
  }

  Future<void> init() async {
    if (_initialized) return;

    try {
      _highScoreSnapshot = await ScoreService().obterMelhorPontuacao();
    } catch (_) {
      _highScoreSnapshot = 0;
    }

    await _loadState();
    _initialized = true;
  }

  String _getTodayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayString();
    final lastDate = prefs.getString('dailys_last_date') ?? '';

    _streakDays = prefs.getInt('dailys_streak') ?? 1;
    _wasStreakReset = prefs.getBool('dailys_was_reset') ?? false;

    if (lastDate != today) {
      final lastCompletedAll = prefs.getBool('dailys_last_all_completed') ?? false;

      if (lastDate.isNotEmpty) {
        final lastDateTime = DateTime.tryParse(lastDate);
        final nowDateTime = DateTime.tryParse(today);

        final isNextDay = lastDateTime != null &&
            nowDateTime != null &&
            nowDateTime.difference(lastDateTime).inDays == 1;

        if (isNextDay && lastCompletedAll) {
          _streakDays = min(7, _streakDays + 1);
          _wasStreakReset = false;
        } else {
          _streakDays = 1;
          _wasStreakReset = true;
        }
      } else {
        _streakDays = 1;
        _wasStreakReset = false;
      }

      _generateNewMissions();
      await _saveState(today, false);
    } else {
      final missionsJson = prefs.getString('dailys_missions_json');
      if (missionsJson != null) {
        try {
          final List list = jsonDecode(missionsJson);
          _missions = list.map((item) => DailyMission.fromJson(item)).toList();
        } catch (_) {
          _generateNewMissions();
        }
      } else {
        _generateNewMissions();
      }
    }

    _updateNotifications();
    notifyListeners();
  }

  void _generateNewMissions() {
    final recorde = max(10, _highScoreSnapshot);
    final rng = Random();

    // 1. Bronze (Facil)
    final bronzeOptions = [
      DailyMission(
        id: 'b1',
        difficulty: MissionDifficulty.bronze,
        title: 'Passar Canos',
        description: 'Passar por 25 canos no total ao longo do dia',
        targetValue: 25,
        baseCoins: 10,
      ),
      DailyMission(
        id: 'b2',
        difficulty: MissionDifficulty.bronze,
        title: 'Apanhar Moedas',
        description: 'Apanhar 20 moedas no total hoje',
        targetValue: 20,
 baseCoins: 10,
      ),
      DailyMission(
        id: 'b3',
        difficulty: MissionDifficulty.bronze,
        title: 'Jogar Partidas',
        description: 'Jogar 5 partidas completas',
        targetValue: 5,
        baseCoins: 10,
      ),
    ];

    // 2. Prata (Medio / Habilidade)
    final silverTarget30 = max(10, (recorde * 0.3).round());
    final silverOptions = [
      DailyMission(
        id: 's1',
        difficulty: MissionDifficulty.prata,
        title: 'Sinal de Habilidade',
        description: 'Alcanca $silverTarget30 pts (30% do teu recorde) numa partida',
        targetValue: silverTarget30,
        baseCoins: 25,
      ),
      DailyMission(
        id: 's2',
        difficulty: MissionDifficulty.prata,
        title: 'Caca ao Tesouro',
        description: 'Apanhar 8 moedas numa unica run',
        targetValue: 8,
        baseCoins: 25,
      ),
      DailyMission(
        id: 's3',
        difficulty: MissionDifficulty.prata,
        title: 'Consistencia',
        description: 'Concluir 3 partidas com pontuacao > 12',
        targetValue: 3,
        baseCoins: 25,
      ),
    ];

    // 3. Ouro (Dificil / Hardcore)
    final goldTarget60 = max(20, (recorde * 0.6).round());
    final goldOptions = [
      DailyMission(
        id: 'g1',
        difficulty: MissionDifficulty.ouro,
        title: 'Desafio de Ouro',
        description: 'Alcanca $goldTarget60 pts (60% do teu recorde) numa corrida',
        targetValue: goldTarget60,
        baseCoins: 60,
      ),
      DailyMission(
        id: 'g2',
        difficulty: MissionDifficulty.ouro,
        title: 'Mestre dos Canos',
        description: 'Passar 30 canos numa unica run',
        targetValue: 30,
        baseCoins: 60,
      ),
      DailyMission(
        id: 'g3',
        difficulty: MissionDifficulty.ouro,
        title: 'Acumulador de Moedas',
        description: 'Acumular 50 moedas ao longo do dia',
        targetValue: 50,
        baseCoins: 60,
      ),
    ];

    _missions = [
      bronzeOptions[rng.nextInt(bronzeOptions.length)],
      silverOptions[rng.nextInt(silverOptions.length)],
      goldOptions[rng.nextInt(goldOptions.length)],
    ];
  }

  Future<void> _saveState([String? todayString, bool? lastAllCompleted]) async {
    final prefs = await SharedPreferences.getInstance();
    final today = todayString ?? _getTodayString();

    await prefs.setString('dailys_last_date', today);
    await prefs.setInt('dailys_streak', _streakDays);
    await prefs.setBool('dailys_was_reset', _wasStreakReset);
    await prefs.setBool(
      'dailys_last_all_completed',
      lastAllCompleted ?? allCompleted,
    );

    final missionsList = _missions.map((m) => m.toJson()).toList();
    await prefs.setString('dailys_missions_json', jsonEncode(missionsList));
  }

  void _updateNotifications() {
    NotificationService().scheduleDailyNotifications(
      streakDays: _streakDays,
      pendingMissionsCount: pendingCount,
    );
  }

  // --- EVENTOS DO MOTOR GAME (FLAME) ---

  void onGameStarted() {
    bool changed = false;
    for (var m in _missions) {
      if (m.isCompleted) continue;
      if (m.id == 'b3') {
        m.currentProgress = min(m.targetValue, m.currentProgress + 1);
        changed = true;
      }
    }
    if (changed) {
      _saveState();
      notifyListeners();
    }
  }

  void onPipePassed(int currentScore) {
    bool changed = false;
    for (var m in _missions) {
      if (m.isCompleted) continue;

      if (m.id == 'b1') {
        m.currentProgress = min(m.targetValue, m.currentProgress + 1);
        changed = true;
      } else if (m.id == 's1' || m.id == 'g1') {
        if (currentScore > m.currentProgress) {
          m.currentProgress = min(m.targetValue, currentScore);
          changed = true;
        }
      } else if (m.id == 'g2') {
        if (currentScore > m.currentProgress) {
          m.currentProgress = min(m.targetValue, currentScore);
          changed = true;
        }
      }
    }

    if (changed) {
      _checkAllCompletedNotification();
      _saveState();
      notifyListeners();
    }
  }

  void onCoinCollected(int coinsInRun) {
    bool changed = false;
    for (var m in _missions) {
      if (m.isCompleted) continue;

      if (m.id == 'b2' || m.id == 'g3') {
        m.currentProgress = min(m.targetValue, m.currentProgress + 1);
        changed = true;
      } else if (m.id == 's2') {
        if (coinsInRun > m.currentProgress) {
          m.currentProgress = min(m.targetValue, coinsInRun);
          changed = true;
        }
      }
    }

    if (changed) {
      _checkAllCompletedNotification();
      _saveState();
      notifyListeners();
    }
  }

  void onGameOver(int finalScore, int coinsCollected, Duration matchDuration) {
    bool changed = false;
    for (var m in _missions) {
      if (m.isCompleted) continue;

      if (m.id == 's3' && finalScore > 12) {
        m.currentProgress = min(m.targetValue, m.currentProgress + 1);
        changed = true;
      }
    }

    _checkAllCompletedNotification();
    _saveState();
    if (changed) notifyListeners();
  }

  void _checkAllCompletedNotification() {
    if (allCompleted) {
      NotificationService().cancel20PMNotification();
    }
  }

  Future<int> claimReward(DailyMission mission) async {
    if (!mission.isCompleted || mission.isClaimed) return 0;

    final multipliedCoins = (mission.baseCoins * streakMultiplier).round();
    mission.isClaimed = true;

    int totalAwarded = multipliedCoins;

    // Se concluiu e resgatou a ultima missao do dia 7, atribui o bonus extra de +50 moedas
    if (_streakDays >= 7 && _missions.every((m) => m.isClaimed)) {
      totalAwarded += 50;
    }

    try {
      await PerfilService().adicionarMoedas(totalAwarded);
    } catch (_) {}

    await _saveState();
    _updateNotifications();
    notifyListeners();

    return totalAwarded;
  }
}
