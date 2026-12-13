import 'package:flutter/material.dart';

import '../servicos/servico_admin.dart';

/// Painel de gestão de utilizadores e estado de bloqueio de contas.
class GestaoUtilizadores extends StatefulWidget {
  /// Constrói o ecrã de gestão de utilizadores.
  const GestaoUtilizadores({super.key});

  @override
  State<GestaoUtilizadores> createState() => _GestaoUtilizadoresState();
}

class _GestaoUtilizadoresState extends State<GestaoUtilizadores> {
  final _servicoAdmin = ServicoAdmin();

  bool _carregandoUtilizadores = true;
  String? _mensagemErroUtilizadores;
  List<Map<String, dynamic>> _utilizadores = [];

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _filtroStatus = 'Todos';

  static const _navyDark = Color(0xFF0F2C59);

  @override
  void initState() {
    super.initState();
    _carregarUtilizadores();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Lista os utilizadores registados na plataforma.
  Future<void> _carregarUtilizadores() async {
    setState(() {
      _carregandoUtilizadores = true;
      _mensagemErroUtilizadores = null;
    });

    try {
      final dados = await _servicoAdmin.listarUtilizadores();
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

  /// Altera o estado de acesso/bloqueio de um utilizador.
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
      await _servicoAdmin.definirBloqueio(userId, novoEstado);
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

  String _obterIniciais(String username) {
    final clean = username.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) return 'U';
    final parts = clean.split(' ');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    if (clean.length >= 2) {
      return clean.substring(0, 2).toUpperCase();
    }
    return clean[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final totalUsers = _utilizadores.length;
    final blockedUsers =
        _utilizadores.where((u) => u['bloqueado'] == true).length;
    final activeUsers = totalUsers - blockedUsers;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Gestão de Utilizadores',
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
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: _buildBody(totalUsers, activeUsers, blockedUsers),
        ),
      ),
    );
  }

  Widget _buildBody(int total, int active, int blocked) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_carregandoUtilizadores) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_mensagemErroUtilizadores != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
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
        ),
      );
    }

    final filteredUsers = _utilizadores.where((u) {
      final username = (u['username'] as String? ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      final matchesSearch = query.isEmpty || username.contains(query);

      final bool bloqueado = u['bloqueado'] == true;
      bool matchesFilter = true;
      if (_filtroStatus == 'Ativos') {
        matchesFilter = !bloqueado;
      } else if (_filtroStatus == 'Bloqueados') {
        matchesFilter = bloqueado;
      }

      return matchesSearch && matchesFilter;
    }).toList();

    return RefreshIndicator(
      onRefresh: _carregarUtilizadores,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Pesquisar por nome de utilizador...',
                    hintStyle: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant, fontSize: 14),
                    prefixIcon: Icon(Icons.search,
                        color: theme.colorScheme.onSurfaceVariant),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    filled: true,
                    fillColor: isDark ? Colors.grey.shade900 : const Color(0xFFF6F8FA),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Todos', total),
                      const SizedBox(width: 8),
                      _buildFilterChip('Ativos', active),
                      const SizedBox(width: 8),
                      _buildFilterChip('Bloqueados', blocked),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black26 : const Color(0x05000000),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: filteredUsers.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Center(
                      child: Text(
                        'Nenhum utilizador encontrado com os filtros aplicados.',
                        style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 14),
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredUsers.length,
                    separatorBuilder: (context, index) => Divider(
                        height: 1,
                        color: isDark ? Colors.grey.shade800 : Colors.grey.shade100),
                    itemBuilder: (context, index) {
                      final u = filteredUsers[index];
                      final String userId = u['id'] as String;
                      final String username =
                          u['username'] as String? ?? 'Sem nome';
                      final bool bloqueado = u['bloqueado'] == true;
                      final bool isAdmin = u['is_admin'] == true;
                      final iniciais = _obterIniciais(username);

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundColor: _navyDark,
                          child: Text(
                            iniciais,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        title: Text(
                          username,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Text(
                          isAdmin
                              ? 'Administrador do Sistema'
                              : (bloqueado ? 'Conta Bloqueada' : 'Conta Ativa'),
                          style: TextStyle(
                            fontSize: 13,
                            color: isAdmin
                                ? Colors.purple.shade400
                                : (bloqueado
                                    ? Colors.red.shade500
                                    : Colors.green.shade500),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: isAdmin
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.purple.shade500.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: Colors.purple.shade400),
                                ),
                                child: Text(
                                  'Admin',
                                  style: TextStyle(
                                    color: Colors.purple.shade400,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: !bloqueado,
                                  activeThumbColor: Colors.green.shade600,
                                  inactiveThumbColor: Colors.red.shade600,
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
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int count) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = _filtroStatus == label;

    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: isSelected,
      selectedColor: _navyDark,
      backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
      elevation: 0,
      pressElevation: 0,
      side: BorderSide(
        color: isSelected
            ? _navyDark
            : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? Colors.white : theme.colorScheme.onSurface,
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _filtroStatus = label;
          });
        }
      },
    );
  }
}
