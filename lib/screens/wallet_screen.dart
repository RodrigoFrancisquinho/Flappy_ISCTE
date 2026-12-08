import 'package:flutter/material.dart';

import '../services/daily_mission_manager.dart';
import '../services/perfil_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _perfilService = PerfilService();
  final _missionManager = DailyMissionManager();

  int _saldoLocal = 0;
  bool _sincronizando = false;
  String? _mensagemErro;
  List<Map<String, dynamic>> _historico = [];

  static const _bgColor = Color(0xFFF8F9FA);
  static const _textColor = Color(0xFF1A1D29);
  static const _subtextColor = Color(0xFF6C757D);
  static const _pinkBg = Color(0xFFFFF1F2);
  static const _pinkBorder = Color(0xFFFDA4AF);
  static const _pinkAccent = Color(0xFFE11D48);

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    final list = await _missionManager.getRecentTransactions();
    if (mounted) {
      setState(() {
        _historico = list;
      });
    }
    await _sincronizarComSupabase();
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
      final moedasSupabase = (perfil['moedas'] as num?)?.toInt() ?? 0;

      if (mounted) {
        setState(() {
          _saldoLocal = moedasSupabase;
          _sincronizando = false;
        });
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
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Carteira de Moedas',
          style: TextStyle(
            color: _textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: _textColor),
        actions: [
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
                : const Icon(Icons.refresh_outlined),
            onPressed: _sincronizando ? null : _sincronizarComSupabase,
            tooltip: 'Sincronizar Saldo',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.shade200, height: 1.0),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_mensagemErro != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Text(
                  _mensagemErro!,
                  style: TextStyle(fontSize: 13, color: Colors.amber.shade900),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Cartão Principal de Saldo
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _pinkBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _pinkBorder, width: 1.0),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x05000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 22,
                        color: _pinkAccent,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Saldo Disponível',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _subtextColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$_saldoLocal',
                        style: const TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.bold,
                          color: _textColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'moedas',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _pinkAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Resumo de Ganhos / Histórico Recente
            const Text(
              'HISTÓRICO RECENTE DE GANHOS',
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
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: const Center(
                  child: Text(
                    'Nenhum histórico de ganhos recente.',
                    style: TextStyle(fontSize: 14, color: _subtextColor),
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
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _pinkBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.add_circle_outline,
                                size: 20,
                                color: _pinkAccent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _textColor,
                                  ),
                                ),
                                if (time.isNotEmpty)
                                  Text(
                                    'Hoje às $time',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: _subtextColor,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '+$amount moedas',
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 28),

            // Secção de Loja de Skins
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      size: 26,
                      color: _subtextColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Loja de Skins',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _textColor,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Em breve — Personaliza o teu jogo',
                        style: TextStyle(
                          fontSize: 13,
                          color: _subtextColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
