import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gestor do tema visual da aplicação (Claro, Escuro ou Sistema).
class GestorTema extends ChangeNotifier {
  static final GestorTema _instance = GestorTema._internal();
  factory GestorTema() => _instance;
  GestorTema._internal();

  ThemeMode _themeMode = ThemeMode.system;
  bool _initialized = false;

  ThemeMode get themeMode => _themeMode;

  /// Inicializa a preferência de tema guardada.
  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final modoSalvo = prefs.getString('tema_modo') ?? 'system';
    _themeMode = _converterStringParaModo(modoSalvo);
    _initialized = true;
    notifyListeners();
  }

  /// Atualiza e persiste o modo de tema selecionado.
  Future<void> alterarModoTema(ThemeMode novoModo) async {
    if (_themeMode == novoModo) return;
    _themeMode = novoModo;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tema_modo', _converterModoParaString(novoModo));
  }

  ThemeMode _converterStringParaModo(String valor) {
    switch (valor) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  String _converterModoParaString(ThemeMode modo) {
    switch (modo) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
