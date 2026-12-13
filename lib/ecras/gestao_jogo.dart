import 'package:flutter/material.dart';

import '../servicos/servico_admin.dart';
import '../servicos/servico_notificacoes.dart';

/// Painel de administração para moderação de pontuações e parâmetros de jogo.
class GestaoJogo extends StatefulWidget {
  /// Constrói o ecrã de gestão de jogo.
  const GestaoJogo({super.key});

  @override
  State<GestaoJogo> createState() => _GestaoJogoState();
}

class _GestaoJogoState extends State<GestaoJogo> {
  final _servicoAdmin = ServicoAdmin();

  bool _carregandoPontuacoes = true;
  String? _mensagemErroPontuacoes;
  List<Map<String, dynamic>> _pontuacoes = [];

  bool _carregandoJogo = true;
  String? _mensagemErroJogo;
  bool _guardandoJogo = false;
  int _boostMoedas = 1;
  final _vidasController = TextEditingController();
  final _gravidadeController = TextEditingController();

  static const _pinkAccent = Color(0xFFE11D48);

  @override
  void initState() {
    super.initState();
    _carregarPontuacoes();
    _carregarConfiguracaoJogo();
  }

  @override
  void dispose() {
    _vidasController.dispose();
    _gravidadeController.dispose();
    super.dispose();
  }

  /// Lista as pontuações registadas na base de dados para moderação.
  Future<void> _carregarPontuacoes() async {
    setState(() {
      _carregandoPontuacoes = true;
      _mensagemErroPontuacoes = null;
    });

    try {
      final dados = await _servicoAdmin.listarPontuacoes();
      if (mounted) {
        setState(() {
          _pontuacoes = dados;
          _carregandoPontuacoes = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mensagemErroPontuacoes = 'Não foi possível carregar as pontuações.';
          _carregandoPontuacoes = false;
        });
      }
    }
  }

