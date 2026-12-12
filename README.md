# Flappy ISCTE — Projeto de Programação Móvel 2026

**Flappy ISCTE** é uma aplicação móvel desenvolvida em **Flutter** com o motor de jogo **Flame**, integrada com backend **Supabase** (Autenticação, Base de Dados PostgreSQL, Storage e Realtime), suporte a notificações locais nativas e **Dark Mode** integral.

Este projeto foi desenvolvido no âmbito da Unidade Curricular de **Programação Móvel (PROGMOB 2026)** no **ISCTE - Instituto Universitário de Lisboa** (Vertente B — Jogo com Flame).

---

## 📱 Funcionalidades Principais

* **Autenticação & Perfis de Utilizador**:
  * Registo de utilizadores, início de sessão, encerramento de sessão e recuperação de palavra-passe por e-mail (com suporte a *Deep Links* / *Custom Schemes* no Android e Web).
  * Distinção rigorosa entre os papéis de **Jogador** e **Administrador** com permissões e ecrãs dedicados.
  * Personalização do perfil com nome de utilizador, preferências de efeitos sonoros e upload de foto de perfil (câmara/galeria) para o Supabase Storage.

* **Suporte a Dark Mode / Tema Claro e Escuro**:
  * Alternância dinâmica entre **Modo Claro**, **Modo Escuro** e **Seguir Sistema** guardado nas preferências do utilizador (`GestorTema` com `SharedPreferences`).
  * Paleta de cores adaptativa em todos os ecrãs Flutter (menus, formulários, classificação, carteira, administração).
  * O ecrã do jogo (`FlappyGame` / Flame) mantém rigorosamente as suas cores e visuais originais inalterados.

* **Ciclo de Jogo & Mecânicas Flame (5 Níveis)**:
  * Motor gráfico 2D interativo com simulação de gravidade, impulso de salto (*flap*), velocidade de deslocamento e deteção de colisões por *hitbox*.
  * Dificuldade progressiva distribuída por **5 Níveis** com cores de céu dinâmicas (Dia, Pôr do Sol, Crepúsculo, Noite e Modo Inferno) e ajuste automático da abertura dos tubos.
  * Sistema de vidas extra com invencibilidade temporária (escudo protetor) e moedas colecionáveis com multiplicador de sorte (*boost*).
  * Efeitos sonoros de ação (`Coin.mp3`, `Fly.mp3`) e música de fundo em loop.
  * Painel de Pausa interativo (*Retomar*, *Reiniciar*, *Sair*) sem destruição do motor de jogo.

* **Missões Diárias Adaptativas ("Desafios Diários") & Streak**:
  * **3 Escalões de Dificuldade Diária**:
    * **Bronze (Fácil)**: Passar 25 canos / 20 moedas / 5 partidas (10 moedas base).
    * **Prata (Médio)**: Alcançar 30% do recorde pessoal numa run / 8 moedas numa run / 3 partidas com >12 pts (25 moedas base).
    * **Ouro (Hardcore)**: Alcançar 60% do recorde pessoal numa corrida / 30 canos numa run / 50 moedas no dia (60 moedas base).
  * **Sequência de Dias (*Streak*)**:
    * Tracker de 1 a 7 dias com multiplicador de recompensas (`x1.0` a `x2.0`) e bónus extra de +50 moedas ao completar a semana.
    * Reposição automática caso o jogador falhe a conclusão das missões no dia anterior.
  * Sincronização automática do saldo resgatado com a base de dados do Supabase.

* **Carteira Responsiva**:
  * Interface limpa apresentando o saldo de moedas em tempo real, botão de sincronização manual, histórico recente de ganhos e secção informativa da *Loja de Skins*.

* **Notificações Locais Inteligentes & Avisos Globais**:
  * **10h00 (Desafio Matinal)**: Lembrete diário automático das missões disponíveis.
  * **20h00 (Urgência Crítica)**: Lembrete condicional disparado apenas se existirem missões pendentes (com cancelamento automático ao concluir o 3.º desafio do dia).
  * **Notificações Globais de Administração**: O Administrador pode enviar avisos globais a partir do painel administrativo, os quais são propagados instantaneamente para todos os dispositivos ativos através do Supabase Realtime (`notificacoes_globais`).

