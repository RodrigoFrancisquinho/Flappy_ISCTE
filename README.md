# Flappy ISCTE - Documentação do Projeto

## Introdução e Enquadramento

O **Flappy ISCTE** é uma aplicação móvel desenvolvida em Flutter com a utilização do motor gráfico Flame para a componente de jogo 2D e do Supabase como plataforma de backend (fornecendo Autenticação, base de dados PostgreSQL, armazenamento em Supabase Storage e comunicação em tempo real via Supabase Realtime). 

O projeto foi realizado no âmbito da Unidade Curricular de Programação Móvel (PROGMOB 2026) no ISCTE - Instituto Universitário de Lisboa, enquadrando-se na **Vertente B — Jogo com Flame**.

---

## Funcionalidades e Mecânicas do Jogo

### Ciclo de Jogo e Física (5 Níveis)
O jogo assenta numa simulação física de gravidade e impulso vertical gerado pelo toque no ecrã. O deslocamento horizontal dos obstáculos é contínuo e a deteção de colisões é processada através de caixas delimitadoras (*hitboxes*). 

A progressão ao longo da partida divide-se em 5 níveis de dificuldade dinâmica:
1. **Nível 1 • Manhã Calma** (0 a 14 pontos): Velocidade de 200 px/s e abertura entre canos de 400 px, com fundo azul claro.
2. **Nível 2 • Pôr do Sol** (15 a 34 pontos): Velocidade de 230 px/s e abertura de 300 px, com fundo alaranjado.
3. **Nível 3 • Crepúsculo** (35 a 59 pontos): Velocidade de 260 px/s e abertura de 200 px, com fundo castanho.
4. **Nível 4 • Noite Estrelada** (60 a 89 pontos): Velocidade de 290 px/s e abertura de 160 px, com fundo azul-escuro.
5. **Nível 5 • Modo Inferno** (90+ pontos): Velocidade de 330 px/s e abertura de 140 px, com fundo vermelho vivo.

### Vidas Extra, Corações e Invencibilidade Temporária
O jogador inicia cada partida com 1 vida base (sendo possível definir vidas extra iniciais através do painel de administração). Durante o percurso, surgem moedas colecionáveis ou, com 5% de probabilidade, um coração colecionável que atribui +1 vida extra. 

Quando o pássaro colide com um cano possuindo mais do que 1 vida, perde uma vida e ativa automaticamente um escudo protetor de invencibilidade temporária durante 2 segundos. Durante este período, o jogador beneficia de feedback visual no ecrã e no HUD, evitando que ocorram múltiplas colisões instantâneas no mesmo obstáculo.

### Pausa com Contagem Decrescente e Áudio
O jogo dispõe de um menu de pausa acessível a qualquer momento através do botão dedicado no ecrã. No menu de pausa, o jogador pode optar por retomar a partida, reiniciar do início ou regressar ao menu principal. 

Ao selecionar a opção Retomar, é apresentada uma contagem decrescente de 3 segundos no centro do ecrã antes de a física e os componentes retomarem o movimento, permitindo ao jogador preparar-se para o controlo do pássaro. O sistema de áudio inclui música de fundo em ciclo contínuo e efeitos sonoros para saltos (`Fly.mp3`) e recolha de moedas ou corações (`Coin.mp3`), podendo o som ser ativado ou desativado nas definições e na barra superior do jogo.

### Missões Diárias Adaptativas e Sequência (Streak)
A aplicação gera diariamente 3 desafios divididos por três patamares de dificuldade:
- **Bronze:** Objetivos fixos e acessíveis (por exemplo: passar 25 canos, apanhar 20 moedas ou jogar 5 partidas).
- **Prata:** Objetivos dinâmicos adaptados ao recorde pessoal do utilizador (por exemplo: atingir 30% da melhor pontuação, apanhar 8 moedas numa só partida ou jogar 3 partidas com mais de 12 pontos).
- **Ouro:** Objetivos exigentes calculados com base no perfil do jogador (por exemplo: atingir 60% do recorde pessoal, passar 30 canos numa só corrida ou acumular 50 moedas no dia).

O cumprimento consecutivo de missões diárias mantém uma sequência ativa de dias (*streak*, de 1 a 7 dias). Cada dia consecutivo incrementa o multiplicador de recompensas obtidas. Completar a sequência de 7 dias consecutivos atribui um bónus especial de 500 moedas, sendo a contagem reiniciada para o dia 1 caso o jogador falhe a conclusão das missões num determinado dia.

