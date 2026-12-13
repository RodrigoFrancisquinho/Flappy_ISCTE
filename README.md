# Flappy ISCTE - Projeto de Programação Móvel 2026

O Flappy ISCTE é uma aplicação móvel desenvolvida em Flutter com o motor Flame e backend no Supabase, oferecendo autenticação, base de dados PostgreSQL, armazenamento de ficheiros e funcionalidades em tempo real. A aplicação inclui ainda notificações locais e suporte completo para tema claro e escuro.

Este projeto foi desenvolvido no âmbito da unidade curricular de Programação Móvel (PROGMOB 2026) no ISCTE - Instituto Universitário de Lisboa, enquadrado na Vertente B (Jogo com Flame).

---

## Funcionalidades Principais

### Autenticação e Perfis
Permite registar novos utilizadores, iniciar e encerrar sessão, assim como recuperar a palavra-passe por e-mail com suporte a links diretos no Android e Web. A aplicação distingue perfis de Jogador e Administrador. Cada utilizador pode personalizar o seu perfil alterando o nome de utilizador, fotografia de perfil (carregada para o Supabase Storage) e preferências de som.

### Tema Claro e Escuro
O utilizador pode alternar entre o Modo Claro, Modo Escuro ou seguir as definições do sistema. Esta preferência é guardada no dispositivo através do gestor de tema. As cores dos ecrãs Flutter adaptam-se ao tema escolhido, enquanto o ecrã do jogo Flame mantém a sua identidade visual original.

### Jogo e Mecânicas
Construído com o motor Flame, o jogo inclui simulação de gravidade, saltos, velocidade progressiva e deteção de colisões por caixa delimitadora. A progressão divide-se em 5 níveis com cores de fundo adaptadas ao avanço do jogador.

Durante a partida, os canos surgem como obstáculos. Entre os canos podem surgir moedas para apanhar ou, com 5% de probabilidade, um coração que concede +1 vida extra ao jogador. A aplicação conta também com um sistema de escudos protetores com invencibilidade temporária e a possibilidade de usar um multiplicador de moedas. No menu de pausa, ao retomar o jogo, é acionada uma contagem decrescente de 3 segundos para dar tempo de reação ao jogador.

### Seletor de Skins e Loja de Pássaros
Através do ecrã de **Seletor de Skins**, o jogador pode escolher o pássaro ativo para as partidas entre todos os modelos já desbloqueados. A **Loja de Pássaros** exibe exclusivamente as skins que o utilizador ainda não possui, permitindo adquiri-las utilizando as moedas acumuladas nas partidas e missões.

### Conquistas e Medalhas
O sistema de conquistas regista o progresso do jogador ao longo da sua atividade no jogo. Estão disponíveis 18 conquistas organizadas por quatro escalões (Bronze, Prata, Ouro e Extremo), contemplando desafios de longo prazo e marcos de pontuação e coleções.

### Missões Diárias e Sequência (Streak)
Disponibiliza 3 missões diárias divididas por três níveis de dificuldade. Ao cumprir os objetivos diários, o jogador obtém moedas. Manter a sequência de dias consecutivos a jogar aumenta o multiplicador de recompensas e atribui bónus ao fim de uma semana.

### Carteira e Histórico
A carteira apresenta o saldo de moedas em tempo real, suporte para sincronização manual e um histórico com as últimas transações obtidas em partidas e missões.

### Notificações Locais e Globais
A aplicação envia uma notificação local às 10h00 para lembrar das missões diárias e uma segunda notificação às 20h00 caso existam missões pendentes. Se todas forem concluídas, o segundo aviso é cancelado. O administrador pode também enviar avisos globais que são propagados em tempo real através do Supabase Realtime.

### Painel de Administração
Os administradores dispõem de um painel dedicado para consultar a lista de utilizadores, pesquisar por nome, bloquear ou desbloquear contas, moderar a tabela classificativa, ajustar parâmetros físicos do jogo e enviar notificações globais.

---

## Tecnologias e Pacotes

- Flutter SDK (versão igual ou superior a 3.13.4)
- Flame (motor gráfico 2D para jogos) e Flame Audio (gestão de áudio)
- Supabase Flutter (autenticação, PostgreSQL, storage e realtime)
- Flutter Local Notifications e Timezone (agendamento de notificações)
- SharedPreferences (persistência local)
- Image Picker (seleção de imagem de perfil)

---

## Instruções de Instalação e Execução

1. Clonar o repositório:
   git clone https://github.com/RodrigoFrancisquinho/Flappy_ISCTE.git
   cd Flappy_ISCTE

2. Obter as dependências:
   flutter pub get

3. Executar os testes automatizados:
   flutter test

