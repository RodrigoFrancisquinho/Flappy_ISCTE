import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Serviço de gestão, verificação e persistência de conquistas do jogador.

/// Níveis de raridade/dificuldade das conquistas.
enum EscalaoConquista { bronze, prata, ouro, extremo }

/// Modelo de dados de uma conquista individual.
class Conquista {
  final String id;
  final String titulo;
  final String descricao;
  final EscalaoConquista escalao;
  final int valorAlvo;
  final int valorAlvoSecundario;
  bool desbloqueada;

  Conquista({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.escalao,
    required this.valorAlvo,
    this.valorAlvoSecundario = 0,
    this.desbloqueada = false,
  });
}

/// Gerencia a avaliação de conquistas e sincronização local/remota.
class GestorConquistas extends ChangeNotifier {
  static final GestorConquistas _instance = GestorConquistas._internal();
  factory GestorConquistas() => _instance;
  GestorConquistas._internal();

  int _totalPartidas = 0;
  int _totalCanos = 0;
  int _totalCoracoes = 0;
  int _maxVidasSimultaneas = 0;
  int _nivelMaximo = 1;
  int _melhorScore = 0;
  int _moedasAtuais = 0;
  int _passarosDesbloqueados = 1;
  int _streakAtual = 1;

  bool _initialized = false;
  String? _loadedUserId;

  late final List<Conquista> _conquistas = [
    // Bronze
    Conquista(
      id: 'c1',
      titulo: 'Primeiro Voo',
      descricao: 'Completar 1 partida.',
      escalao: EscalaoConquista.bronze,
      valorAlvo: 1,
    ),
    Conquista(
      id: 'c2',
      titulo: 'Caloiro do ISCTE',
      descricao: 'Alcançar 15 pontos numa partida.',
      escalao: EscalaoConquista.bronze,
      valorAlvo: 15,
    ),
    Conquista(
      id: 'c3',
      titulo: 'Poupado',
      descricao: 'Ter 100 moedas na carteira.',
      escalao: EscalaoConquista.bronze,
      valorAlvo: 100,
    ),
    Conquista(
      id: 'c4',
      titulo: 'Primeiros Passos',
      descricao: 'Jogar 10 partidas no total.',
      escalao: EscalaoConquista.bronze,
      valorAlvo: 10,
    ),
    Conquista(
      id: 'c5',
      titulo: 'Bate-Coração',
      descricao: 'Apanhar o primeiro coração de vida extra num cano.',
      escalao: EscalaoConquista.bronze,
      valorAlvo: 1,
    ),

    // Prata
    Conquista(
      id: 'c6',
      titulo: 'Veterano de Sintra',
      descricao: 'Alcançar 50 pontos numa partida.',
      escalao: EscalaoConquista.prata,
      valorAlvo: 50,
    ),
    Conquista(
      id: 'c7',
      titulo: 'Colecionador',
      descricao: 'Desbloquear 2 pássaros na Loja.',
      escalao: EscalaoConquista.prata,
      valorAlvo: 2,
    ),
    Conquista(
      id: 'c8',
      titulo: 'Dedicação Diária',
      descricao: 'Atingir uma sequência (streak) de 3 dias nas missões diárias.',
      escalao: EscalaoConquista.prata,
      valorAlvo: 3,
    ),
    Conquista(
      id: 'c9',
      titulo: 'Piloto Frequente',
      descricao: 'Passar 250 canos no total acumulado.',
      escalao: EscalaoConquista.prata,
      valorAlvo: 250,
    ),
    Conquista(
      id: 'c10',
      titulo: 'Enfermeiro de Bordo',
      descricao: 'Apanhar 5 corações de vida extra no total.',
      escalao: EscalaoConquista.prata,
      valorAlvo: 5,
    ),

    // Ouro
    Conquista(
      id: 'c11',
      titulo: 'Sobrevivente do Inferno',
      descricao: 'Chegar ao Nível 5 (Modo Inferno) numa partida.',
      escalao: EscalaoConquista.ouro,
      valorAlvo: 5,
    ),
    Conquista(
      id: 'c12',
      titulo: 'Magnata do Campus',
      descricao: 'Ter 500 moedas na carteira.',
      escalao: EscalaoConquista.ouro,
      valorAlvo: 500,
    ),
    Conquista(
      id: 'c13',
      titulo: 'Guarda-Roupa Completo',
      descricao: 'Desbloquear todos os pássaros disponíveis na Loja.',
      escalao: EscalaoConquista.ouro,
      valorAlvo: 22,
    ),
    Conquista(
      id: 'c14',
      titulo: 'Semana Perfeita',
      descricao: 'Atingir a sequência máxima de 7 dias (streak) nas missões diárias.',
      escalao: EscalaoConquista.ouro,
      valorAlvo: 7,
    ),

    // Extremo
    Conquista(
      id: 'c15',
      titulo: 'Lenda Viva do ISCTE',
      descricao: 'Alcançar 150 pontos numa única partida.',
      escalao: EscalaoConquista.extremo,
      valorAlvo: 150,
    ),
    Conquista(
      id: 'c16',
      titulo: 'Deus dos Céus',
      descricao: 'Alcançar 300 pontos numa única partida.',
      escalao: EscalaoConquista.extremo,
      valorAlvo: 300,
    ),
    Conquista(
      id: 'c17',
      titulo: 'Imortal',
      descricao: 'Acumular 4 vidas em simultâneo durante uma única partida.',
      escalao: EscalaoConquista.extremo,
      valorAlvo: 4,
    ),
    Conquista(
      id: 'c18',
      titulo: 'Rei do Flappy',
      descricao: 'Passar 2.000 canos acumulados e juntar 2.500 moedas na carteira.',
      escalao: EscalaoConquista.extremo,
      valorAlvo: 2000,
      valorAlvoSecundario: 2500,
    ),
  ];

