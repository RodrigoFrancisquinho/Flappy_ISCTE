import 'package:flutter/material.dart';

import '../services/daily_mission_manager.dart';
import '../services/perfil_service.dart';

class WalletBottomSheet extends StatefulWidget {
  const WalletBottomSheet({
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
      builder: (_) => WalletBottomSheet(
        initialMoedas: initialMoedas,
        onMoedasUpdated: onMoedasUpdated,
      ),
    );
  }

  @override
  State<WalletBottomSheet> createState() => _WalletBottomSheetState();
}

class _WalletBottomSheetState extends State<WalletBottomSheet> {
  final _perfilService = PerfilService();
  final _missionManager = DailyMissionManager();

  late int _saldoLocal;
  bool _sincronizando = false;
  String? _mensagemErro;
  List<Map<String, dynamic>> _historico = [];

  static const _bgColor = Color(0xFFFFFFFF);
  static const _textColor = Color(0xFF1A1D29);
  static const _subtextColor = Color(0xFF6C757D);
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
    final list = await _missionManager.getRecentTransactions();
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
      final perfil = await _perfilService.obterPerfil().timeout(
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
          _mensagemErro = 'Nao foi possivel sincronizar o saldo online.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20.0),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Barra de arrasto
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // A. Cabeçalho
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Carteira',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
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
                      color: _subtextColor,
                      onPressed:
                          _sincronizando ? null : _sincronizarComSupabase,
                      tooltip: 'Atualizar Saldo',
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 22),
                      color: _subtextColor,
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

            // B. Cartão Principal de Saldo
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _pinkBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _pinkBorder, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 20,
                        color: _pinkAccent,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Saldo Disponivel',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _subtextColor,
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
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: _textColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'moedas',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _pinkAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // C. Resumo de Ganhos / Histórico Recente
            const Text(
              'HISTORICO RECENTE',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _subtextColor,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),

            if (_historico.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: const Center(
                  child: Text(
                    'Nenhum historico de ganhos recente.',
                    style: TextStyle(fontSize: 13, color: _subtextColor),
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
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: _pinkBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add_circle_outline,
                                size: 18,
                                color: _pinkAccent,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _textColor,
                                  ),
                                ),
                                if (time.isNotEmpty)
                                  Text(
                                    'Hoje as $time',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: _subtextColor,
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
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '+$amount moedas',
                            style: TextStyle(
                              color: Colors.green.shade700,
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

            // D. Secção de Loja / Skins
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      size: 22,
                      color: _subtextColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Loja de Skins',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textColor,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Em breve — Personaliza o teu jogo',
                        style: TextStyle(
                          fontSize: 12,
                          color: _subtextColor,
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