### Seletor de Skins, Loja de Pássaros e Carteira
A gestão visual do pássaro encontra-se dividida em dois ecrãs complementares:
- **Seletor de Skins:** Apresenta exclusivamente os modelos de pássaro que o utilizador já desbloqueou na sua conta, permitindo equipar o modelo pretendido para as partidas.
- **Loja de Pássaros:** Filtra o catálogo global de skins e exibe apenas os modelos ainda não adquiridos, indicando o respetivo custo em moedas. Ao efetuar a compra, o saldo de moedas é deduzido e a skin passa a estar disponível no seletor.

A **Carteira** permite consultar o saldo atual de moedas em tempo real, efetuar a sincronização manual dos dados com a base de dados do Supabase e visualizar o resumo histórico com o registo recente das recompensas obtidas em jogo e missões.

### Sistema de Conquistas (18 Medalhas)
O progresso do utilizador é acompanhado de forma contínua através de um sistema de estatísticas acumuladas por conta (total de partidas jogadas, canos ultrapassados, corações recolhidos, máximo de vidas atingido numa partida, nível mais alto alcançado, melhor pontuação de sempre e moedas acumuladas). 

Existem 18 conquistas distribuídas por 4 escalões de dificuldade:
- **Bronze (6 conquistas):** Primeiros passos em partidas, canos, moedas e níveis iniciais.
- **Prata (5 conquistas):** Objetivos intermédios de consistência e pontuação.
- **Ouro (4 conquistas):** Desafios exigentes de acumulação de recursos e níveis avançados.
- **Extremo (3 conquistas):** Marcas de elevada dificuldade, tais como atingir 300 pontos numa corrida, ter 4 vidas em simultâneo ou acumular 2.000 canos ultrapassados.

### Autenticação, Perfis e Tema Claro/Escuro
A autenticação suporta registo de novas contas, início de sessão, encerramento de sessão e recuperação de palavra-passe por e-mail com navegação por hiperligação direta (*deep link*). 

A aplicação faz a distinção entre utilizadores comuns (Jogador) e utilizadores com privilégios de gestão (Administrador). No perfil, o utilizador pode alterar o seu nome de exibição e atualizar a sua fotografia de perfil, carregando imagens da galeria ou da câmara para o Supabase Storage. O suporte de tema permite alternar entre o Modo Claro, o Modo Escuro ou acompanhar as definições do sistema operativo.

### Notificações Locais e Avisos Globais
O agendamento de notificações locais diárias abrange dois horários fixos:
- **10h00:** Notificação de lembrete sobre as missões diárias disponíveis.
- **20h00:** Notificação condicional enviada caso o jogador ainda tenha missões pendentes nesse dia. Se o jogador concluir o terceiro desafio diário antes das 20h00, este aviso noturno é automaticamente cancelado.

Adicionalmente, os administradores podem emitir comunicados e avisos globais no painel de gestão. Estes avisos são transmitidos em tempo real para todos os utilizadores através do canal de escuta do Supabase Realtime.

### Painel de Administração
Os utilizadores com perfil de Administrador têm acesso a ferramentas de controlo divididas em duas áreas:
- **Gestão de Contas:** Pesquisa de utilizadores por nome, filtragem por estado de conta e capacidade de bloquear ou desbloquear o acesso de utilizadores.
- **Gestão do Jogo:** Moderação e eliminação de registos de pontuação suspeitos na classificação, ajuste remoto dos parâmetros físicos do jogo (valor da gravidade, vidas extra iniciais e multiplicador de moedas) e envio de notificações globais em tempo real.

---

## Tecnologias e Pacotes

- **Flutter SDK:** ^3.13.4
- **Flame:** Motor gráfico 2D para renderização e física de jogo
- **Flame Audio:** Gestão e reprodução de efeitos sonoros e música de fundo
- **Supabase Flutter:** Autenticação, PostgreSQL, Supabase Storage e Supabase Realtime
- **Flutter Local Notifications & Timezone:** Agendamento de notificações locais no dispositivo
- **SharedPreferences:** Persistência local de dados e definições de tema
- **Image Picker:** Seleção de imagens através da galeria ou câmara para a foto de perfil

---

## Instruções de Instalação e Execução

