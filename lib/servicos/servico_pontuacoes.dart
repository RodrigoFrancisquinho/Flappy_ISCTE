import 'package:supabase_flutter/supabase_flutter.dart';

class ServicoPontuacoes {
  final SupabaseClient _client = Supabase.instance.client;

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

  Future<List<Map<String, dynamic>>> obterClassificacao() async {
    final response = await _client.from('classificacao').select();
    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>> obterConfiguracaoJogo() async {
    final response = await _client
        .from('configuracoes_jogo')
        .select('boost_moedas, vidas_extra, gravidade')
        .eq('id', 1)
        .single();
    return response;
  }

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
