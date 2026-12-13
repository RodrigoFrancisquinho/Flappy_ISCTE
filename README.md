# Flappy ISCTE - Projeto de Programação Móvel 2026

O Flappy ISCTE é uma aplicação móvel desenvolvida em Flutter com o motor Flame e backend no Supabase, que inclui autenticação, base de dados PostgreSQL, armazenamento de ficheiros e funcionalidades em tempo real. A aplicação conta ainda com notificações locais e suporte para tema claro e escuro.

Este projeto foi realizado no âmbito da unidade curricular de Programação Móvel (PROGMOB 2026) no ISCTE - Instituto Universitário de Lisboa, enquadrado na Vertente B (Jogo com Flame).

---

## Funcionalidades Principais

### Autenticação e Perfis
O sistema permite registar novos utilizadores, iniciar e encerrar sessão, assim como recuperar a palavra-passe por e-mail com suporte a links diretos no Android e Web. Existem dois tipos de acesso: Jogador e Administrador. Cada utilizador pode personalizar o perfil alterando o nome, foto de perfil (carregada para o Supabase Storage) e preferências de som.

### Tema Claro e Escuro
O utilizador pode alternar entre o Modo Claro, Modo Escuro ou seguir as definições do sistema. Esta preferência é guardada no dispositivo através do `GestorTema`. As cores dos ecrãs Flutter adaptam-se ao tema escolhido, mantendo o ecrã de jogo Flame com o seu aspeto original.

### Jogo e Mecânicas
O jogo foi construído com o motor Flame e inclui gravidade, saltos, velocidade progressiva e colisão por caixa delimitadora (hitbox). A progressão faz-se ao longo de 5 níveis com cores de fundo adaptadas ao momento do dia e ao nível do jogo.

Durante a partida, os canos surgem como obstáculos. Entre os canos podem surgir moedas para apanhar ou, com 5% de probabilidade, um coração que concede +1 vida extra ao jogador. Existe ainda um sistema de escudos protetores com invencibilidade temporária e a possibilidade de usar um boost de moedas. Durante o jogo, é possível abrir o menu de pausa para retomar, reiniciar ou voltar ao menu principal.

### Loja de Pássaros e Skins
Através do ecrã da Loja (`lib/ecras/loja.dart`), os jogadores podem gastar as moedas acumuladas para comprar e equipar diferentes skins de pássaros. O estado das skins compradas e equipadas é guardado na conta do utilizador no Supabase.

### Missões Diárias e Streak
Estão disponíveis 3 missões diárias com três níveis de dificuldade (Bronze, Prata e Ouro). Ao cumprir os objetivos (passar canos, apanhar moedas ou atingir pontuações especificas), o jogador ganha moedas. Manter a sequência de dias consecutivos a jogar (streak de 1 a 7 dias) aumenta a recompensa e atribui um bónus extra de 50 moedas ao fim da semana.

### Carteira e Transações
A Carteira apresenta o saldo de moedas do utilizador em tempo real, permite a sincronização manual e exibe o histórico com as últimas transações e recompensas obtidas nas missões e partidas.

### Notificações Locais e Globais
A aplicação envia uma notificação local às 10h00 a lembrar o jogador das missões diárias. Caso existam missões por concluir, é enviada uma segunda notificação às 20h00. Se todas as missões forem concluídas antes dessa hora, a notificação das 20h00 é cancelada. O administrador pode também enviar avisos globais que chegam em tempo real aos utilizadores através do Supabase Realtime.

### Painel de Administração
Os utilizadores com permissões de administrador têm acesso a ecrãs de gestão onde podem consultar a lista de utilizadores, pesquisar por nome, filtrar e bloquear ou desbloquear contas. Podem também moderar e apagar pontuações da classificação, alterar os parâmetros de física do jogo (gravidade, vidas iniciais e boost) e enviar notificações globais.

---

## Tecnologias e Pacotes

- Flutter SDK (versão igual ou superior a 3.13.4)
- Flame (engine de jogo 2D) e Flame Audio (áudio e efeitos sonoros)
- Supabase Flutter (autenticação, base de dados PostgreSQL, storage e realtime)
- Flutter Local Notifications e Timezone (agendamento de notificações)
- SharedPreferences (guardar preferências locais)
- Image Picker (seleção de imagem de perfil)

---

## Instruções de Instalação e Execução

1. Clonar o repositório:
   git clone https://github.com/RodrigoFrancisquinho/Flappy_ISCTE.git
   cd Flappy_ISCTE

