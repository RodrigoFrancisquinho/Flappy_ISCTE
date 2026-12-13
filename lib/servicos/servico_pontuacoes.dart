import 'package:supabase_flutter/supabase_flutter.dart';

/// Serviço de persistência e consulta de pontuações e classificações.
class ServicoPontuacoes {
  final SupabaseClient _client = Supabase.instance.client;

  /// Regista a pontuação de uma partida concluída.
  Future<void> guardarPontuacao(int score) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Utilizador não autenticado.');
    }

    await _client.from('pontuacoes').insert({
      'user_id': userId,
      'score': score,
    });
  }

  /// Obtém a tabela de pontuações máximas dos jogadores.
  Future<List<Map<String, dynamic>>> obterClassificacao() async {
    final response = await _client.from('classificacao').select();
    return List<Map<String, dynamic>>.from(response);
  }

  /// Obtém as definições globais de jogo configuradas pelo admin.
  Future<Map<String, dynamic>> obterConfiguracaoJogo() async {
    final response = await _client
        .from('configuracoes_jogo')
        .select('boost_moedas, vidas_extra, gravidade')
        .eq('id', 1)
        .single();
    return response;
  }

  /// Retorna a melhor pontuação pessoal do utilizador ativo.
  Future<int> obterMelhorPontuacao() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 0;

    try {
      final response = await _client
          .from('pontuacoes')
          .select('score')
          .eq('user_id', userId)
          .order('score', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response != null && response['score'] != null) {
        return (response['score'] as num).toInt();
      }
    } catch (_) {}
    return 0;
  }
}