  List<Conquista> get conquistas => List.unmodifiable(_conquistas);
  int get desbloqueadasCount => _conquistas.where((c) => c.desbloqueada).length;

  int get totalPartidas => _totalPartidas;
  int get totalCanos => _totalCanos;
  int get totalCoracoes => _totalCoracoes;
  int get maxVidasSimultaneas => _maxVidasSimultaneas;
  int get nivelMaximo => _nivelMaximo;
  int get melhorScore => _melhorScore;
  int get moedasAtuais => _moedasAtuais;
  int get passarosDesbloqueados => _passarosDesbloqueados;
  int get streakAtual => _streakAtual;

  String get _currentUserId {
    try {
      return Supabase.instance.client.auth.currentUser?.id ?? 'anon';
    } catch (_) {
      return 'anon';
    }
  }

  String _prefKey(String key) => '${_currentUserId}_$key';

  /// Inicializa o gestor e carrega o progresso do utilizador ativo.
  Future<void> init() async {
    final activeUser = _currentUserId;
    if (_initialized && _loadedUserId == activeUser) return;
    _loadedUserId = activeUser;

    await _loadState();
    _initialized = true;
  }

  /// Carrega o estado persistido das conquistas a partir do SharedPreferences.
  Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _totalPartidas = prefs.getInt(_prefKey('ac_totalPartidas')) ?? 0;
      _totalCanos = prefs.getInt(_prefKey('ac_totalCanos')) ?? 0;
      _totalCoracoes = prefs.getInt(_prefKey('ac_totalCoracoes')) ?? 0;
      _maxVidasSimultaneas = prefs.getInt(_prefKey('ac_maxVidasSimultaneas')) ?? 0;
      _nivelMaximo = prefs.getInt(_prefKey('ac_nivelMaximo')) ?? 1;
      _melhorScore = prefs.getInt(_prefKey('ac_melhorScore')) ?? 0;
      _moedasAtuais = prefs.getInt(_prefKey('ac_moedasAtuais')) ?? 0;
      _passarosDesbloqueados = prefs.getInt(_prefKey('ac_passarosDesbloqueados')) ?? 1;
      _streakAtual = prefs.getInt(_prefKey('ac_streakAtual')) ?? 1;