4. Iniciar a aplicação num emulador ou dispositivo:
   flutter run

---

## Configuração do Backend (Supabase SQL)

Para configurar o esquema de base de dados no Supabase, execute o seguinte script no SQL Editor:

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
  dailys_data TEXT,
  passaros_desbloqueados JSONB DEFAULT '[]'::jsonb,
  passaro_equipado TEXT DEFAULT ''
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

## Estrutura do Código

```text
lib/
├── main.dart                      # Ponto de entrada, rotas e verificações de autenticação
├── configuracoes.dart             # Credenciais e constantes de ligação ao Supabase
├── jogo.dart                      # Lógica principal do jogo Flame (física, níveis, áudio, pausa e contagem)
├── componentes/
│   ├── passaro.dart               # Componente do jogador (salto, gravidade e vidas)
│   ├── tubo.dart                  # Obstáculos e pontuação
│   ├── moeda.dart                 # Moedas colecionáveis
│   └── coracao.dart               # Corações de vida extra
├── servicos/
│   ├── gestor_tema.dart           # Alternância de tema claro/escuro/sistema
│   ├── gestor_loja.dart           # Gestão do catálogo e skins de pássaros
│   ├── gestor_conquistas.dart     # Gestão das 18 conquistas e estatísticas locais
│   ├── servico_autenticacao.dart  # Operações de login, registo e recuperação de conta
│   ├── servico_perfil.dart        # Leitura e atualização do perfil do utilizador
│   ├── servico_pontuacoes.dart    # Registo de pontuações e consulta da classificação
│   ├── servico_admin.dart         # Moderação de utilizadores e física do jogo
│   ├── gestor_missoes_diarias.dart# Gestão de missões diárias, streak e transações
│   └── servico_notificacoes.dart  # Notificações locais e mensagens globais via Realtime
└── ecras/
    ├── iniciar_sessao.dart        # Ecrã de login
    ├── registo.dart               # Ecrã de registo de utilizador
    ├── nova_palavra_passe.dart    # Redefinição de palavra-passe
    ├── classificacoes.dart        # Tabela classificativa dos melhores jogadores
    ├── definicoes.dart            # Definições de conta, som, tema e skins
    ├── sobre.dart                 # Ecrã com informação sobre o projeto e créditos
    ├── carteira.dart              # Ecrã de saldo e moedas
    ├── resumo_carteira.dart       # Histórico de transações da carteira
    ├── loja.dart                  # Ecrã da loja de pássaros por comprar
    ├── seletor_skins.dart         # Ecrã de seleção de skins desbloqueadas
    ├── conquistas.dart            # Ecrã de conquistas com filtros por escalão
    ├── painel_admin.dart          # Painel de administração
    ├── gestao_utilizadores.dart   # Gestão e bloqueio de utilizadores
    ├── gestao_jogo.dart           # Moderação do jogo e envio de avisos globais
    └── desafios_diarios.dart      # Ecrã de missões diárias e acompanhamento do streak
```

---

## Valorizações Implementadas

- **Tema Claro, Escuro e Sistema**: Adaptação dinâmica em todos os ecrãs da aplicação.
- **Funcionamento Offline com Sincronização**: Persistência de dados locais através do SharedPreferences com sincronização remota com o Supabase.
- **Notificações Globais em Tempo Real**: Propagação instantânea de avisos da administração via Supabase Realtime.
- **Sistema de Conquistas**: 18 desafios distribuídos por quatro escalões com cálculo de progresso em tempo real (Vertente B).
- **Pipeline de Integração Contínua (CI)**: Configurado em `.github/workflows/ci.yml` para validação automática de compilação e testes a cada alteração.

---

## Tabela de Cumprimento de Requisitos

### Requisitos Gerais (RC1 a RC12)

