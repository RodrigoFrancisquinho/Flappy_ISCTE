import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Serviço de notificações locais e alertas em tempo real.
class ServicoNotificacoes {
  static final ServicoNotificacoes _instance = ServicoNotificacoes._internal();
  factory ServicoNotificacoes() => _instance;
  ServicoNotificacoes._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _realtimeSubscribed = false;

  static const int idMorning10 = 1000;
  static const int idEvening20 = 2000;

  static void Function(String? payload)? onNotificationTapped;

  /// Inicializa o plugin de notificações e os fusos horários.
  Future<void> init() async {
    if (_initialized) return;

    try {
      tz.initializeTimeZones();
      final localLocation = tz.getLocation('Europe/Lisbon');
      tz.setLocalLocation(localLocation);
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('UTC'));
      } catch (_) {}
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          onNotificationTapped?.call(response.payload);
        },
      );
      _initialized = true;

      // Trata a abertura da app por clique em notificação quando a app estava fechada
      final launchDetails =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final response = launchDetails?.notificationResponse;
        if (response != null) {
          Future.delayed(const Duration(milliseconds: 600), () {
            onNotificationTapped?.call(response.payload);
          });
        }
      }

      if (!kIsWeb && Platform.isAndroid) {
        final androidImpl = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.requestNotificationsPermission();
      }
    } catch (e) {
      debugPrint('Erro ao inicializar notificacoes: $e');
    }
  }

  /// Agenda os alertas diários matinais e noturnos.
  Future<void> scheduleDailyNotifications({
    required int streakDays,
    required int pendingMissionsCount,
  }) async {
    if (kIsWeb) return;
    await init();

    // 10:00 AM Notification
    await _schedule10AMNotification(streakDays: streakDays);

    // 20:00 PM Notification (only if pending missions > 0)
    if (pendingMissionsCount > 0) {
      await _schedule20PMNotification(
        streakDays: streakDays,
        pendingMissionsCount: pendingMissionsCount,
      );
    } else {
      await cancel20PMNotification();
    }
  }

  Future<void> _schedule10AMNotification({required int streakDays}) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      10,
      0,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'flappy_iscte_high_v2',
      'Desafio Matinal',
      channelDescription: 'Notificacoes das missoes diarias as 10:00',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    final title = 'Flappy ISCTE: Missoes do Dia Prontas!';
    final body =
        'Bronze, Prata e Ouro disponiveis. Mantem a tua Streak de $streakDays dias ativa e garante o teu multiplicador de moedas!';

    try {
      await _notificationsPlugin.zonedSchedule(
        idMorning10,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      try {
        await _notificationsPlugin.zonedSchedule(
          idMorning10,
          title,
          body,
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        debugPrint('Erro no fallback de notificacao 10h: $e');
      }
    }
  }

  Future<void> _schedule20PMNotification({
    required int streakDays,
    required int pendingMissionsCount,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      20,
      0,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'flappy_iscte_high_v2',
      'Alerta de Streak',
      channelDescription: 'Notificacoes de urgencia de missoes as 20:00',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    final title = 'Alerta de Streak: So faltam $pendingMissionsCount missoes!';
    final body =
        'Ainda tens missoes por concluir hoje. Joga agora para nao perderes a tua Streak de $streakDays dias e o multiplicador as 23:59!';

    try {
      await _notificationsPlugin.zonedSchedule(
        idEvening20,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      try {
        await _notificationsPlugin.zonedSchedule(
          idEvening20,
          title,
          body,
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        debugPrint('Erro no fallback de notificacao 20h: $e');
      }
    }
  }

  /// Cancela o lembrete noturno quando todas as missões estão concluídas.
  Future<void> cancel20PMNotification() async {
    if (kIsWeb) return;
    try {
      await _notificationsPlugin.cancel(idEvening20);
    } catch (e) {
      debugPrint('Erro ao cancelar notificacao das 20h: $e');
    }
  }

  /// Subscreve a receção em tempo real de mensagens globais da administração.
  void setupRealtimeGlobalNotifications() {
    if (kIsWeb || _realtimeSubscribed) return;
    _realtimeSubscribed = true;

    try {
      Supabase.instance.client
          .channel('public:notificacoes_globais')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notificacoes_globais',
            callback: (payload) {
              final newRecord = payload.newRecord;
              final id = newRecord['id'] as String?;
              final titulo = newRecord['titulo'] as String? ?? 'Aviso Global';
              final mensagem = newRecord['mensagem'] as String? ?? '';
              if (id != null) {
                _showAndStoreGlobalNotification(id, titulo, mensagem);
              }
            },
          )
          .subscribe((status, [error]) {
            debugPrint(
                'Realtime status (notificacoes_globais): $status, error: $error');
          });
    } catch (e) {
      debugPrint('Erro no setup realtime de notificacoes globais: $e');
    }
  }

  /// Verifica se existem notificações globais emitidas recentemente.
  Future<void> checkRecentGlobalNotifications() async {
    if (kIsWeb) return;
    await init();
    try {
      final fifteenMinsAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(minutes: 15))
          .toIso8601String();
      final response = await Supabase.instance.client
          .from('notificacoes_globais')
          .select()
          .gte('created_at', fifteenMinsAgo)
          .order('created_at', ascending: false)
          .limit(1);

      if (response.isNotEmpty) {
        final record = response.first;
        final id = record['id'] as String?;
        final titulo = record['titulo'] as String? ?? 'Aviso Global';
        final mensagem = record['mensagem'] as String? ?? '';
        if (id != null) {
          await _showAndStoreGlobalNotification(id, titulo, mensagem);
        }
      }
    } catch (e) {
      debugPrint('Erro ao verificar notificacoes globais recentes: $e');
    }
  }

  Future<void> _showAndStoreGlobalNotification(
      String id, String title, String body) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'shown_global_$id';
    if (prefs.getBool(key) == true) return;
    await prefs.setBool(key, true);

    const androidDetails = AndroidNotificationDetails(
      'flappy_iscte_high_v2',
      'Avisos Globais',
      channelDescription: 'Notificacoes globais da administracao',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Nova Notificação',
      enableVibration: true,
      playSound: true,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _notificationsPlugin.show(
      id.hashCode.abs() % 100000,
      title,
      body,
      details,
    );
  }

  /// Dispara uma notificação global de teste.
  Future<void> sendTestNotification() async {
    if (kIsWeb) {
      throw Exception('Notificacoes nao sao suportadas na Web.');
    }
    await init();

    if (!kIsWeb && Platform.isAndroid) {
      final androidImpl = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      if (granted == false) {
        throw Exception('Permissao de notificacao recusada pelo utilizador.');
      }
    }

    const title = 'Flappy ISCTE: Teste Global';
    const body =
        'Notificacao global enviada com sucesso pelo painel de administracao.';

    final response = await Supabase.instance.client
        .from('notificacoes_globais')
        .insert({
          'titulo': title,
          'mensagem': body,
          'criado_por': Supabase.instance.client.auth.currentUser?.id,
        })
        .select()
        .single();

    final id = response['id'] as String?;
    if (id != null) {
      await _showAndStoreGlobalNotification(id, title, body);
    } else {
      throw Exception('Nao foi possivel obter o ID da notificacao inserida.');
    }
  }
}
