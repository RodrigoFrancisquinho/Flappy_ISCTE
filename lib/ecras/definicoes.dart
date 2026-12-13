import 'dart:io';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../jogo.dart';
import '../servicos/gestor_tema.dart';
import '../servicos/servico_autenticacao.dart';
import '../servicos/servico_perfil.dart';
import 'iniciar_sessao.dart';
import 'seletor_skins.dart';
import 'sobre.dart';

/// Ecrã de definições de perfil, preferências de som e tema.
class Definicoes extends StatefulWidget {
  /// Constrói o ecrã de definições do utilizador.
  const Definicoes({super.key});

  @override
  State<Definicoes> createState() => _DefinicoesState();
}

class _DefinicoesState extends State<Definicoes> {
  final _servicoPerfil = ServicoPerfil();
  final _servicoAutenticacao = ServicoAutenticacao();
  final _gestorTema = GestorTema();
  final _usernameController = TextEditingController();
  final _picker = ImagePicker();

  bool _carregandoInicial = true;
  String? _mensagemErroInicial;

  bool _carregandoImagem = false;
  bool _carregandoUsername = false;
  String? _mensagemErroUsername;
  String? _imagemPerfilUrl;
  bool _somAtivo = true;

  @override
  void initState() {
    super.initState();
    _carregarPerfil();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  /// Carrega as informações do perfil do utilizador ativo.
  Future<void> _carregarPerfil() async {
    setState(() {
      _carregandoInicial = true;
      _mensagemErroInicial = null;
    });

    try {
      final dados = await _servicoPerfil.obterPerfil();
      if (mounted) {
        setState(() {
          _usernameController.text = dados['username'] as String? ?? '';
          _imagemPerfilUrl = dados['imagem_perfil'] as String?;
          _somAtivo = dados['som_ativo'] as bool? ?? true;
          FlappyGame.somAtivo = _somAtivo;
          _carregandoInicial = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mensagemErroInicial =
              'Não foi possível carregar o perfil. Tenta novamente.';
          _carregandoInicial = false;
        });
      }
    }
  }

  Future<void> _mostrarOpcoesImagem() async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeria'),
              onTap: () {
                Navigator.of(ctx).pop();
                _selecionarEUploadImagem(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Câmara'),
              onTap: () {
                Navigator.of(ctx).pop();
                _selecionarEUploadImagem(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Seleciona e carrega a nova imagem de perfil no Supabase Storage.
  Future<void> _selecionarEUploadImagem(ImageSource origem) async {
    try {
      final ficheiroSelecionado = await _picker.pickImage(
        source: origem,
        maxWidth: 512,
        imageQuality: 80,
      );

      if (ficheiroSelecionado == null) return;

      setState(() {
        _carregandoImagem = true;
      });

      final novaUrl = await _servicoPerfil.atualizarImagem(
        File(ficheiroSelecionado.path),
      );

      if (mounted) {
        setState(() {
          _imagemPerfilUrl = novaUrl;
          _carregandoImagem = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imagem de perfil atualizada!')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _carregandoImagem = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível carregar a imagem. Tenta novamente.'),
          ),
        );
      }
    }
  }

  /// Atualiza o nome de utilizador no perfil remoto.
  Future<void> _guardarUsername() async {
    final novoUsername = _usernameController.text.trim();
    if (novoUsername.length < 3 || novoUsername.length > 20) {
      setState(() {
        _mensagemErroUsername =
            'O nome de utilizador deve ter entre 3 e 20 caracteres.';
      });
      return;
    }

    setState(() {
      _carregandoUsername = true;
      _mensagemErroUsername = null;
    });

    try {
      await _servicoPerfil.atualizarUsername(novoUsername);
      if (mounted) {
        setState(() {
          _carregandoUsername = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nome de utilizador atualizado com sucesso!'),
          ),
        );
      }
    } on PostgrestException catch (e) {
      if (mounted) {
        setState(() {
          _carregandoUsername = false;
          if (e.code == '23505') {
            _mensagemErroUsername = 'Esse nome já está em uso.';
          } else {
            _mensagemErroUsername =
                'Erro ao atualizar nome. Tenta novamente.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _carregandoUsername = false;
          _mensagemErroUsername =
              'Erro ao atualizar nome. Tenta novamente.';
        });
      }
    }
  }

  /// Altera o estado global de reprodução de efeitos sonoros.
  Future<void> _alterarSom(bool novoValor) async {
    final valorAntigo = _somAtivo;
    setState(() {
      _somAtivo = novoValor;
      FlappyGame.somAtivo = novoValor;
    });

    if (!novoValor) {
      try {
        FlameAudio.bgm.stop();
      } catch (_) {}
    }

    try {
      await _servicoPerfil.atualizarSom(novoValor);
    } catch (e) {
      if (mounted) {
        setState(() {
          _somAtivo = valorAntigo;
          FlappyGame.somAtivo = valorAntigo;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível guardar a preferência de som.'),
          ),
        );
      }
    }
  }

  /// Efetua o encerramento de sessão e navega para o ecrã de login.
  Future<void> _logout() async {
    await _servicoAutenticacao.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const IniciarSessao()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Definições'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_carregandoInicial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_mensagemErroInicial != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _mensagemErroInicial!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _carregarPerfil,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: _carregandoImagem ? null : _mostrarOpcoesImagem,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 54,
                  backgroundImage: _imagemPerfilUrl != null &&
                          _imagemPerfilUrl!.isNotEmpty
                      ? NetworkImage(_imagemPerfilUrl!)
                      : null,
                  child: (_imagemPerfilUrl == null || _imagemPerfilUrl!.isEmpty)
                      ? const Icon(Icons.person, size: 54)
                      : null,
                ),
                if (_carregandoImagem)
                  const CircularProgressIndicator(color: Colors.white),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: const Icon(
                      Icons.camera_alt,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Toca para alterar a foto',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 32),

          if (_mensagemErroUsername != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                _mensagemErroUsername!,
                style: TextStyle(color: Colors.red.shade900),
              ),
            ),
            const SizedBox(height: 16),
          ],

          TextField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'Nome de utilizador',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: _carregandoUsername
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _guardarUsername,
                    child: const Text('Guardar Nome'),
                  ),
          ),
          const SizedBox(height: 24),
          const Divider(),

          // --- SELETOR DE TEMA DA APLICAÇÃO (DARK MODE) ---
          ListenableBuilder(
            listenable: _gestorTema,
            builder: (context, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      'TEMA DA APLICAÇÃO',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Claro'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Escuro'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('Sistema'),
                        icon: Icon(Icons.settings_brightness_outlined),
                      ),
                    ],
                    selected: {_gestorTema.themeMode},
                    onSelectionChanged: (novaSelecao) {
                      if (novaSelecao.isNotEmpty) {
                        _gestorTema.alterarModoTema(novaSelecao.first);
                      }
                    },
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const Divider(),

          SwitchListTile(
            title: const Text('Efeitos Sonoros'),
            subtitle: const Text('Ativar ou desativar os sons do jogo'),
            value: _somAtivo,
            onChanged: _alterarSom,
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.checkroom_outlined),
            title: const Text('Seletor de Skins'),
            subtitle: const Text('Escolhe a skin do pássaro para jogar'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SeletorSkins()),
              );
            },
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: const Text('Sobre o Jogo'),
            subtitle: const Text('Versão, equipa e créditos de recursos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const Sobre()),
              );
            },
          ),
          const Divider(),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _logout,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Terminar sessão'),
            ),
          ),
        ],
      ),
    );
  }
}
