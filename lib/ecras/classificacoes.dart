import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../configuracoes.dart';
import '../servicos/servico_pontuacoes.dart';

/// Ecrã de tabela de liderança e pontuações dos jogadores.
class Classificacoes extends StatefulWidget {
  /// Constrói a vista de classificações de pontuação.
  const Classificacoes({super.key});

  @override
  State<Classificacoes> createState() => _ClassificacoesState();
}

class _ClassificacoesState extends State<Classificacoes> {
  final _servicoPontuacoes = ServicoPontuacoes();
  final String? _currentUserId = Supabase.instance.client.auth.currentUser?.id;

  bool _carregando = true;
  String? _mensagemErro;
  List<Map<String, dynamic>> _classificacao = [];

  static const _pinkBg = Color(0xFFFFF1F2);
  static const _pinkBorder = Color(0xFFFDA4AF);
  static const _pinkAccent = Color(0xFFE11D48);

  @override
  void initState() {
    super.initState();
    _carregarClassificacao();
  }

  /// Obtém a tabela de líderes a partir da vista de base de dados.
  Future<void> _carregarClassificacao() async {
    setState(() {
      _carregando = true;
      _mensagemErro = null;
    });

    try {
      final dados = await _servicoPontuacoes.obterClassificacao().timeout(
        const Duration(seconds: 4),
      );
      if (mounted) {
        setState(() {
          _classificacao = dados;
          _carregando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mensagemErro =
              'Não foi possível carregar a classificação. Tenta novamente.';
          _carregando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Classificação',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
              color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
              height: 1.0),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final theme = Theme.of(context);

    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(
          color: _pinkAccent,
        ),
      );
    }

    if (_mensagemErro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Column(
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red.shade600),
                    const SizedBox(height: 12),
                    Text(
                      _mensagemErro!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: Colors.red.shade900),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _carregarClassificacao,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                  foregroundColor: theme.colorScheme.onSurface,
                  elevation: 1,
                  side: BorderSide(color: Colors.grey.shade300),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }

    if (_classificacao.isEmpty) {
      return RefreshIndicator(
        color: _pinkAccent,
        backgroundColor: theme.colorScheme.surface,
        onRefresh: _carregarClassificacao,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            Center(
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhuma pontuação registada ainda.',
                    style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final top3 = _classificacao.take(3).toList();
    final rest = _classificacao.skip(3).toList();

    return RefreshIndicator(
      color: _pinkAccent,
      backgroundColor: theme.colorScheme.surface,
      onRefresh: _carregarClassificacao,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (top3.isNotEmpty) _buildPodium(top3),
          const SizedBox(height: 20.0),
          if (rest.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4.0, bottom: 12.0),
              child: Text(
                'TODOS OS JOGADORES',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            ...rest.asMap().entries.map((entry) {
              final index = entry.key + 4;
              final item = entry.value;
              return _buildListItem(item, index);
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildPodium(List<Map<String, dynamic>> top3) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    Map<String, dynamic>? first = top3.isNotEmpty ? top3[0] : null;
    Map<String, dynamic>? second = top3.length > 1 ? top3[1] : null;
    Map<String, dynamic>? third = top3.length > 2 ? top3[2] : null;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 12.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : const Color(0x0B000000),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (second != null)
            Expanded(child: _buildPodiumCard(second, 2, const Color(0xFF94A3B8), '🥈', 110))
          else
            const Expanded(child: SizedBox()),
          const SizedBox(width: 8),
          if (first != null)
            Expanded(child: _buildPodiumCard(first, 1, const Color(0xFFD97706), '👑 1º', 130))
          else
            const Expanded(child: SizedBox()),
          const SizedBox(width: 8),
          if (third != null)
            Expanded(child: _buildPodiumCard(third, 3, const Color(0xFFB45309), '🥉', 100))
          else
            const Expanded(child: SizedBox()),
        ],
      ),
    );
  }

  Widget _buildPodiumCard(
    Map<String, dynamic> item,
    int rank,
    Color medalColor,
    String badgeText,
    double cardHeight,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final userId = item['user_id'] as String?;
    final username = item['username'] as String? ?? 'Anónimo';
    final imagemPerfil = item['imagem_perfil'] as String?;
    final score = item['melhor_score'] ?? 0;
    final isCurrentUser = userId != null && userId == _currentUserId;

    return Container(
      padding: const EdgeInsets.all(10.0),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? (isDark ? const Color(0xFF371B24) : _pinkBg)
            : (isDark ? Colors.grey.shade900 : Colors.grey.shade50),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: isCurrentUser
              ? (isDark ? const Color(0xFF9F1239) : _pinkBorder)
              : (rank == 1 ? const Color(0xFFFDE68A) : (isDark ? Colors.grey.shade800 : Colors.grey.shade200)),
          width: isCurrentUser ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            badgeText,
            style: TextStyle(
              fontSize: rank == 1 ? 16 : 14,
              fontWeight: FontWeight.bold,
              color: medalColor,
            ),
          ),
          const SizedBox(height: 6),
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(2.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: medalColor, width: 2.0),
                ),
                child: _buildAvatar(imagemPerfil, radius: rank == 1 ? 26 : 22),
              ),
              if (isCurrentUser)
                Positioned(
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFFFB7185) : _pinkAccent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Tu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$score pts',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isCurrentUser ? (isDark ? const Color(0xFFFB7185) : _pinkAccent) : medalColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListItem(Map<String, dynamic> item, int rank) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final userId = item['user_id'] as String?;
    final username = item['username'] as String? ?? 'Anónimo';
    final imagemPerfil = item['imagem_perfil'] as String?;
    final score = item['melhor_score'] ?? 0;
    final isCurrentUser = userId != null && userId == _currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? (isDark ? const Color(0xFF371B24) : _pinkBg)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: isCurrentUser
              ? (isDark ? const Color(0xFF9F1239) : _pinkBorder)
              : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
          width: isCurrentUser ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : const Color(0x05000000),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '#$rank',
                style: TextStyle(
                  fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14,
                  color: isCurrentUser
                      ? (isDark ? const Color(0xFFFB7185) : _pinkAccent)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _buildAvatar(imagemPerfil, radius: 20),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                username,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                  fontSize: 15,
                ),
              ),
            ),
            if (isCurrentUser) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFFFB7185) : _pinkAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Tu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        trailing: Text(
          '$score pts',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: isCurrentUser
                ? (isDark ? const Color(0xFFFB7185) : _pinkAccent)
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(String? url, {required double radius}) {
    final cleanUrl = url?.trim();

    if (cleanUrl == null ||
        cleanUrl.isEmpty ||
        (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://'))) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Colors.grey.shade300,
        child: Icon(
          Icons.person,
          size: radius * 1.2,
          color: Colors.grey.shade700,
        ),
      );
    }

    final sessionToken =
        Supabase.instance.client.auth.currentSession?.accessToken;
    final headers = <String, String>{
      'apikey': ConfiguracoesSupabase.anonKey,
      if (sessionToken != null) 'Authorization': 'Bearer $sessionToken',
    };

    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey.shade300,
      foregroundImage: NetworkImage(
        cleanUrl,
        headers: headers,
      ),
      onForegroundImageError: (exception, stackTrace) {},
      child: Icon(
        Icons.person,
        size: radius * 1.2,
        color: Colors.grey.shade700,
      ),
    );
  }
}
