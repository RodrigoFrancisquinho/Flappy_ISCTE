import 'package:flutter/material.dart';
import '../servicos/gestor_conquistas.dart';

/// Ecrã de conquistas e progresso de proezas do jogo.
class Conquistas extends StatefulWidget {
  /// Constrói o ecrã de conquistas.
  const Conquistas({super.key});

  @override
  State<Conquistas> createState() => _ConquistasState();
}

class _ConquistasState extends State<Conquistas> {
  final _gestorConquistas = GestorConquistas();
  String _filtroSelecionado = 'Todas';
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  /// Inicializa o gestor de conquistas e atualiza a interface.
  Future<void> _inicializar() async {
    await _gestorConquistas.init();
    if (mounted) {
      setState(() {
        _carregando = false;
      });
    }
  }

  Color _corEscalao(EscalaoConquista escalao, bool isDark) {
    switch (escalao) {
      case EscalaoConquista.bronze:
        return isDark ? const Color(0xFFD97706) : const Color(0xFFB45309);
      case EscalaoConquista.prata:
        return isDark ? const Color(0xFF9CA3AF) : const Color(0xFF4B5563);
      case EscalaoConquista.ouro:
        return isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
      case EscalaoConquista.extremo:
        return isDark ? const Color(0xFFA855F7) : const Color(0xFF7E22CE);
    }
  }

  String _nomeEscalao(EscalaoConquista escalao) {
    switch (escalao) {
      case EscalaoConquista.bronze:
        return 'Bronze';
      case EscalaoConquista.prata:
        return 'Prata';
      case EscalaoConquista.ouro:
        return 'Ouro';
      case EscalaoConquista.extremo:
        return 'Extremo';
    }
  }

  IconData _iconeEscalao(EscalaoConquista escalao) {
    switch (escalao) {
      case EscalaoConquista.bronze:
        return Icons.military_tech_outlined;
      case EscalaoConquista.prata:
        return Icons.stars_outlined;
      case EscalaoConquista.ouro:
        return Icons.workspace_premium;
      case EscalaoConquista.extremo:
        return Icons.local_fire_department;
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
          'Conquistas',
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
            height: 1.0,
          ),
        ),
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : ListenableBuilder(
              listenable: _gestorConquistas,
              builder: (context, _) {
                final total = _gestorConquistas.conquistas.length;
                final unlocked = _gestorConquistas.desbloqueadasCount;
                final percent = total > 0 ? unlocked / total : 0.0;

                final listaFiltrada = _gestorConquistas.conquistas.where((c) {
                  if (_filtroSelecionado == 'Todas') return true;
                  return _nomeEscalao(c.escalao) == _filtroSelecionado;
                }).toList();

                return Column(
                  children: [
                    // Header de Progresso Geral (Responsivo)
                    Container(
                      padding: const EdgeInsets.all(20),
                      color: theme.colorScheme.surface,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Progresso Geral',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF371B24)
                                        : const Color(0xFFFFF1F2),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isDark
                                          ? const Color(0xFF9F1239)
                                          : const Color(0xFFFDA4AF),
                                    ),
                                  ),
                                  child: Text(
                                    '$unlocked / $total Desbloqueadas',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? const Color(0xFFFB7185)
                                          : const Color(0xFFE11D48),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: percent,
                              minHeight: 10,
                              backgroundColor: isDark
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade200,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFE11D48),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Barra de Filtros com Scroll Horizontal
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          'Todas',
                          'Bronze',
                          'Prata',
                          'Ouro',
                          'Extremo',
                        ].map((filtro) {
                          final selecionado = _filtroSelecionado == filtro;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(filtro),
                              selected: selecionado,
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _filtroSelecionado = filtro;
                                  });
                                }
                              },
                              selectedColor: const Color(0xFFE11D48),
                              labelStyle: TextStyle(
                                color: selecionado
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                                fontWeight: selecionado
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              backgroundColor: theme.colorScheme.surface,
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    // Lista de Conquistas
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: listaFiltrada.length,
                        itemBuilder: (context, index) {
                          final c = listaFiltrada[index];
                          final isExtremo = c.escalao == EscalaoConquista.extremo;
                          final corEscalao = _corEscalao(c.escalao, isDark);
                          final progressoTexto =
                              _gestorConquistas.obterTextoProgresso(c);
                          final progressoValor =
                              _gestorConquistas.obterPercentagemProgresso(c);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: c.desbloqueada
                                    ? (isExtremo
                                        ? const Color(0xFF9333EA)
                                        : const Color(0xFFE11D48))
                                    : (isDark
                                        ? Colors.grey.shade800
                                        : const Color(0xFFE5E7EB)),
                                width: isExtremo && c.desbloqueada ? 2.0 : 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark
                                      ? Colors.black26
                                      : const Color(0x0A000000),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Ícone de Medalha/Badge
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: c.desbloqueada
                                        ? (isExtremo
                                            ? const Color(0xFF9333EA).withValues(alpha: 0.15)
                                            : corEscalao.withValues(alpha: 0.15))
                                        : (isDark
                                            ? Colors.grey.shade800
                                            : Colors.grey.shade200),
                                    shape: BoxShape.circle,
                                    border: isExtremo && c.desbloqueada
                                        ? Border.all(
                                            color: const Color(0xFF9333EA),
                                            width: 1.5,
                                          )
                                        : null,
                                  ),
                                  child: Icon(
                                    _iconeEscalao(c.escalao),
                                    size: 26,
                                    color: c.desbloqueada
                                        ? (isExtremo
                                            ? const Color(0xFF9333EA)
                                            : corEscalao)
                                        : Colors.grey,
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // Detalhes da Conquista
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              c.titulo,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: c.desbloqueada
                                                    ? theme
                                                        .colorScheme.onSurface
                                                    : theme.colorScheme
                                                        .onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: corEscalao
                                                  .withValues(alpha: 0.15),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              _nomeEscalao(c.escalao),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: corEscalao,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        c.descricao,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 10),

                                      // Barra e Valor de Progresso
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: progressoValor,
                                                minHeight: 6,
                                                backgroundColor: isDark
                                                    ? Colors.grey.shade800
                                                    : Colors.grey.shade200,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                        Color>(
                                                  c.desbloqueada
                                                      ? Colors.green.shade500
                                                      : (isExtremo
                                                          ? const Color(0xFF9333EA)
                                                          : const Color(0xFFE11D48)),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            progressoTexto,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: c.desbloqueada
                                                  ? Colors.green.shade500
                                                  : theme.colorScheme
                                                      .onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