* **Painel de Administração Separado**:
  * **Gestão de Utilizadores & Métricas (`GestaoUtilizadores`)**: Listagem de utilizadores registrados, pesquisa por nome, filtros por estado (`Todos`, `Ativos`, `Bloqueados`), bloqueio/desbloqueio de contas em tempo real.
  * **Administração do Jogo (`GestaoJogo`)**: Moderação e eliminação de pontuações suspeitas na tabela classificativa, ajuste remoto da física do jogo (gravidade, vidas extra, boost de moedas) e botão de teste de notificações globais.

---

## 🛠️ Tecnologias e Pacotes Utilizados

* **[Flutter SDK](https://flutter.dev/)** (`^3.13.4`) — Framework declarativo para desenvolvimento multiplataforma.
* **[Flame](https://pub.dev/packages/flame)** (`^1.38.2`) — Motor gráfico 2D para jogos em Flutter.
* **[Flame Audio](https://pub.dev/packages/flame_audio)** (`^2.12.2`) — Gestão de áudio e efeitos sonoros.
* **[Supabase Flutter](https://pub.dev/packages/supabase_flutter)** (`^2.18.3`) — Backend-as-a-Service para Autenticação, PostgreSQL, Storage e Realtime.
* **[Flutter Local Notifications](https://pub.dev/packages/flutter_local_notifications)** (`^19.2.1`) — Agendamento e exibição de notificações locais nativas.
* **[Timezone](https://pub.dev/packages/timezone)** (`^0.10.1`) — Gestão rigorosa de fusos horários para agendamento de notificações.
* **[SharedPreferences](https://pub.dev/packages/shared_preferences)** (`^2.5.4`) — Persistência e cache de estado offline.
* **[Image Picker](https://pub.dev/packages/image_picker)** (`^1.2.4`) — Acesso à câmara e galeria do dispositivo para foto de perfil.

---

## ⚙️ Instruções de Instalação e Configuração

### 1. Pré-requisitos
* Flutter SDK (versão igual ou superior a `3.13.4`).
* Android Studio / VS Code com extensão Flutter instalada.
* Emulador Android ou dispositivo físico (Android 13+ para teste completo de notificações).

### 2. Passos para Executar a Aplicação
1. Clone o repositório Git:
   ```bash
   git clone https://github.com/RodrigoFrancisquinho/Flappy_ISCTE.git
   cd Flappy_ISCTE
   ```
2. Obtenha as dependências do Flutter:
   ```bash
   flutter pub get
   ```
3. Execute os testes unitários e de widget:
   ```bash
   flutter test
   ```
4. Inicie a aplicação no dispositivo/emulador:
   ```bash
   flutter run
   ```

---

### 🗄️ 3. Configuração do Backend (Supabase)

Para configurar o backend do projeto no Supabase SQL Editor, execute os seguintes comandos SQL:

```sql
-- 1. Tabela de Perfis
CREATE TABLE IF NOT EXISTS public.perfis (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE NOT NULL,
  imagem_perfil TEXT,
  som_ativo BOOLEAN DEFAULT true,
  is_admin BOOLEAN DEFAULT false,
  bloqueado BOOLEAN DEFAULT false,
  moedas INT DEFAULT 0,
  dailys_streak INT DEFAULT 1,
  dailys_last_date TEXT,
  dailys_data TEXT
);

-- 2. Tabela de Pontuações
CREATE TABLE IF NOT EXISTS public.pontuacoes (
  id BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  score INT NOT NULL,
  criado_em TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. Tabela de Configurações Físicas do Jogo
CREATE TABLE IF NOT EXISTS public.configuracoes_jogo (
  id INT PRIMARY KEY DEFAULT 1,
  boost_moedas INT DEFAULT 1,
  vidas_extra INT DEFAULT 0,
  gravidade NUMERIC DEFAULT 1200.0,
  CONSTRAINT single_row CHECK (id = 1)
);

-- 4. Tabela de Notificações Globais
CREATE TABLE IF NOT EXISTS public.notificacoes_globais (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  titulo TEXT NOT NULL,
  mensagem TEXT NOT NULL,
  criado_por UUID REFERENCES auth.users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 5. Ativação de Row Level Security (RLS)
ALTER TABLE public.perfis ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pontuacoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.configuracoes_jogo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notificacoes_globais ENABLE ROW LEVEL SECURITY;

-- 6. Políticas RLS
CREATE POLICY "Leitura pública de perfis" ON public.perfis FOR SELECT USING (true);
CREATE POLICY "Edição do próprio perfil" ON public.perfis FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Leitura de pontuações" ON public.pontuacoes FOR SELECT USING (true);
CREATE POLICY "Inserção da própria pontuação" ON public.pontuacoes FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Leitura de configurações" ON public.configuracoes_jogo FOR SELECT USING (true);
CREATE POLICY "Leitura de notificações globais" ON public.notificacoes_globais FOR SELECT USING (true);
CREATE POLICY "Envio de notificações por autenticados" ON public.notificacoes_globais FOR INSERT TO authenticated WITH CHECK (true);

-- 7. Visão de Classificação (Leaderboard)
CREATE OR REPLACE VIEW public.classificacao AS
SELECT 
    p.id AS user_id,
    p.username,
    p.imagem_perfil,
    MAX(s.score) AS melhor_score
FROM perfis p
JOIN pontuacoes s ON p.id = s.user_id
GROUP BY p.id, p.username, p.imagem_perfil
ORDER BY melhor_score DESC;

-- 8. Ativação do Supabase Realtime
ALTER PUBLICATION supabase_realtime ADD TABLE public.notificacoes_globais;
```

---

## 🏗️ Arquitetura e Gestão de Estado

A aplicação adota uma arquitetura modular limpa em Português de Portugal (PT-PT):

```text
lib/
├── main.dart                      # Ponto de entrada, roteamento declarativo e guardas de autenticação
├── configuracoes.dart             # Configurações de acesso ao Supabase
├── jogo.dart                      # Motor principal FlameGame (física, níveis, colisão, pause e áudio)
├── componentes/
│   ├── passaro.dart               # Entidade do Pássaro (gravidade, salto, rotação e vida)
│   ├── tubo.dart                  # Obstáculos horizontais e atribuição de pontos
│   └── moeda.dart                 # Moedas colecionáveis com animações e sombras
├── servicos/
│   ├── gestor_tema.dart           # Gestor de Tema (Modo Claro, Modo Escuro, Sistema)
│   ├── servico_autenticacao.dart  # Autenticação (Login, Registo, Recuperação de Password)
│   ├── servico_perfil.dart        # Gestão de perfis, moedas e upload de foto para Storage
│   ├── servico_pontuacoes.dart    # Submissão de pontuações e leitura da tabela classificativa
│   ├── servico_admin.dart         # Operações de moderação de utilizadores e física do jogo
│   ├── gestor_missoes_diarias.dart# Gestão de missões adaptativas, streak e estado
│   └── servico_notificacoes.dart  # Notificações locais (10h, 20h) e Realtime global
└── ecras/
    ├── iniciar_sessao.dart        # Formulário de Início de Sessão
    ├── registo.dart               # Formulário de Criar Conta
    ├── nova_palavra_passe.dart    # Redefinição de Palavra-passe
    ├── classificacoes.dart        # Tabela Classificativa Adaptativa
    ├── definicoes.dart            # Definições de Perfil, Seletor de Tema e Atalhos
    ├── sobre.dart                 # Ecrã "Sobre" (Equipa, UC e Créditos de Recursos)
    ├── carteira.dart              # Carteira de Moedas em página inteira
    ├── resumo_carteira.dart       # Resumo e Histórico de Ganhos (Bottom Sheet)
    ├── painel_admin.dart          # Painel Tabulado de Administração
    ├── gestao_utilizadores.dart   # Ecrã Dedicado: Gestão de Utilizadores com Filtros e Pesquisa
    ├── gestao_jogo.dart           # Ecrã Dedicado: Administração do Jogo e Notificações
    └── desafios_diarios.dart      # Dashboard de Missões Diárias e Streak
```

### Abordagem de Gestão de Estado
* **`GestorTema` (`ChangeNotifier`)**: Gere o modo de tema (Claro/Escuro/Sistema) com persistência em `SharedPreferences`.
* **`GestorMissoesDiarias` (`ChangeNotifier`)**: Gere o estado global das missões, progresso em tempo real e multiplicadores de streak, notificando a interface via `ListenableBuilder`.
* **`ValueNotifier`**: Isolamento de estado no motor de jogo Flame (`scoreNotifier`, `coinsNotifier`, `livesNotifier`, `shieldNotifier`, `isPausedNotifier`), permitindo a atualização da interface superior (HUD) sem reconstruções desnecessárias.
* **Roteamento Declarativo com Proteção**: Estruturado com *Route Guards* no `lib/main.dart`, redirecionando utilizadores não autenticados para o ecrã de início de sessão.

---

## 📊 Tabela de Cumprimento de Requisitos

### Requisitos Gerais (`RC1` a `RC12`)

| ID | Requisito | Estado | Ficheiros de Implementação |
| :--- | :--- | :--- | :--- |
| **RC1** | Autenticação | **Concluído** | `lib/servicos/servico_autenticacao.dart`, `lib/ecras/iniciar_sessao.dart`, `lib/ecras/registo.dart`, `lib/ecras/nova_palavra_passe.dart` |
| **RC2** | Perfis de Utilizador | **Concluído** | `lib/ecras/gestao_utilizadores.dart`, `lib/servicos/servico_perfil.dart`, `lib/main.dart` |
| **RC3** | Permissões no Servidor | **Concluído** | Políticas RLS no Supabase, `lib/servicos/servico_admin.dart`, `lib/servicos/servico_perfil.dart` |
| **RC4** | Painel de Administração | **Concluído** | `lib/ecras/painel_admin.dart`, `lib/ecras/gestao_utilizadores.dart`, `lib/ecras/gestao_jogo.dart`, `lib/servicos/servico_admin.dart` |
| **RC5** | Dados Remotos | **Concluído** | `lib/servicos/servico_pontuacoes.dart`, `lib/servicos/servico_perfil.dart`, `lib/ecras/classificacoes.dart` |
| **RC6** | Notificações | **Concluído** | `lib/servicos/servico_notificacoes.dart`, `lib/ecras/gestao_jogo.dart`, `lib/main.dart` |
| **RC7** | Navegação | **Concluído** | `lib/main.dart` (Rotas declarativas com Route Guards) |
| **RC8** | Gestão de Estado | **Concluído** | `lib/servicos/gestor_missoes_diarias.dart`, `lib/servicos/gestor_tema.dart`, `lib/jogo.dart`, `lib/main.dart` |
| **RC9** | Robustez | **Concluído** | `lib/ecras/iniciar_sessao.dart`, `lib/ecras/registo.dart`, `lib/ecras/classificacoes.dart`, `lib/ecras/definicoes.dart` |
| **RC10** | Recurso Nativo | **Concluído** | `lib/ecras/definicoes.dart` (`image_picker`), `lib/servicos/servico_notificacoes.dart` |
| **RC11** | Testes | **Concluído** | `test/testes_unitarios_test.dart` (5 testes unitários) e `test/testes_widget_test.dart` (2 testes de widget) |
| **RC12** | Repositório | **Concluído** | `lib/configuracoes.dart` (sem segredos nem chaves privadas expostas) |

### Requisitos da Vertente B - Jogo com Flame (`B1` a `B10`)

| ID | Requisito | Estado | Ficheiros de Implementação |
| :--- | :--- | :--- | :--- |
| **B1** | Ecrãs fora do jogo | **Concluído** | **12 Ecrãs Distintos** (`iniciar_sessao.dart`, `registo.dart`, `nova_palavra_passe.dart`, `main.dart`, `classificacoes.dart`, `definicoes.dart`, `sobre.dart`, `carteira.dart`, `resumo_carteira.dart`, `painel_admin.dart`, `gestao_utilizadores.dart`, `gestao_jogo.dart`). |
| **B2** | Perfis | **Concluído** | `lib/ecras/gestao_utilizadores.dart`, `lib/main.dart`, `lib/servicos/servico_perfil.dart` (Administrador e Jogador). |
| **B3** | Ciclo de Jogo | **Concluído** | `lib/jogo.dart`, `lib/main.dart` (Menu ➔ Jogo ➔ Pausa ➔ Game Over ➔ Pontuação com reinício sem sair da app). |
| **B4** | Conteúdo | **Concluído** | `lib/jogo.dart` (5 Níveis com cores e velocidades distintas). |
| **B5** | Mecânicas Flame | **Concluído** | `lib/jogo.dart`, `lib/componentes/passaro.dart`, `lib/componentes/tubo.dart`, `lib/componentes/moeda.dart` (Física, colisões, input e overlays). |
| **B6** | Áudio | **Concluído** | `lib/jogo.dart`, `lib/ecras/definicoes.dart` (Efeitos sonoros e música em loop com opção nas definições). |
| **B7** | Dados no Backend | **Concluído** | `lib/servicos/servico_pontuacoes.dart`, `lib/ecras/classificacoes.dart` (Pontuações no backend, Top 10 e posição do jogador). |
| **B8** | Administração do Jogo | **Concluído** | `lib/ecras/gestao_jogo.dart`, `lib/servicos/servico_admin.dart` (Remover pontuações e ajustar parâmetros físicos remotamente). |
| **B9** | Notificações do Jogo | **Concluído** | `lib/servicos/servico_notificacoes.dart`, `lib/servicos/gestor_missoes_diarias.dart` (Desafios diários, streak e avisos globais). |
| **B10** | Recursos Gráficos | **Concluído** | `assets/`, `lib/ecras/sobre.dart`, `README.md` (Créditos de recursos e licenças). |

---

## 🎨 Créditos de Recursos & Licenças

* **Efeitos Sonoros (`Coin.mp3`, `Fly.mp3`)**:
  * Carregados via `flame_audio`. Efeitos áudio sob licença **Creative Commons Zero (CC0)** / Domínio Público.
* **Ícones e Tipografia**:
  * **Material Design Icons** (Licença Apache 2.0).
  * **Cupertino Icons** (Licença MIT).
* **Estrutura Gráfica**:
  * Desenho vetorial e renderização dinâmica em `Canvas` / `CustomPainter` com paletas adaptativas em Tema Claro e Escuro.

---

## 🤖 Utilização de Ferramentas de IA

Em conformidade com as diretrizes da Unidade Curricular de Programação Móvel 2026, é declarada a utilização de assistentes de Inteligência Artificial (Claude 3.5 Sonnet / Gemini via IDE Android Studio) ao longo do desenvolvimento deste projeto:

1. **Planeamento de Arquitetura e Modelos de Dados**: Auxílio na estruturação das tabelas no Supabase (perfis, pontuações, definições de jogo, notificações globais) e na escrita das políticas de segurança RLS.
2. **Desenvolvimento de Serviços e Integração Flame**: Apoio na criação dos serviços de autenticação, missões diárias adaptativas (`GestorMissoesDiarias`), notificações agendadas nativas e isolamento de estado do motor Flame via `ValueNotifier`.
3. **Desenho de Interface e Suporte a Dark Mode**: Refinamento dos layouts Flutter em tema claro e escuro (`GestorTema`), conversão de componentes modais em ecrãs com `Scaffold` dedicado e alinhamento de HUDs em `SafeArea`.
4. **Testes Automatizados e Documentação**: Apoio na elaboração da suite de testes unitários e de widget na pasta `test/` e na estruturação do relatório técnico em `README.md`.

*Todo o código gerado foi auditado, testado, revisto e validado pela equipa de desenvolvimento.*
