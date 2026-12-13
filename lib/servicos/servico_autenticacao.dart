import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Serviço de autenticação e gestão de sessões via Supabase Auth.
class ServicoAutenticacao {
  final SupabaseClient _client = Supabase.instance.client;

  /// Regista um novo utilizador verificando a unicidade do nome.
  Future<AuthResponse> registar({
    required String email,
    required String password,
    required String username,
  }) async {
    // 1. Verificar na tabela perfis se o username já existe antes do signUp
    try {
      final existente = await _client
          .from('perfis')
          .select('id')
          .eq('username', username)
          .maybeSingle();

      if (existente != null) {
        throw const AuthException(
            'Este nome de utilizador já está a ser utilizado.');
      }
    } on AuthException {
      rethrow;
    } catch (_) {}

    // 2. Chamar signUp com tradução de erros
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'username': username},
      );
      return response;
    } on AuthException catch (e) {
      throw AuthException(_traduzirErroAuth(e.message));
    } catch (e) {
      throw const AuthException(
          'Erro ao criar conta. Verifica a tua ligação à Internet.');
    }
  }

  /// Autentica o utilizador e valida se a conta não está bloqueada.
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final userId = response.user?.id;
      if (userId != null) {
        final perfil = await _client
            .from('perfis')
            .select('bloqueado')
            .eq('id', userId)
            .single();

        if (perfil['bloqueado'] == true) {
          await _client.auth.signOut();
          throw const AuthException('Esta conta está bloqueada.');
        }
      }

      return response;
    } on AuthException catch (e) {
      throw AuthException(_traduzirErroLogin(e.message));
    } catch (e) {
      throw const AuthException(
          'Não foi possível iniciar sessão. Verifica a tua ligação à Internet.');
    }
  }

  static String _traduzirErroAuth(String message) {
    final msgLower = message.toLowerCase();
    if (msgLower.contains('user already registered') ||
        msgLower.contains('already registered') ||
        msgLower.contains('already exists')) {
      return 'Já existe uma conta associada a este endereço de e-mail.';
    }
    if (msgLower.contains('password should be') ||
        msgLower.contains('weak password') ||
        msgLower.contains('at least 6 characters')) {
      return 'A palavra-passe é muito fraca. Deve ter pelo menos 6 caracteres.';
    }
    if (msgLower.contains('database error saving new user') ||
        msgLower.contains('duplicate key value') ||
        msgLower.contains('unique constraint')) {
      return 'Este nome de utilizador já se encontra registado.';
    }
    if (msgLower.contains('invalid email') ||
        msgLower.contains('unable to validate email')) {
      return 'Por favor introduz um endereço de e-mail válido.';
    }
    if (msgLower.contains('network') || msgLower.contains('failed to fetch')) {
      return 'Erro de ligação à rede. Tenta novamente.';
    }
    return message.contains('{') ? 'Não foi possível criar a conta. Tenta novamente.' : message;
  }

  static String _traduzirErroLogin(String message) {
    final msgLower = message.toLowerCase();
    if (msgLower.contains('invalid login credentials') ||
        msgLower.contains('invalid_credentials') ||
        msgLower.contains('wrong password')) {
      return 'E-mail ou palavra-passe incorretos.';
    }
    if (msgLower.contains('email not confirmed')) {
      return 'Por favor confirma o teu e-mail antes de iniciar sessão.';
    }
    if (msgLower.contains('esta conta está bloqueada')) {
      return 'Esta conta está bloqueada por um administrador.';
    }
    if (msgLower.contains('network') || msgLower.contains('failed to fetch')) {
      return 'Erro de ligação à rede. Verifica a tua Internet.';
    }
    return message.contains('{') ? 'Erro ao iniciar sessão. Tenta novamente.' : message;
  }

  /// Termina a sessão do utilizador atualmente autenticado.
  Future<void> logout() async {
    await _client.auth.signOut();
  }

  /// Envia um e-mail de redefinição de palavra-passe.
  Future<void> recuperarPalavraPasse(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email,
        redirectTo: kIsWeb ? 'http://localhost:3000/' : 'flappyiscte://callback/',
      );
    } on AuthException catch (e) {
      throw Exception('Erro ao recuperar palavra-passe: ${e.message}');
    } catch (e) {
      throw Exception('Não foi possível enviar o e-mail de recuperação. Tenta novamente.');
    }
  }
}