1. Clonar o repositório do projeto:
```bash
git clone https://github.com/RodrigoFrancisquinho/Flappy_ISCTE.git
cd Flappy_ISCTE
```

2. Instalar as dependências necessárias:
```bash
flutter pub get
```

3. Executar os testes automatizados da aplicação:
```bash
flutter test
```

4. Iniciar a aplicação num dispositivo móvel ou emulador:
```bash
flutter run
```

---

## Configuração do Backend (Supabase SQL)

Para inicializar a estrutura de base de dados no Supabase, execute o seguinte script no SQL Editor da plataforma:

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

-- 7. Vista de Classificação (Leaderboard)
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

## Estrutura do Código (`lib/`)

```text
lib/
├── main.dart                      # Ponto de entrada, encaminhamento de rotas e estado inicial
├── configuracoes.dart             # Parâmetros e chaves de acesso ao Supabase
├── jogo.dart                      # Motor do jogo Flame (física, 5 níveis, pausa e contagem)
├── componentes/
│   ├── passaro.dart               # Componente do pássaro (gravidade, movimento e imunidade)
│   ├── tubo.dart                  # Obstáculo e contagem de passagem
│   ├── moeda.dart                 # Colecionável de moedas
│   └── coracao.dart               # Colecionável de vida extra
├── servicos/
│   ├── gestor_tema.dart           # Gestão de tema Claro, Escuro e Sistema
│   ├── gestor_loja.dart           # Catálogo de skins e processamento de compras
│   ├── gestor_conquistas.dart     # Registo de estatísticas e cálculo das 18 conquistas
│   ├── servico_autenticacao.dart  # Autenticação, registo e recuperação de conta
│   ├── servico_perfil.dart        # Gestão de perfil de utilizador e imagem
│   ├── servico_pontuacoes.dart    # Gravação e consulta de pontuações
│   ├── servico_admin.dart         # Administração de utilizadores, pontuações e parâmetros
│   ├── gestor_missoes_diarias.dart# Geração de missões diárias, streak e histórico
│   └── servico_notificacoes.dart  # Gestão de notificações locais e escuta Realtime
└── ecras/
    ├── iniciar_sessao.dart        # Ecrã de início de sessão
    ├── registo.dart               # Ecrã de registo de utilizador
    ├── nova_palavra_passe.dart    # Ecrã de recuperação de palavra-passe
    ├── classificacoes.dart        # Ecrã de tabela classificativa
    ├── definicoes.dart            # Ecrã de definições de conta, som e tema
    ├── sobre.dart                 # Ecrã de créditos e informação do projeto
    ├── carteira.dart              # Ecrã de detalhes do saldo da carteira
    ├── resumo_carteira.dart       # Ecrã modal com histórico recente de transações
    ├── loja.dart                  # Ecrã da loja de skins por comprar
    ├── seletor_skins.dart         # Ecrã de seleção de skins desbloqueadas
    ├── conquistas.dart            # Ecrã de conquistas e medalhas por escalão
    ├── painel_admin.dart          # Ecrã de seleção de opções de administração
    ├── gestao_utilizadores.dart   # Ecrã de gestão e bloqueio de utilizadores
    ├── gestao_jogo.dart           # Ecrã de administração de parâmetros e avisos globais
    └── desafios_diarios.dart      # Ecrã modal de acompanhamento de missões e streak
```

---

## Valorizações Implementadas

