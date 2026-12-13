import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'gestor_conquistas.dart';
import 'gestor_missoes_diarias.dart';
import 'servico_perfil.dart';

/// Serviço de catálogo, compra e equipamento de skins de pássaros.

/// Modelo representativo de um item de skin de pássaro na loja.
class PassaroItem {
  final String id;
  final String nome;
  final String assetPath;
  final int preco;

  const PassaroItem({
    required this.id,
    required this.nome,
    required this.assetPath,
    required this.preco,
  });
}

/// Gerencia o catálogo da loja, compras e sincronização com o perfil.
class GestorLoja extends ChangeNotifier {
  static final GestorLoja _instance = GestorLoja._internal();
  factory GestorLoja() => _instance;
  GestorLoja._internal();

  static const List<PassaroItem> catalogo = [
    PassaroItem(
      id: 'bird',
      nome: 'Pássaro Clássico',
      assetPath: 'bird.png',
      preco: 0,
    ),
    PassaroItem(
      id: 'passaro_vermelho',
      nome: 'Pássaro Vermelho',
      assetPath: 'passaro_vermelho.png',
      preco: 500,
    ),
    PassaroItem(
      id: 'passaro_verde',
      nome: 'Pássaro Verde',
      assetPath: 'passaro_verde.png',
      preco: 500,
    ),
    PassaroItem(
      id: 'passaro_dourado',
      nome: 'Pássaro Dourado',
      assetPath: 'passaro_dourado.png',
      preco: 2000,
    ),
    PassaroItem(
      id: 'passaro_diamante',
      nome: 'Pássaro Diamante',
      assetPath: 'passaro_diamante.png',
      preco: 4500,
    ),
    PassaroItem(
      id: 'passaro_platina',
      nome: 'Pássaro Platina',
      assetPath: 'passaro_platina.png',
      preco: 7500,
    ),
    PassaroItem(
      id: 'passaro_gelado',
      nome: 'Pássaro Gelado',
      assetPath: 'passaro_gelado.png',
      preco: 6000,
    ),
    PassaroItem(
      id: 'passaro_cupcake',
      nome: 'Pássaro Cupcake',
      assetPath: 'passaro_cupcake.png',
      preco: 6000,
    ),
    PassaroItem(
      id: 'passaro_boneco_neve',
      nome: 'Boneco de Neve',
      assetPath: 'passaro_boneco_neve.png',
      preco: 10000,
    ),
    PassaroItem(
      id: 'passaro_furina',
      nome: 'Pássaro Furina',
      assetPath: 'passaro_furina.png',
      preco: 12000,
    ),
    PassaroItem(
      id: 'passaro_hutao',
      nome: 'Pássaro Hu Tao',
      assetPath: 'passaro_hutao.png',
      preco: 12000,
    ),
    PassaroItem(
      id: 'passaro_joker',
      nome: 'Pássaro Joker',
      assetPath: 'passaro_joker.png',
      preco: 10000,
    ),
    PassaroItem(
      id: 'passaro_megumin',
      nome: 'Pássaro Megumin',
      assetPath: 'passaro_megumin.png',
      preco: 8000,
    ),
    PassaroItem(
      id: 'passaro_miku',
      nome: 'Pássaro Miku',
      assetPath: 'passaro_miku.png',
      preco: 20000,
    ),
    PassaroItem(
      id: 'passaro_mikuq',
      nome: 'Pássaro Miku Chibi',
      assetPath: 'passaro_mikuq.png',
      preco: 19000,
    ),
    PassaroItem(
      id: 'passaro_portugal',
      nome: 'Pássaro Portugal',
      assetPath: 'passaro_portugal.png',
      preco: 3000,
    ),
    PassaroItem(
      id: 'passaro_pragmata',
      nome: 'Pássaro Pragmata',
      assetPath: 'passaro_pragmata.png',
      preco: 20000,
    ),
    PassaroItem(
      id: 'passaro_teal',
      nome: 'Pássaro Turquesa',
      assetPath: 'passaro_teal.png',
      preco: 75,
    ),
    PassaroItem(
      id: 'passaro_teto',
      nome: 'Pássaro Teto',
      assetPath: 'passaro_teto.png',
      preco: 50000,
    ),
    PassaroItem(
      id: 'passaro_token',
      nome: 'Pássaro Token',
      assetPath: 'passaro_token.png',
      preco: 99999,
    ),
    PassaroItem(
      id: 'passaro_verao',
      nome: 'Pássaro de Verão',
      assetPath: 'passaro_verao.png',
      preco: 2500,
    ),
    PassaroItem(
      id: 'passaro_yotsuba',
      nome: 'Pássaro Yotsuba',
      assetPath: 'passaro_yotsuba.png',
      preco: 19000,
    ),
  ];

