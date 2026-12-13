import 'package:supabase_flutter/supabase_flutter.dart';

/// Serviço de operações administrativas e moderação no Supabase.
class ServicoAdmin {
  final SupabaseClient _client = Supabase.instance.client;

  /// Lista os perfis de utilizadores registados na plataforma.
  Future<List<Map<String, dynamic>>> listarUtilizadores() async {
    final response = await _client
        .from('perfis')
        .select('id, username, bloqueado, is_admin')
        .order('username', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Altera o estado de bloqueio de uma conta de utilizador.
  Future<void> definirBloqueio(String id, bool bloqueado) async {
    await _client.rpc('definir_bloqueio', params: {
      'alvo': id,
      'estado': bloqueado,
    });
  }

  /// Obtém as pontuações mais recentes registadas no jogo.
  Future<List<Map<String, dynamic>>> listarPontuacoes() async {
    final response = await _client
        .from('pontuacoes')
        .select('id, score, criado_em, perfis(username)')
        .order('score', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Remove uma pontuação específica da base de dados.
  Future<void> eliminarPontuacao(int id) async {
    final response =
        await _client.from('pontuacoes').delete().eq('id', id).select();
    final lista = List<Map<String, dynamic>>.from(response);
    if (lista.isEmpty) {
      throw const AuthException(
          'Não foi possível eliminar a pontuação. Permissão recusada.');
    }
  }

  /// Obtém os parâmetros globais de física e bónus do jogo.
  Future<Map<String, dynamic>> obterConfiguracao() async {
    final response = await _client
        .from('configuracoes_jogo')
        .select('boost_moedas, vidas_extra, gravidade')
        .eq('id', 1)
        .single();
    return response;
  }

  /// Atualiza as definições globais de física e bónus no servidor.
  Future<void> atualizarConfiguracao({
    required num boostMoedas,
    required num vidasExtra,
    required num gravidade,
  }) async {
    await _client.from('configuracoes_jogo').update({
      'boost_moedas': boostMoedas,
      'vidas_extra': vidasExtra,
      'gravidade': gravidade,
    }).eq('id', 1);
  }
}