1. **Suporte Completo a Tema Claro, Escuro e do Sistema:** Adaptação dinâmica de paleta de cores em todos os ecrãs da aplicação Flutter.
2. **Funcionamento Offline com Sincronização Remota:** Armazenamento local temporário via SharedPreferences com sincronização posterior para a base de dados Supabase assim que a ligação é estabelecida.
3. **Notificações Globais em Tempo Real:** Propagação instantânea de avisos criados pela administração através da subscrição de canais Supabase Realtime.
4. **Sistema de Conquistas e Estatísticas (Vertente B):** Registo persistente de 18 conquistas divididas por 4 escalões com verificação contínua de progresso.
5. **Pipeline de Integração Contínua (CI):** Configuração em `.github/workflows/ci.yml` para execução de `flutter analyze` e `flutter test` a cada submissão no GitHub.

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
| RC7 | Navegação | Concluído | `lib/main.dart` (rotas declarativas e tratamento de navegação) |
| RC8 | Gestão de Estado | Concluído | `lib/servicos/gestor_missoes_diarias.dart`, `lib/servicos/gestor_loja.dart`, `lib/servicos/gestor_conquistas.dart`, `lib/servicos/gestor_tema.dart`, `lib/jogo.dart`, `lib/main.dart` |
| RC9 | Robustez | Concluído | `lib/ecras/iniciar_sessao.dart`, `lib/ecras/registo.dart`, `lib/ecras/classificacoes.dart`, `lib/ecras/definicoes.dart` |
| RC10 | Recurso Nativo | Concluído | `lib/ecras/definicoes.dart` (`image_picker` câmara e galeria), `lib/servicos/servico_notificacoes.dart` |
| RC11 | Testes | Concluído | `test/testes_unitarios_test.dart` e `test/testes_widget_test.dart` |
| RC12 | Repositório | Concluído | `lib/configuracoes.dart` (sem chaves sensíveis expostas) |

### Requisitos da Vertente B — Jogo com Flame (B1 a B10)

| ID | Requisito | Estado | Ficheiros de Implementação |
|---|---|---|---|
| B1 | Ecrãs fora do jogo | Concluído | 15 ecrãs (`iniciar_sessao.dart`, `registo.dart`, `nova_palavra_passe.dart`, `main.dart`, `classificacoes.dart`, `definicoes.dart`, `sobre.dart`, `carteira.dart`, `resumo_carteira.dart`, `loja.dart`, `seletor_skins.dart`, `conquistas.dart`, `painel_admin.dart`, `gestao_utilizadores.dart`, `gestao_jogo.dart`). |
| B2 | Perfis | Concluído | `lib/ecras/gestao_utilizadores.dart`, `lib/main.dart`, `lib/servicos/servico_perfil.dart` (Administrador e Jogador). |
| B3 | Ciclo de Jogo | Concluído | `lib/jogo.dart`, `lib/main.dart` (Menu -> Jogo -> Pausa com contagem decrescente -> Fim de jogo -> Pontuação). |
| B4 | Conteúdo | Concluído | `lib/jogo.dart` (5 Níveis com cores, velocidades e aberturas distintas). |
| B5 | Mecânicas Flame | Concluído | `lib/jogo.dart`, `lib/componentes/passaro.dart`, `lib/componentes/tubo.dart`, `lib/componentes/moeda.dart`, `lib/componentes/coracao.dart` (Física, colisões, moedas e corações). |
| B6 | Áudio | Concluído | `lib/jogo.dart`, `lib/ecras/definicoes.dart` (Música de fundo e efeitos sonoros com controlo nas definições e HUD). |
| B7 | Dados no Backend | Concluído | `lib/servicos/servico_pontuacoes.dart`, `lib/ecras/classificacoes.dart` (Pontuações no Supabase, vista de classificação e recorde pessoal). |
| B8 | Administração do Jogo | Concluído | `lib/ecras/gestao_jogo.dart`, `lib/servicos/servico_admin.dart` (Moderação de pontuações e alteração remota de parâmetros físicos). |
| B9 | Notificações do Jogo | Concluído | `lib/servicos/servico_notificacoes.dart`, `lib/servicos/gestor_missoes_diarias.dart` (Desafios diários, streak e comunicados em tempo real). |
| B10 | Recursos Gráficos | Concluído | `assets/`, `lib/ecras/sobre.dart`, `README.md` (Créditos de recursos e licenças). |

---

## Créditos de Recursos e Licenças

- **Efeitos Sonoros (`Coin.mp3`, `Fly.mp3`):** Recursos áudio sob licença Creative Commons Zero (CC0).
- **Ícones e Elementos Gráficos:** Bibliotecas de ícones Material Design Icons e Cupertino Icons.
- **Sprites e Imagens:** Logótipo e grafismo original localizados nas pastas `assets/` e `assets/images/`.

---

## Declaração de Utilização de Inteligência Artificial

De acordo com as regras da Unidade Curricular de Programação Móvel (2026), informa-se que foram utilizadas ferramentas de Inteligência Artificial como auxiliar de produtividade durante o projeto, nomeadamente no despiste de erros de código, na criação de estrutura base para testes automatizados e na revisão da documentação. Todas as decisões de arquitetura, lógica de jogo, design e validação final da aplicação foram realizadas pela equipa.