      final unlockedIds = prefs.getStringList(_prefKey('ac_unlocked_list')) ?? [];
      for (var c in _conquistas) {
        c.desbloqueada = unlockedIds.contains(c.id);
      }

      _avaliarConquistas();
    } catch (e) {
      debugPrint('Erro ao carregar estado do GestorConquistas: $e');
    }
  }

  /// Guarda o estado atual das conquistas nas preferências locais.
  Future<void> _saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setInt(_prefKey('ac_totalPartidas'), _totalPartidas);
      await prefs.setInt(_prefKey('ac_totalCanos'), _totalCanos);
      await prefs.setInt(_prefKey('ac_totalCoracoes'), _totalCoracoes);
      await prefs.setInt(_prefKey('ac_maxVidasSimultaneas'), _maxVidasSimultaneas);
      await prefs.setInt(_prefKey('ac_nivelMaximo'), _nivelMaximo);
      await prefs.setInt(_prefKey('ac_melhorScore'), _melhorScore);
      await prefs.setInt(_prefKey('ac_moedasAtuais'), _moedasAtuais);
      await prefs.setInt(_prefKey('ac_passarosDesbloqueados'), _passarosDesbloqueados);
      await prefs.setInt(_prefKey('ac_streakAtual'), _streakAtual);

      final unlockedIds = _conquistas.where((c) => c.desbloqueada).map((c) => c.id).toList();
      await prefs.setStringList(_prefKey('ac_unlocked_list'), unlockedIds);
    } catch (e) {
      debugPrint('Erro ao guardar estado do GestorConquistas: $e');
    }
  }

  /// Avalia os critérios de desbloqueio de todas as conquistas pendentes.
  void _avaliarConquistas() {
    bool alterou = false;

    for (var c in _conquistas) {
      if (c.desbloqueada) continue;
      bool desbloquear = false;

      switch (c.id) {
        case 'c1':
          desbloquear = _totalPartidas >= 1;
          break;
        case 'c2':
          desbloquear = _melhorScore >= 15;
          break;
        case 'c3':
          desbloquear = _moedasAtuais >= 100;
          break;
        case 'c4':
          desbloquear = _totalPartidas >= 10;
          break;
        case 'c5':
          desbloquear = _totalCoracoes >= 1;
          break;
        case 'c6':
          desbloquear = _melhorScore >= 50;
          break;
        case 'c7':
          desbloquear = _passarosDesbloqueados >= 2;
          break;
        case 'c8':
          desbloquear = _streakAtual >= 3;
          break;
        case 'c9':
          desbloquear = _totalCanos >= 250;
          break;
        case 'c10':
          desbloquear = _totalCoracoes >= 5;
          break;
        case 'c11':
          desbloquear = _nivelMaximo >= 5;
          break;
        case 'c12':
          desbloquear = _moedasAtuais >= 500;
          break;
        case 'c13':
          desbloquear = _passarosDesbloqueados >= 22;
          break;
        case 'c14':
          desbloquear = _streakAtual >= 7;
          break;
        case 'c15':
          desbloquear = _melhorScore >= 150;
          break;
        case 'c16':
          desbloquear = _melhorScore >= 300;
          break;
        case 'c17':
          desbloquear = _maxVidasSimultaneas >= 4;
          break;
        case 'c18':
          desbloquear = _totalCanos >= 2000 && _moedasAtuais >= 2500;
          break;
      }

      if (desbloquear) {
        c.desbloqueada = true;
        alterou = true;
      }
    }

    if (alterou) {
      _saveState();
      notifyListeners();
    }
  }

  /// Atualiza as estatísticas acumuladas de partidas, canos e pontuação.
  Future<void> registarFimDePartida({
    required int score,
    required int nivel,
    required int canosPassados,
  }) async {
    _totalPartidas += 1;
    _totalCanos += max(0, canosPassados);
    if (score > _melhorScore) {
      _melhorScore = score;
    }
    if (nivel > _nivelMaximo) {
      _nivelMaximo = nivel;
    }

    _avaliarConquistas();
    await _saveState();
  }

  /// Regista a recolha de corações e o pico de vidas em simultâneo.
  Future<void> registarCoracaoApanhado(int vidasAtuais) async {
    _totalCoracoes += 1;
    if (vidasAtuais > _maxVidasSimultaneas) {
      _maxVidasSimultaneas = vidasAtuais;
    }

    _avaliarConquistas();
    await _saveState();
  }

  /// Atualiza métricas provenientes de outros serviços como loja e missões.
  Future<void> atualizarProgressoExterno({
    int? moedas,
    int? passarosDesbloqueados,
    int? streak,
  }) async {
    bool mudou = false;

    if (moedas != null && moedas != _moedasAtuais) {
      _moedasAtuais = moedas;
      mudou = true;
    }

    if (passarosDesbloqueados != null && passarosDesbloqueados != _passarosDesbloqueados) {
      _passarosDesbloqueados = passarosDesbloqueados;
      mudou = true;
    }

    if (streak != null && streak != _streakAtual) {
      _streakAtual = streak;
      mudou = true;
    }

    if (mudou) {
      _avaliarConquistas();
      await _saveState();
    }
  }

  /// Retorna o texto formatado do progresso de uma conquista.
  String obterTextoProgresso(Conquista c) {
    if (c.desbloqueada) return 'Concluída';

    switch (c.id) {
      case 'c1':
      case 'c4':
        return '$_totalPartidas / ${c.valorAlvo} partidas';
      case 'c2':
      case 'c6':
      case 'c15':
      case 'c16':
        return '$_melhorScore / ${c.valorAlvo} pts';
      case 'c3':
      case 'c12':
        return '$_moedasAtuais / ${c.valorAlvo} moedas';
      case 'c5':
      case 'c10':
        return '$_totalCoracoes / ${c.valorAlvo} corações';
      case 'c7':
      case 'c13':
        return '$_passarosDesbloqueados / ${c.valorAlvo} pássaros';
      case 'c8':
      case 'c14':
        return '$_streakAtual / ${c.valorAlvo} dias';
      case 'c9':
        return '$_totalCanos / ${c.valorAlvo} canos';
      case 'c11':
        return '$_nivelMaximo / ${c.valorAlvo} nível';
      case 'c17':
        return '$_maxVidasSimultaneas / ${c.valorAlvo} vidas';
      case 'c18':
        return '$_totalCanos / 2000 canos • $_moedasAtuais / 2500 moedas';
      default:
        return '';
    }
  }

  /// Calcula a percentagem de conclusão de uma conquista entre 0.0 e 1.0.
  double obterPercentagemProgresso(Conquista c) {
    if (c.desbloqueada) return 1.0;

    switch (c.id) {
      case 'c1':
      case 'c4':
        return (_totalPartidas / c.valorAlvo).clamp(0.0, 1.0);
      case 'c2':
      case 'c6':
      case 'c15':
      case 'c16':
        return (_melhorScore / c.valorAlvo).clamp(0.0, 1.0);
      case 'c3':
      case 'c12':
        return (_moedasAtuais / c.valorAlvo).clamp(0.0, 1.0);
      case 'c5':
      case 'c10':
        return (_totalCoracoes / c.valorAlvo).clamp(0.0, 1.0);
      case 'c7':
      case 'c13':
        return (_passarosDesbloqueados / c.valorAlvo).clamp(0.0, 1.0);
      case 'c8':
      case 'c14':
        return (_streakAtual / c.valorAlvo).clamp(0.0, 1.0);
      case 'c9':
        return (_totalCanos / c.valorAlvo).clamp(0.0, 1.0);
      case 'c11':
        return (_nivelMaximo / c.valorAlvo).clamp(0.0, 1.0);
      case 'c17':
        return (_maxVidasSimultaneas / c.valorAlvo).clamp(0.0, 1.0);
      case 'c18':
        final p1 = (_totalCanos / 2000).clamp(0.0, 1.0);
        final p2 = (_moedasAtuais / 2500).clamp(0.0, 1.0);
        return (p1 + p2) / 2;
      default:
        return 0.0;
    }
  }
}
