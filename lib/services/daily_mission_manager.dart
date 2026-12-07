import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  DateTime _parseCalendarDate(String s) {
    final parts = s.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayString();
    var lastDate = prefs.getString('dailys_last_date') ?? '';
    var missionsJson = prefs.getString('dailys_missions_json');
    _streakDays = prefs.getInt('dailys_streak') ?? 1;
    _wasStreakReset = prefs.getBool('dailys_was_reset') ?? false;

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      try {
        final perfil = await PerfilService().obterPerfil().timeout(const Duration(seconds: 3));
        final supaDate = perfil['dailys_last_date'] as String?;
        final supaStreak = (perfil['dailys_streak'] as num?)?.toInt();
        final supaData = perfil['dailys_data'] as String?;

        if (supaDate != null && supaDate.isNotEmpty && supaData != null && supaData.isNotEmpty) {
          if (lastDate.isEmpty || lastDate != supaDate || supaDate == today) {
            lastDate = supaDate;
            _streakDays = supaStreak ?? 1;
            missionsJson = supaData;

            await prefs.setString('dailys_last_date', supaDate);
            await prefs.setInt('dailys_streak', _streakDays);
            if (supaData.isNotEmpty) {
              await prefs.setString('dailys_missions_json', supaData);
            }
          }
        }
      } catch (_) {}
    }

    if (lastDate.isEmpty) {
      _streakDays = 1;
      _wasStreakReset = false;
      _generateNewMissions();
      await _saveState(todayString: today, syncRemote: true);
    } else {
      final dLast = _parseCalendarDate(lastDate);
      final dToday = _parseCalendarDate(today);
      final daysDiff = dToday.difference(dLast).inDays;

      if (daysDiff == 0) {
        if (missionsJson != null && missionsJson.isNotEmpty) {
          try {
            final List list = jsonDecode(missionsJson);
            _missions = list.map((item) => DailyMission.fromJson(item)).toList();
          } catch (_) {
            _generateNewMissions();
          }
        } else {
          _generateNewMissions();
        }
      } else if (daysDiff == 1) {
        final lastCompletedAll = prefs.getBool('dailys_last_all_completed') ?? false;
        if (lastCompletedAll) {
          _streakDays = min(7, _streakDays + 1);
          _wasStreakReset = false;
        } else {
          _streakDays = 1;
          _wasStreakReset = true;
        }
        _generateNewMissions();
        await _saveState(todayString: today, syncRemote: true);
      } else {
        _streakDays = 1;
        _wasStreakReset = true;
        _generateNewMissions();
        await _saveState(todayString: today, syncRemote: true);
      }
    }

    _updateNotifications();
    notifyListeners();
  }

  void _generateNewMissions() {
    final recorde = max(10, _highScoreSnapshot);
    final rng = Random();

    // 1. Bronze (Fácil)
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

    // 2. Prata (Médio / Habilidade)
    final silverTarget30 = max(10, (recorde * 0.3).round());
    final silverOptions = [
      DailyMission(
        id: 's1',
        difficulty: MissionDifficulty.prata,
        title: 'Sinal de Habilidade',
        description: 'Alcança $silverTarget30 pts (30% do teu recorde) numa única partida',
        targetValue: silverTarget30,
        baseCoins: 25,
      ),
      DailyMission(
        id: 's2',
        difficulty: MissionDifficulty.prata,
        title: 'Caça ao Tesouro',
        description: 'Apanhar 8 moedas numa única run',
        targetValue: 8,
        baseCoins: 25,
      ),
      DailyMission(
        id: 's3',
        difficulty: MissionDifficulty.prata,
        title: 'Constância',
        description: 'Concluir 3 partidas com pontuação > 12',
        targetValue: 3,
        baseCoins: 25,
      ),
    ];

    // 3. Ouro (Difícil / Hardcore)
    final goldTarget60 = max(20, (recorde * 0.6).round());
    final goldOptions = [
      DailyMission(
        id: 'g1',
        difficulty: MissionDifficulty.ouro,
        title: 'Desafio de Ouro',
        description: 'Alcança $goldTarget60 pts (60% do teu recorde) numa única corrida',
        targetValue: goldTarget60,
        baseCoins: 60,
      ),
      DailyMission(
        id: 'g2',
        difficulty: MissionDifficulty.ouro,
        title: 'Mestre dos Canos',
        description: 'Passar 30 canos numa única run',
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

  Future<void> _saveState({
    String? todayString,
    bool? lastAllCompleted,
    bool syncRemote = false,
  }) async {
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
    final missionsJson = jsonEncode(missionsList);
    await prefs.setString('dailys_missions_json', missionsJson);

    if (syncRemote) {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        try {
          await Supabase.instance.client.from('perfis').update({
            'dailys_last_date': today,
            'dailys_streak': _streakDays,
            'dailys_data': missionsJson,
          }).eq('id', userId);
        } catch (_) {}
      }
    }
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
      _saveState(syncRemote: false);
      notifyListeners();
    }
  }

  void onPipePassed(int currentScore) {
    bool changed = false;
    bool newlyCompleted = false;

    for (var m in _missions) {
      if (m.isCompleted) continue;

      final wasCompletedBefore = m.isCompleted;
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

      if (!wasCompletedBefore && m.isCompleted) {
        newlyCompleted = true;
      }
    }

    if (changed) {
      _checkAllCompletedNotification();
      _saveState(syncRemote: newlyCompleted);
      notifyListeners();
    }
  }

  void onCoinCollected(int coinsInRun) {
    bool changed = false;
    bool newlyCompleted = false;

    for (var m in _missions) {
      if (m.isCompleted) continue;

      final wasCompletedBefore = m.isCompleted;
      if (m.id == 'b2' || m.id == 'g3') {
        m.currentProgress = min(m.targetValue, m.currentProgress + 1);
        changed = true;
      } else if (m.id == 's2') {
        if (coinsInRun > m.currentProgress) {
          m.currentProgress = min(m.targetValue, coinsInRun);
          changed = true;
        }
      }

      if (!wasCompletedBefore && m.isCompleted) {
        newlyCompleted = true;
      }
    }

    if (changed) {
      _checkAllCompletedNotification();
      _saveState(syncRemote: newlyCompleted);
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

    if (coinsCollected > 0) {
      addTransaction('Partida de Jogo', coinsCollected);
    }

    _checkAllCompletedNotification();
    _saveState(syncRemote: true);
    notifyListeners();
  }

  void _checkAllCompletedNotification() {
    if (allCompleted) {
      NotificationService().cancel20PMNotification();
    }
  }

  Future<List<Map<String, dynamic>>> getRecentTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('wallet_recent_transactions');
    if (jsonStr == null) return [];
    try {
      final List list = jsonDecode(jsonStr);
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> addTransaction(String title, int amount) async {
    if (amount <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final list = await getRecentTransactions();
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    list.insert(0, {
      'title': title,
      'amount': amount,
      'time': timeStr,
    });

    if (list.length > 20) {
      list.removeRange(20, list.length);
    }

    await prefs.setString('wallet_recent_transactions', jsonEncode(list));
    notifyListeners();
  }

  Future<int> claimReward(DailyMission mission) async {
    if (!mission.isCompleted || mission.isClaimed) return 0;

    final multipliedCoins = (mission.baseCoins * streakMultiplier).round();
    int totalAwarded = multipliedCoins;

    final isLastDay7 =
        _streakDays >= 7 && _missions.where((m) => !m.isClaimed).length == 1;
    if (isLastDay7) {
      totalAwarded += 50;
    }

    // Tenta gravar no Supabase primeiro. Se falhar, não marca como reclamada.
    await PerfilService().adicionarMoedas(totalAwarded);

    mission.isClaimed = true;

    final txTitle = isLastDay7
        ? 'Missão ${mission.title} (+Bónus 7 Dias)'
        : 'Missão ${mission.title}';
    await addTransaction(txTitle, totalAwarded);

    await _saveState(syncRemote: true);
    _updateNotifications();
    notifyListeners();

    return totalAwarded;
  }
}