  /// Solicita confirmação e elimina uma pontuação selecionada.
  Future<void> _confirmarEliminarPontuacao(
      int id, String username, int score) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Pontuação'),
        content: Text(
          'Tem a certeza que deseja eliminar a pontuação de $score pts do utilizador "$username"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmado != true) return;

    try {
      await _servicoAdmin.eliminarPontuacao(id);
      if (mounted) {
        setState(() {
          _pontuacoes.removeWhere((p) => p['id'] == id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pontuação eliminada com sucesso.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Não foi possível eliminar a pontuação. Permissão recusada.'),
          ),
        );
      }
    }
  }

  /// Obtém a configuração global de física e bónus no servidor.
  Future<void> _carregarConfiguracaoJogo() async {
    setState(() {
      _carregandoJogo = true;
      _mensagemErroJogo = null;
    });

    try {
      final config = await _servicoAdmin.obterConfiguracao();
      if (mounted) {
        setState(() {
          _boostMoedas =
              (config['boost_moedas'] as num?)?.toInt().clamp(1, 4) ?? 1;
          _vidasController.text = (config['vidas_extra'] ?? 0).toString();
          _gravidadeController.text = (config['gravidade'] ?? 1200).toString();
          _carregandoJogo = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mensagemErroJogo =
              'Não foi possível carregar a configuração do jogo.';
          _carregandoJogo = false;
        });
      }
    }
  }

  /// Guarda os novos parâmetros de física e bónus de moedas.
  Future<void> _guardarConfiguracaoJogo() async {
    final vidas = int.tryParse(_vidasController.text);
    final grav = double.tryParse(_gravidadeController.text);

    if (vidas == null || vidas < 0 || grav == null || grav <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Inserir valores válidos (Vidas >= 0 e Gravidade > 0).',
          ),
        ),
      );
      return;
    }

    setState(() {
      _guardandoJogo = true;
    });

    try {
      await _servicoAdmin.atualizarConfiguracao(
        boostMoedas: _boostMoedas,
        vidasExtra: vidas,
        gravidade: grav,
      );
      if (mounted) {
        setState(() {
          _guardandoJogo = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Configuração do jogo atualizada com sucesso!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _guardandoJogo = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erro ao atualizar a configuração do jogo.'),
          ),
        );
      }
    }
  }

  /// Dispara uma notificação global de teste aos utilizadores.
  Future<void> _testarNotificacao() async {
    try {
      await ServicoNotificacoes().sendTestNotification();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Notificação global enviada e disparada com sucesso!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao testar notificação: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'Administração do Jogo',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
          bottom: TabBar(
            labelColor: isDark ? const Color(0xFFFB7185) : _pinkAccent,
            unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
            indicatorColor: isDark ? const Color(0xFFFB7185) : _pinkAccent,
            tabs: const [
              Tab(icon: Icon(Icons.emoji_events_outlined), text: 'Pontuações'),
              Tab(icon: Icon(Icons.tune_outlined), text: 'Física & Notificações'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPontuacoesTab(),
            _buildJogoTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildPontuacoesTab() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_carregandoPontuacoes) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_mensagemErroPontuacoes != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_mensagemErroPontuacoes!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _carregarPontuacoes,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
    }

    if (_pontuacoes.isEmpty) {
      return RefreshIndicator(
        onRefresh: _carregarPontuacoes,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 100),
            Center(child: Text('Nenhuma pontuação registada.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _carregarPontuacoes,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: _pontuacoes.length,
        itemBuilder: (context, index) {
          final p = _pontuacoes[index];
          final int id = p['id'] as int;
          final int score = p['score'] as int? ?? 0;
          final String username = p['perfis']?['username'] as String? ?? 'Anónimo';
          final String criadoEmRaw = p['criado_em'] as String? ?? '';
          final dataFormatada = criadoEmRaw.length >= 10
              ? criadoEmRaw.substring(0, 10)
              : criadoEmRaw;

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
              ),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isDark ? const Color(0xFF371B24) : const Color(0xFFFFF1F2),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: isDark ? const Color(0xFFFB7185) : _pinkAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                '$username - $score pts',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              subtitle: Text('Data: $dataFormatada',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () =>
                    _confirmarEliminarPontuacao(id, username, score),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildJogoTab() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_carregandoJogo) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_mensagemErroJogo != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_mensagemErroJogo!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _carregarConfiguracaoJogo,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<int>(
            initialValue: _boostMoedas,
            decoration: const InputDecoration(
              labelText: 'Boost de Moedas (1 a 4)',
              border: OutlineInputBorder(),
              helperText:
                  'Multiplicador/Sorte: cada moeda apanhada vale um valor aleatório entre 1 e N moedas.',
            ),
            items: const [
              DropdownMenuItem(
                value: 1,
                child: Text('Nível 1 (sempre 1 moeda)'),
              ),
              DropdownMenuItem(
                value: 2,
                child: Text('Nível 2 (sorteio entre 1 e 2 moedas)'),
              ),
              DropdownMenuItem(
                value: 3,
                child: Text('Nível 3 (sorteio entre 1 e 3 moedas)'),
              ),
              DropdownMenuItem(
                value: 4,
                child: Text('Nível 4 (sorteio entre 1 e 4 moedas)'),
              ),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() => _boostMoedas = val);
              }
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _vidasController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Vidas Extra',
              border: OutlineInputBorder(),
              helperText:
                  'Número de vidas extra antes do Game Over (0 = sem vidas extra, 1 = 1 vida extra com 5s de invencibilidade ao sofrer dano).',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _gravidadeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Gravidade',
              border: OutlineInputBorder(),
              helperText: 'Força da gravidade no pássaro (Exemplo: 1200.0).',
            ),
          ),
          const SizedBox(height: 24),
          _guardandoJogo
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton.icon(
                  onPressed: _guardarConfiguracaoJogo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.save),
                  label: const Text('Guardar Alterações Físicas'),
                ),
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(
                color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black26 : const Color(0x0A000000),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notificações Globais em Tempo Real',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Envia um aviso global de teste para todos os utilizadores ativos e sincroniza instantaneamente.',
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _testarNotificacao,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFFFB7185) : _pinkAccent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.notifications_active_outlined,
                        color: Colors.white),
                    label: const Text(
                      'Testar Notificação Global',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