  Set<String> _desbloqueados = {'bird'};
  String _equipadoId = 'bird';
  bool _initialized = false;
  String? _loadedUserId;

  Set<String> get desbloqueados => Set.unmodifiable(_desbloqueados);
  String get equipadoId => _equipadoId;

  PassaroItem get passaroEquipado {
    return catalogo.firstWhere(
      (p) => p.id == _equipadoId,
      orElse: () => catalogo.first,
    );
  }

  String get _currentUserId {
    try {
      return Supabase.instance.client.auth.currentUser?.id ?? 'anon';
    } catch (_) {
      return 'anon';
    }
  }

  String _prefKey(String key) => '${_currentUserId}_$key';

  /// Carrega as skins desbloqueadas e equipadas do armazenamento local e remoto.
  Future<void> init() async {
    final activeUser = _currentUserId;
    if (_initialized && _loadedUserId == activeUser) return;
    _loadedUserId = activeUser;

    _desbloqueados = {'bird'};
    _equipadoId = 'bird';

    final prefs = await SharedPreferences.getInstance();
    final unlockedList = prefs.getStringList(_prefKey('loja_desbloqueados'));
    final equipped = prefs.getString(_prefKey('loja_equipado'));

    if (unlockedList != null && unlockedList.isNotEmpty) {
      _desbloqueados.addAll(unlockedList);
    }

    if (equipped != null && _desbloqueados.contains(equipped)) {
      _equipadoId = equipped;
    }

    try {
      final perfil = await ServicoPerfil()
          .obterPerfil()
          .timeout(const Duration(seconds: 3));
      
      final supaUnlocked = perfil['passaros_desbloqueados'];
      if (supaUnlocked != null) {
        if (supaUnlocked is String && supaUnlocked.isNotEmpty) {
          final List remoteUnlocked = jsonDecode(supaUnlocked);
          _desbloqueados.addAll(remoteUnlocked.cast<String>());
        } else if (supaUnlocked is List) {
          _desbloqueados.addAll(supaUnlocked.cast<String>());
        }
      }

      final supaEquipped = perfil['passaro_equipado'];
      if (supaEquipped != null && supaEquipped is String && supaEquipped.isNotEmpty) {
        if (_desbloqueados.contains(supaEquipped)) {
          _equipadoId = supaEquipped;
        }
      }
    } catch (_) {}

    _desbloqueados.add('bird');
    _initialized = true;
    GestorConquistas().atualizarProgressoExterno(
      passarosDesbloqueados: _desbloqueados.length,
    );
    notifyListeners();
  }

  /// Persiste o estado da loja no SharedPreferences e sincroniza com a base de dados.
  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _prefKey('loja_desbloqueados'), _desbloqueados.toList());
    await prefs.setString(_prefKey('loja_equipado'), _equipadoId);

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        final dataToUpdate = {
          'passaros_desbloqueados': jsonEncode(_desbloqueados.toList()),
          'passaro_equipado': _equipadoId,
        };
        await Supabase.instance.client.from('perfis').update(dataToUpdate).eq('id', userId);
      }
    } catch (e) {
      debugPrint('Erro ao sincronizar loja com Supabase: $e');
    }

    GestorConquistas().atualizarProgressoExterno(
      passarosDesbloqueados: _desbloqueados.length,
    );
  }

  /// Verifica se determinada skin já foi comprada ou desbloqueada.
  bool estaDesbloqueado(String id) => _desbloqueados.contains(id);

  /// Define a skin ativa para utilização nas partidas.
  Future<bool> equipar(String id) async {
    if (!_desbloqueados.contains(id)) return false;
    _equipadoId = id;
    await _saveState();
    notifyListeners();
    return true;
  }

  /// Processa a aquisição de uma skin consumindo moedas do jogador.
  Future<bool> comprar(PassaroItem passaro, int saldoAtual) async {
    if (_desbloqueados.contains(passaro.id)) return true;
    if (saldoAtual < passaro.preco) return false;

    try {
      await ServicoPerfil().descontarMoedas(passaro.preco);
      _desbloqueados.add(passaro.id);
      _equipadoId = passaro.id;
      await _saveState();

      await GestorMissoesDiarias()
          .addTransaction('Compra: ${passaro.nome}', -passaro.preco);

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Erro ao comprar skin: $e');
      return false;
    }
  }
}
