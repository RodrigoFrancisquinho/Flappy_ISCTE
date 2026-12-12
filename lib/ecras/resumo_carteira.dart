import 'package:flutter/material.dart';

import '../servicos/gestor_missoes_diarias.dart';
import '../servicos/servico_perfil.dart';

class ResumoCarteira extends StatefulWidget {
  const ResumoCarteira({
    super.key,
    required this.initialMoedas,
    this.onMoedasUpdated,
  });

  final int initialMoedas;
  final ValueChanged<int>? onMoedasUpdated;

  static void show(
    BuildContext context, {
    required int initialMoedas,
    ValueChanged<int>? onMoedasUpdated,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ResumoCarteira(
        initialMoedas: initialMoedas,
        onMoedasUpdated: onMoedasUpdated,
      ),
    );
  }

  @override
  State<ResumoCarteira> createState() => _ResumoCarteiraState();
}

class _ResumoCarteiraState extends State<ResumoCarteira> {
  final _servicoPerfil = ServicoPerfil();
  final _gestor = GestorMissoesDiarias();

  late int _saldoLocal;
  bool _sincronizando = false;
  String? _mensagemErro;
  List<Map<String, dynamic>> _historico = [];

  static const _pinkBg = Color(0xFFFFF1F2);
  static const _pinkBorder = Color(0xFFFDA4AF);
  static const _pinkAccent = Color(0xFFE11D48);

  @override
  void initState() {
    super.initState();
    _saldoLocal = widget.initialMoedas;
    _carregarHistoricoLocal();
    _sincronizarComSupabase();
  }

  Future<void> _carregarHistoricoLocal() async {
    final list = await _gestor.getRecentTransactions();
    if (mounted) {
      setState(() {
        _historico = list;
      });
    }
  }

  Future<void> _sincronizarComSupabase() async {
    setState(() {
      _sincronizando = true;
      _mensagemErro = null;
    });

    try {
      final perfil = await _servicoPerfil.obterPerfil().timeout(
        const Duration(seconds: 4),
      );
      final moedasSupabase = (perfil['moedas'] as num?)?.toInt() ?? _saldoLocal;

      if (mounted) {
        setState(() {
          _saldoLocal = moedasSupabase;
          _sincronizando = false;
        });
        widget.onMoedasUpdated?.call(moedasSupabase);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sincronizando = false;
          _mensagemErro = 'Não foi possível sincronizar o saldo online.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20.0),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Carteira',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: _sincronizando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _pinkAccent,
                              ),
                            )
                          : const Icon(Icons.refresh_outlined, size: 22),
                      color: theme.colorScheme.onSurfaceVariant,
                      onPressed:
                          _sincronizando ? null : _sincronizarComSupabase,
                      tooltip: 'Atualizar Saldo',
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 22),
                      color: theme.colorScheme.onSurfaceVariant,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_mensagemErro != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Text(
                  _mensagemErro!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF371B24) : _pinkBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF9F1239) : _pinkBorder,
                  width: 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 20,
                        color: isDark ? const Color(0xFFFB7185) : _pinkAccent,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Saldo Disponível',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$_saldoLocal',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'moedas',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFFFB7185) : _pinkAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'HISTÓRICO RECENTE',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            if (_historico.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade900 : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Center(
                  child: Text(
                    'Nenhum histórico de ganhos recente.',
                    style: TextStyle(
                        fontSize: 13, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            else
              Column(
                children: _historico.map((tx) {
                  final title = tx['title'] as String? ?? 'Ganhos';
                  final amount = tx['amount'] as int? ?? 0;
                  final time = tx['time'] as String? ?? '';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF371B24) : _pinkBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.add_circle_outline,
                                size: 18,
                                color: isDark ? const Color(0xFFFB7185) : _pinkAccent,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                if (time.isNotEmpty)
                                  Text(
                                    'Hoje às $time',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.green.shade900.withValues(alpha: 0.3) : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '+$amount moedas',
                            style: TextStyle(
                              color: Colors.green.shade500,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade900 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? Colors.grey.shade800 : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Icon(
                      Icons.storefront_outlined,
                      size: 22,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Loja de Skins',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Em breve — Personaliza o teu jogo',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
