import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:teste/config.dart';
import 'package:teste/screens/sobre.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
    } catch (_) {}
  });

  group('Testes de Widget - Flappy ISCTE', () {
    testWidgets('1. Renderização do Ecrã Sobre (SobrePage)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SobrePage(),
        ),
      );

      expect(find.text('Sobre o Jogo'), findsOneWidget);
      expect(find.text('Flappy ISCTE'), findsOneWidget);
      expect(find.text('Programação Móvel (PROGMOB 2026)'), findsOneWidget);
      expect(
          find.text('ISCTE - Instituto Universitário de Lisboa'), findsOneWidget);
    });

    testWidgets('2. Renderização de Elementos no Ecrã Sobre',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SobrePage(),
        ),
      );

      expect(find.byIcon(Icons.flutter_dash), findsOneWidget);
      expect(find.text('EQUIPA DE DESENVOLVIMENTO'), findsOneWidget);
      expect(find.text('CRÉDITOS DE RECURSOS & LICENÇAS'), findsOneWidget);
    });
  });
}
