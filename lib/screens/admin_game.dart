import 'package:flutter/material.dart';

import '../services/admin_service.dart';
import '../services/notification_service.dart';

class AdminGamePage extends StatefulWidget {
  const AdminGamePage({super.key});

  @override
  State<AdminGamePage> createState() => _AdminGamePageState();
}

class _AdminGamePageState extends State<AdminGamePage> {
  final _adminService = AdminService();

  // Pontuações
  bool _carregandoPontuacoes = true;
  String? _mensagemErroPontuacoes;
  List<Map<String, dynamic>> _pontuacoes = [];

  // Parâmetros do Jogo
  bool _carregandoJogo = true;
  String? _mensagemErroJogo;
  bool _guardandoJogo = false;
  int _boostMoedas = 1;
  final _vidasController = TextEditingController();
  final _gravidadeController = TextEditingController();

  static const _bgColor = Color(0xFFF8F9FA);
  static const _textColor = Color(0xFF1A1D29);
  static const _subtextColor = Color(0xFF6C757D);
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

  // --- LÓGICA DE PONTUAÇÕES ---
  Future<void> _carregarPontuacoes() async {
    setState(() {
      _carregandoPontuacoes = true;
      _mensagemErroPontuacoes = null;
    });

    try {
      final dados = await _adminService.listarPontuacoes();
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
      await _adminService.eliminarPontuacao(id);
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

  // --- LÓGICA DE JOGO ---
  Future<void> _carregarConfiguracaoJogo() async {
    setState(() {
      _carregandoJogo = true;
      _mensagemErroJogo = null;
    });

    try {
      final config = await _adminService.obterConfiguracao();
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
      await _adminService.atualizarConfiguracao(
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

  Future<void> _testarNotificacao() async {
    try {
      await NotificationService().sendTestNotification();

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
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Administração do Jogo',
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: const IconThemeData(color: _textColor),
          bottom: TabBar(
            labelColor: _pinkAccent,
            unselectedLabelColor: _subtextColor,
            indicatorColor: _pinkAccent,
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
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _pinkAccent.withValues(alpha: 0.1),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                      color: _pinkAccent, fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(
                '$username - $score pts',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _textColor,
                ),
              ),
              subtitle: Text('Data: $dataFormatada',
                  style: const TextStyle(color: _subtextColor)),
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
                    backgroundColor: _textColor,
                    foregroundColor: Colors.white,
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
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: const Color(0xFFE5E7EB), width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Notificações Globais em Tempo Real',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Envia um aviso global de teste para todos os utilizadores ativos e sincroniza instantaneamente.',
                  style: TextStyle(
                    fontSize: 13,
                    color: _subtextColor,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _testarNotificacao,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pinkAccent,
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
