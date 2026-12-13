import 'package:flutter/material.dart';

import '../servicos/gestor_loja.dart';
import '../servicos/servico_perfil.dart';
import 'seletor_skins.dart';

/// Ecrã da loja para aquisição de novas skins de pássaros.
class Loja extends StatefulWidget {
  /// Constrói o ecrã da loja de skins.
  const Loja({super.key});

  @override
  State<Loja> createState() => _LojaState();
}

class _LojaState extends State<Loja> {
  final _gestorLoja = GestorLoja();
  final _servicoPerfil = ServicoPerfil();

  int _saldoMoedas = 0;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _inicializarLoja();
  }

  /// Inicializa o catálogo da loja e o saldo do utilizador.
  Future<void> _inicializarLoja() async {
    await _gestorLoja.init();
    await _carregarSaldo();
  }

  /// Carrega o saldo de moedas a partir do perfil no Supabase.
  Future<void> _carregarSaldo() async {
    try {
      final perfil = await _servicoPerfil.obterPerfil().timeout(
            const Duration(seconds: 4),
          );
      final moedas = (perfil['moedas'] as num?)?.toInt() ?? 0;
      if (mounted) {
        setState(() {
          _saldoMoedas = moedas;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  void _voltarParaSkins() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SeletorSkins()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _voltarParaSkins();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _voltarParaSkins,
          ),
          title: Text(
            'Loja de Pássaros',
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
            : Column(
                children: [
                  // Header com saldo de moedas
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    color: theme.colorScheme.surface,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'O teu saldo:',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF371B24)
                                : const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF9F1239)
                                  : const Color(0xFFFDA4AF),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.monetization_on,
                                color: Colors.amber,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$_saldoMoedas moedas',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Grelha de Pássaros Bloqueados (Por Comprar)
                  Expanded(
                    child: ListenableBuilder(
                      listenable: _gestorLoja,
                      builder: (context, _) {
                        final bloqueados = GestorLoja.catalogo
                            .where((p) => !_gestorLoja.estaDesbloqueado(p.id))
                            .toList();

                        if (bloqueados.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.verified_rounded,
                                    size: 64,
                                    color: Color(0xFF10B981),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Já desbloqueaste todos os pássaros disponíveis!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Excelente coleção! Escolhe a skin com que queres jogar no Seletor de Skins.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    onPressed: _voltarParaSkins,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFE11D48),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                    ),
                                    icon: const Icon(Icons.checkroom),
                                    label: const Text(
                                      'Abrir Seletor de Skins',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.82,
                          ),
                          itemCount: bloqueados.length,
                          itemBuilder: (context, index) {
                            final passaro = bloqueados[index];

                            return Container(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.grey.shade800
                                      : const Color(0xFFE5E7EB),
                                  width: 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark
                                        ? Colors.black26
                                        : const Color(0x0A000000),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: Image.asset(
                                        'assets/images/${passaro.assetPath}',
                                        width: 68,
                                        height: 68,
                                        fit: BoxFit.contain,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                          Icons.flutter_dash,
                                          size: 54,
                                          color: Color(0xFFE11D48),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    passaro.nome,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        if (_saldoMoedas < passaro.preco) {
                                          messenger.showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Não tens moedas suficientes!',
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                          return;
                                        }

                                        final sucesso = await _gestorLoja
                                            .comprar(passaro, _saldoMoedas);
                                        if (!mounted) return;
                                        if (sucesso) {
                                          await _carregarSaldo();
                                          if (!mounted) return;
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Compraste ${passaro.nome} com sucesso!',
                                              ),
                                              backgroundColor: Colors.green,
                                            ),
                                          );
                                        }
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(0xFFE11D48),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.monetization_on,
                                        size: 14,
                                        color: Colors.amber,
                                      ),
                                      label: Text(
                                        '${passaro.preco}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