2. Instalar as dependências:
   flutter pub get

3. Executar os testes:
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
├── jogo.dart                      # Lógica principal do jogo Flame (física, níveis, áudio e pausa)
├── componentes/
│   ├── passaro.dart               # Componente do jogador (salto, gravidade e vidas)
│   ├── tubo.dart                  # Obstáculos e pontuação
│   └── moeda.dart                 # Moedas e corações colecionáveis
├── servicos/
│   ├── gestor_tema.dart           # Alternância de tema claro/escuro
│   ├── gestor_loja.dart           # Gestão da loja de skins e catálogo de pássaros
│   ├── servico_autenticacao.dart  # Operações de login, registo e recuperação de conta
│   ├── servico_perfil.dart        # Leitura e atualização do perfil do utilizador
│   ├── servico_pontuacoes.dart    # Registo de pontuações e consulta da classificação
│   ├── servico_admin.dart         # Moderação de utilizadores e física do jogo
│   ├── gestor_missoes_diarias.dart# Gestão de missões diárias, streak e histórico de transações
│   └── servico_notificacoes.dart  # Notificações locais e mensagens globais via Realtime
└── ecras/
    ├── iniciar_sessao.dart        # Ecrã de login
    ├── registo.dart               # Ecrã de registo de utilizador
    ├── nova_palavra_passe.dart    # Redefinição de palavra-passe
    ├── classificacoes.dart        # Tabela classificativa dos melhores jogadores
    ├── definicoes.dart            # Definições de conta, som e tema
    ├── sobre.dart                 # Ecrã com informação sobre o projeto e créditos
    ├── carteira.dart              # Ecrã de saldo e moedas
    ├── resumo_carteira.dart       # Histórico de transações da carteira
    ├── loja.dart                  # Ecrã da loja de skins de pássaros
    ├── painel_admin.dart          # Painel de administração
    ├── gestao_utilizadores.dart   # Gestão e bloqueio de utilizadores
    ├── gestao_jogo.dart           # Moderação do jogo e envio de avisos globais
    └── desafios_diarios.dart      # Ecrã de missões diárias e acompanhamento do streak
```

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
| RC8 | Gestão de Estado | Concluído | `lib/servicos/gestor_missoes_diarias.dart`, `lib/servicos/gestor_loja.dart`, `lib/servicos/gestor_tema.dart`, `lib/jogo.dart`, `lib/main.dart` |
| RC9 | Robustez | Concluído | `lib/ecras/iniciar_sessao.dart`, `lib/ecras/registo.dart`, `lib/ecras/classificacoes.dart`, `lib/ecras/definicoes.dart` |
| RC10 | Recurso Nativo | Concluído | `lib/ecras/definicoes.dart` (`image_picker`), `lib/servicos/servico_notificacoes.dart` |
| RC11 | Testes | Concluído | `test/testes_unitarios_test.dart` e `test/testes_widget_test.dart` |
| RC12 | Repositório | Concluído | `lib/configuracoes.dart` (sem chaves expostas) |

### Requisitos da Vertente B - Jogo com Flame (B1 a B10)

| ID | Requisito | Estado | Ficheiros de Implementação |
|---|---|---|---|
| B1 | Ecrãs fora do jogo | Concluído | 13 Ecrãs (`iniciar_sessao.dart`, `registo.dart`, `nova_palavra_passe.dart`, `main.dart`, `classificacoes.dart`, `definicoes.dart`, `sobre.dart`, `carteira.dart`, `resumo_carteira.dart`, `loja.dart`, `painel_admin.dart`, `gestao_utilizadores.dart`, `gestao_jogo.dart`). |
| B2 | Perfis | Concluído | `lib/ecras/gestao_utilizadores.dart`, `lib/main.dart`, `lib/servicos/servico_perfil.dart` (Administrador e Jogador). |
| B3 | Ciclo de Jogo | Concluído | `lib/jogo.dart`, `lib/main.dart` (Menu -> Jogo -> Pausa -> Game Over -> Pontuação com reinício). |
| B4 | Conteúdo | Concluído | `lib/jogo.dart` (5 Níveis com cores e velocidades distintas). |
| B5 | Mecânicas Flame | Concluído | `lib/jogo.dart`, `lib/componentes/passaro.dart`, `lib/componentes/tubo.dart`, `lib/componentes/moeda.dart` (Física, colisões, moedas e corações). |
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
