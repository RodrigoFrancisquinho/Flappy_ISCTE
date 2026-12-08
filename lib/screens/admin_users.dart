import 'package:flutter/material.dart';

import '../services/admin_service.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _adminService = AdminService();

  bool _carregandoUtilizadores = true;
  String? _mensagemErroUtilizadores;
  List<Map<String, dynamic>> _utilizadores = [];

  static const _bgColor = Color(0xFFF8F9FA);
  static const _textColor = Color(0xFF1A1D29);
  static const _subtextColor = Color(0xFF6C757D);

  @override
  void initState() {
    super.initState();
    _carregarUtilizadores();
  }

  Future<void> _carregarUtilizadores() async {
    setState(() {
      _carregandoUtilizadores = true;
      _mensagemErroUtilizadores = null;
    });

    try {
      final dados = await _adminService.listarUtilizadores();
      if (mounted) {
        setState(() {
          _utilizadores = dados;
          _carregandoUtilizadores = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mensagemErroUtilizadores =
              'Não foi possível carregar os utilizadores.';
          _carregandoUtilizadores = false;
        });
      }
    }
  }

  Future<void> _confirmarBloqueio(
      String userId, String username, bool estadoAtual) async {
    final novoEstado = !estadoAtual;
    final acaoTexto = novoEstado ? 'bloquear' : 'desbloquear';

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${novoEstado ? 'Bloquear' : 'Desbloquear'} Utilizador'),
        content: Text(
          'Tem a certeza que deseja $acaoTexto o utilizador "$username"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: novoEstado ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
            ),
            child: Text(novoEstado ? 'Bloquear' : 'Desbloquear'),
          ),
        ],
      ),
    );

    if (confirmado != true) return;

    try {
      await _adminService.definirBloqueio(userId, novoEstado);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Utilizador $username ${novoEstado ? 'bloqueado' : 'desbloqueado'} com sucesso.',
            ),
          ),
        );
        _carregarUtilizadores();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível alterar o estado do utilizador.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalUsers = _utilizadores.length;
    final blockedUsers =
        _utilizadores.where((u) => u['bloqueado'] == true).length;
    final activeUsers = totalUsers - blockedUsers;

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Gestão de Utilizadores',
          style: TextStyle(
            color: _textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: _textColor),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.shade200, height: 1.0),
        ),
      ),
      body: _buildBody(totalUsers, activeUsers, blockedUsers),
    );
  }

  Widget _buildBody(int total, int active, int blocked) {
    if (_carregandoUtilizadores) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_mensagemErroUtilizadores != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_mensagemErroUtilizadores!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _carregarUtilizadores,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Painel de Métricas de Utilizadores
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              _buildMetricCard('Total', '$total', Colors.blue),
              const SizedBox(width: 8),
              _buildMetricCard('Ativos', '$active', Colors.green),
              const SizedBox(width: 8),
              _buildMetricCard('Bloqueados', '$blocked', Colors.red),
            ],
          ),
        ),
        const Divider(height: 1),

        // Lista de Utilizadores
        Expanded(
          child: _utilizadores.isEmpty
              ? RefreshIndicator(
                  onRefresh: _carregarUtilizadores,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 100),
                      Center(child: Text('Nenhum utilizador encontrado.')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _carregarUtilizadores,
                  child: ListView.builder(
                    itemCount: _utilizadores.length,
                    itemBuilder: (context, index) {
                      final u = _utilizadores[index];
                      final String userId = u['id'] as String;
                      final String username = u['username'] as String? ?? 'Sem nome';
                      final bool bloqueado = u['bloqueado'] == true;
                      final bool isAdmin = u['is_admin'] == true;

                      return Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: ListTile(
                          leading: Icon(
                            isAdmin
                                ? Icons.admin_panel_settings
                                : Icons.person_outline,
                            color: isAdmin ? Colors.purple : _subtextColor,
                          ),
                          title: Text(
                            username,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _textColor,
                            ),
                          ),
                          subtitle: Text(
                            isAdmin
                                ? 'Administrador'
                                : (bloqueado ? 'Bloqueado' : 'Conta Ativa'),
                            style: TextStyle(
                              color: bloqueado ? Colors.red : Colors.green,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          trailing: isAdmin
                              ? const Chip(label: Text('Admin'))
                              : Switch(
                                  value: !bloqueado,
                                  activeThumbColor: Colors.green,
                                  inactiveThumbColor: Colors.red,
                                  onChanged: (novoEstadoAtivo) {
                                    _confirmarBloqueio(
                                        userId, username, bloqueado);
                                  },
                                ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
