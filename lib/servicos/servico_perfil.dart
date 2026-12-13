import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Serviço de gestão do perfil de utilizador e saldo de moedas.
class ServicoPerfil {
  final SupabaseClient _client = Supabase.instance.client;

  String? get currentUserId => _client.auth.currentUser?.id;

  /// Obtém os dados do perfil do utilizador autenticado.
  Future<Map<String, dynamic>> obterPerfil() async {
    final userId = currentUserId;
    if (userId == null) {
      throw const AuthException('Utilizador não autenticado.');
    }

    try {
      final response = await _client
          .from('perfis')
          .select('username, imagem_perfil, som_ativo, is_admin, moedas, passaros_desbloqueados, passaro_equipado')
          .eq('id', userId)
          .single();
      return response;
    } catch (_) {
      // Fallback caso as colunas novas ainda não existam na BD
      final response = await _client
          .from('perfis')
          .select('username, imagem_perfil, som_ativo, is_admin, moedas')
          .eq('id', userId)
          .single();
      return response;
    }
  }

  /// Deduz moedas do saldo do utilizador.
  Future<int> descontarMoedas(int valor) async {
    if (valor <= 0) return 0;

    final userId = currentUserId;
    if (userId == null) {
      throw const AuthException('Utilizador não autenticado.');
    }

    try {
      final perfil = await obterPerfil();
      final saldoAtual = (perfil['moedas'] as num?)?.toInt() ?? 0;
      if (saldoAtual < valor) {
        throw const AuthException('Saldo insuficiente.');
      }
      final novoSaldo = saldoAtual - valor;

      await _client.from('perfis').update({
        'moedas': novoSaldo,
      }).eq('id', userId);

      return novoSaldo;
    } catch (e) {
      debugPrint('ERRO SUPABASE DESCONTAR MOEDAS (Service): $e');
      rethrow;
    }
  }

  /// Adiciona moedas ao saldo do utilizador.
  Future<int> adicionarMoedas(int moedasApanhadas) async {
    if (moedasApanhadas <= 0) return 0;

    final userId = currentUserId;
    if (userId == null) {
      throw const AuthException('Utilizador não autenticado.');
    }

    try {
      final perfil = await obterPerfil();
      final saldoAtual = (perfil['moedas'] as num?)?.toInt() ?? 0;
      final novoSaldo = saldoAtual + moedasApanhadas;

      await _client.from('perfis').update({
        'moedas': novoSaldo,
      }).eq('id', userId);

      return novoSaldo;
    } catch (e) {
      debugPrint('ERRO SUPABASE MOEDAS (Service): $e');
      rethrow;
    }
  }

  /// Atualiza o nome de utilizador no perfil.
  Future<void> atualizarUsername(String username) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const AuthException('Utilizador não autenticado.');
    }

    await _client.from('perfis').update({
      'username': username,
    }).eq('id', userId);
  }

  /// Guarda a preferência de áudio no perfil remotos.
  Future<void> atualizarSom(bool ativo) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const AuthException('Utilizador não autenticado.');
    }

    await _client.from('perfis').update({
      'som_ativo': ativo,
    }).eq('id', userId);
  }

  /// Envia a foto de perfil para o armazenamento e atualiza o URL.
  Future<String> atualizarImagem(File ficheiro) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const AuthException('Utilizador não autenticado.');
    }

    final path = '$userId/avatar.jpg';

    await _client.storage.from('avatars').upload(
          path,
          ficheiro,
          fileOptions: const FileOptions(upsert: true),
        );

    final baseUrl = _client.storage.from('avatars').getPublicUrl(path);
    final urlComCache = '$baseUrl?v=${DateTime.now().millisecondsSinceEpoch}';

    await _client.from('perfis').update({
      'imagem_perfil': urlComCache,
    }).eq('id', userId);

    return urlComCache;
  }
}
