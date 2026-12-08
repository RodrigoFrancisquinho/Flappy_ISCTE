import 'package:flutter/material.dart';

class SobrePage extends StatelessWidget {
  const SobrePage({super.key});

  static const _bgColor = Color(0xFFF8F9FA);
  static const _textColor = Color(0xFF1A1D29);
  static const _subtextColor = Color(0xFF6C757D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Sobre o Jogo',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bloco Título do Projeto
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x05000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFFDA4AF)),
                    ),
                    child: const Icon(
                      Icons.flutter_dash,
                      size: 40,
                      color: Color(0xFFE11D48),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Flappy ISCTE',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Versão 1.0.0 • Projeto Flutter & Flame',
                    style: TextStyle(
                      fontSize: 13,
                      color: _subtextColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Enquadramento Académico
            _buildSectionCard(
              title: 'Unidade Curricular',
              content: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Programação Móvel (PROGMOB 2026)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _textColor,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'ISCTE - Instituto Universitário de Lisboa',
                    style: TextStyle(
                      fontSize: 13,
                      color: _subtextColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Equipa de Desenvolvimento
            _buildSectionCard(
              title: 'Equipa de Desenvolvimento',
              content: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rodrigo Francisquinho',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _textColor,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Alexandre Pereira',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _textColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Créditos e Licenças de Recursos
            _buildSectionCard(
              title: 'Créditos de Recursos & Licenças',
              content: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Motor de Jogo:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _textColor,
                    ),
                  ),
                  Text(
                    '• Flame Engine v1.38 (Open Source - Licença MIT)',
                    style: TextStyle(fontSize: 13, color: _subtextColor),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Efeitos Sonoros & Áudio:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _textColor,
                    ),
                  ),
                  Text(
                    '• Flame Audio v2.12\n• Efeitos sonoros Coin.mp3 e Fly.mp3 sob licença Creative Commons Zero (CC0).',
                    style: TextStyle(fontSize: 13, color: _subtextColor),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Backend & Base de Dados:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _textColor,
                    ),
                  ),
                  Text(
                    '• Supabase (Autenticação, PostgreSQL RLS, Realtime & Storage).',
                    style: TextStyle(fontSize: 13, color: _subtextColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required Widget content,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _subtextColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          content,
        ],
      ),
    );
  }
}