| ID | Requisito | Estado | Ficheiros de Implementação |
|---|---|---|---|
| RC1 | Autenticação | Concluído | `lib/servicos/servico_autenticacao.dart`, `lib/ecras/iniciar_sessao.dart`, `lib/ecras/registo.dart`, `lib/ecras/nova_palavra_passe.dart` |
| RC2 | Perfis de Utilizador | Concluído | `lib/ecras/gestao_utilizadores.dart`, `lib/servicos/servico_perfil.dart`, `lib/main.dart` |
| RC3 | Permissões no Servidor | Concluído | Políticas RLS no Supabase, `lib/servicos/servico_admin.dart`, `lib/servicos/servico_perfil.dart` |
| RC4 | Painel de Administração | Concluído | `lib/ecras/painel_admin.dart`, `lib/ecras/gestao_utilizadores.dart`, `lib/ecras/gestao_jogo.dart`, `lib/servicos/servico_admin.dart` |
| RC5 | Dados Remotos | Concluído | `lib/servicos/servico_pontuacoes.dart`, `lib/servicos/servico_perfil.dart`, `lib/ecras/classificacoes.dart` |
| RC6 | Notificações | Concluído | `lib/servicos/servico_notificacoes.dart`, `lib/ecras/gestao_jogo.dart`, `lib/main.dart` |
| RC7 | Navegação | Concluído | `lib/main.dart` (rotas declarativas) |
| RC8 | Gestão de Estado | Concluído | `lib/servicos/gestor_missoes_diarias.dart`, `lib/servicos/gestor_loja.dart`, `lib/servicos/gestor_conquistas.dart`, `lib/servicos/gestor_tema.dart`, `lib/jogo.dart`, `lib/main.dart` |
| RC9 | Robustez | Concluído | `lib/ecras/iniciar_sessao.dart`, `lib/ecras/registo.dart`, `lib/ecras/classificacoes.dart`, `lib/ecras/definicoes.dart` |
| RC10 | Recurso Nativo | Concluído | `lib/ecras/definicoes.dart` (`image_picker`), `lib/servicos/servico_notificacoes.dart` |
| RC11 | Testes | Concluído | `test/testes_unitarios_test.dart` e `test/testes_widget_test.dart` |
| RC12 | Repositório | Concluído | `lib/configuracoes.dart` (sem chaves expostas) |

### Requisitos da Vertente B - Jogo com Flame (B1 a B10)

| ID | Requisito | Estado | Ficheiros de Implementação |
|---|---|---|---|
| B1 | Ecrãs fora do jogo | Concluído | 15 Ecrãs (`iniciar_sessao.dart`, `registo.dart`, `nova_palavra_passe.dart`, `main.dart`, `classificacoes.dart`, `definicoes.dart`, `sobre.dart`, `carteira.dart`, `resumo_carteira.dart`, `loja.dart`, `seletor_skins.dart`, `conquistas.dart`, `painel_admin.dart`, `gestao_utilizadores.dart`, `gestao_jogo.dart`). |
| B2 | Perfis | Concluído | `lib/ecras/gestao_utilizadores.dart`, `lib/main.dart`, `lib/servicos/servico_perfil.dart` (Administrador e Jogador). |
| B3 | Ciclo de Jogo | Concluído | `lib/jogo.dart`, `lib/main.dart` (Menu -> Jogo -> Pausa com contagem decrescente -> Game Over -> Pontuação). |
| B4 | Conteúdo | Concluído | `lib/jogo.dart` (5 Níveis com cores e velocidades distintas). |
| B5 | Mecânicas Flame | Concluído | `lib/jogo.dart`, `lib/componentes/passaro.dart`, `lib/componentes/tubo.dart`, `lib/componentes/moeda.dart`, `lib/componentes/coracao.dart` (Física, colisões, moedas e corações). |
| B6 | Áudio | Concluído | `lib/jogo.dart`, `lib/ecras/definicoes.dart` (Efeitos sonoros e música com opção nas definições). |
| B7 | Dados no Backend | Concluído | `lib/servicos/servico_pontuacoes.dart`, `lib/ecras/classificacoes.dart` (Pontuações no backend, Top 10 e posição do jogador). |
| B8 | Administração do Jogo | Concluído | `lib/ecras/gestao_jogo.dart`, `lib/servicos/servico_admin.dart` (Remover pontuações e ajustar parâmetros físicos remotamente). |
| B9 | Notificações do Jogo | Concluído | `lib/servicos/servico_notificacoes.dart`, `lib/servicos/gestor_missoes_diarias.dart` (Desafios diários, streak e avisos globais). |
| B10 | Recursos Gráficos | Concluído | `assets/`, `lib/ecras/sobre.dart`, `README.md` (Créditos de recursos e licenças). |

---

## Créditos de Recursos e Licenças

- Efeitos Sonoros (`Coin.mp3`, `Fly.mp3`): Carregados através da biblioteca `flame_audio`, sob licença Creative Commons Zero (CC0).
- Ícones e Elementos Gráficos: Material Design Icons e Cupertino Icons.
- Sprites e Imagens de Pássaros: Ficheiros gráficos em `assets/images/` para personalização no jogo e na loja.

---

## Declaração de Utilização de Inteligência Artificial

De acordo com as regras da Unidade Curricular de Programação Móvel (2026), informa-se que foram utilizadas ferramentas de Inteligência Artificial como auxiliar de produtividade durante o projeto, nomeadamente no despiste de erros de código, na criação de estrutura base para testes automatizados e na revisão da documentação. Todas as decisões de arquitetura, lógica de jogo, design e validação final da aplicação foram realizadas pela equipa.
