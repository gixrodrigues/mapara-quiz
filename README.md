# Mapara — Quiz ao vivo

Clone melhorado do Kahoot, em português do Brasil, com salas reais, multiplayer em tempo real e um motor de pontuação que recompensa velocidade e sequência de acertos.

## O que tem aqui

- **Salas por código de 5 caracteres** — o apresentador cria a sala, jogadores entram no celular digitando o código
- **Sincronização autoritativa** — o servidor dita o tempo, a ordem das perguntas e o placar; nada fica no cliente
- **Pontuação por velocidade + streak** — acerto rápido = mais pontos; acertos seguidos multiplicam o ganho (até 2,5×)
- **Contagem regressiva 3-2-1** — antes de cada pergunta, todos veem o enunciado sem poder responder
- **Pódio final com estatísticas** — ranking, precisão da sala, tempo médio, maior sequência
- **Biblioteca de quizzes em pt-BR** — 5 temas prontos (Geografia, Ciências, Copa, Tech, Cultura)
- **Editor de quiz embutido** — crie, edite, duplique, exporte/importe JSON; salve no Supabase
- **Chat e reações emoji** — conversa da sala + reações flutuantes na tela do jogo
- **Acessibilidade** — modo daltônico (símbolos nas alternativas), respeita `prefers-reduced-motion`, atalhos de teclado
- **Som e confete** — gerados no navegador via Web Audio API, sem assets externos

## Stack

- **Monorepo** com `npm workspaces` (client only — backend é Supabase)
- **Backend:** **Supabase** (PostgreSQL + Realtime + Auth + Edge Functions SQL)
- **Frontend:** React 18 + Vite, React Router, CSS custom properties, sem UI kit
- **Deploy:** Firebase Hosting (frontend) + GitHub Actions (CI/CD)

## Estrutura

```
mapara-quiz/
├── package.json              # workspaces + scripts de topo
├── supabase/
│   ├── migrations/           # SQL: schema, RLS, functions, realtime
│   │   ├── 001_initial_schema.sql
│   │   ├── 002_security_policies.sql
│   │   ├── 003_game_functions.sql
│   │   └── 004_realtime.sql
│   └── seed.sql              # 5 quizzes seed em pt-BR
├── client/
│   ├── package.json
│   ├── vite.config.js
│   ├── index.html
│   └── src/
│       ├── main.jsx
│       ├── App.jsx
│       ├── lib/
│       │   ├── supabase.js   # Cliente Supabase + RPCs
│       │   ├── socket.js     # Compatibilidade (usa Supabase Realtime)
│       │   ├── prefs.jsx
│       │   ├── sound.js
│       │   ├── confetti.js
│       │   ├── storage.js
│       │   └── format.js
│       ├── hooks/
│       │   └── useRoom.js    # Hook principal (Supabase)
│       ├── components/       # UI reutilizável
│       ├── screens/          # Home, Join, Library, QuizEditor, Room, NotFound
│       └── styles/           # tokens.css, base.css, components.css
├── .github/workflows/
│   └── firebase-hosting-merge.yml  # Deploy automático
├── .env.example
├── SETUP_SUPABASE.md         # Guia completo de configuração
└── README.md
```

## Como rodar (Desenvolvimento Local)

```bash
# na raiz do projeto
npm install              # instala client (workspaces)

# Configure variáveis de ambiente
cp .env.example .env.local
# Edite .env.local com suas credenciais do Supabase

npm run dev              # sobe Vite em :5173 (backend via Supabase)
```

Abra `http://localhost:5173` no navegador.

> **Nota:** Não precisa rodar servidor backend local — o Supabase cuida de tudo (API, Realtime, Auth, Database).

### Produção (Build apenas)

```bash
npm run build            # builda o client em client/dist
# Deploy via Firebase Hosting (automático via GitHub Actions)
```

## Fluxo rápido

1. **Home** → clique em "Criar uma sala" → escolha um quiz da biblioteca
2. A sala abre com um **código** (ex.: `K7X9M`) — compartilhe com os jogadores
3. Jogadores entram em **/entrar** digitando o código e o nome
4. Apresentador aperta **Começar a partida**
5. Cada pergunta: contagem 3-2-1 → tela de alternativas → timer circular → revela gabarito + explicação → ranking parcial
6. No fim: **pódio animado**, estatísticas da sala, botão "Jogar de novo"

## Diferenças para o Kahoot original

| Kahoot | Mapara |
|--------|--------|
| Host vê ranking, jogador não | **Ranking ao vivo para todos** |
| Sem editor no app | **Editor completo** (criar/editar/importar/exportar) |
| Biblioteca só em inglês | **5 quizzes seed em pt-BR** + suporte a quizzes próprios |
| Pontuação só por velocidade | **Velocidade + sequência (streak)** |
| Sem chat | **Chat + reações emoji** na sala |
| Sem modo daltônico | **Símbolos (▲ ● ■ ◆ ★ ⬢) nas alternativas** |
| Assets de som/imagem | **Tudo sintético** (Web Audio + Canvas), zero download |

## Testes

```bash
npm test                 # roda a suíte do motor (16 testes - backend original)
# Backend Supabase: testar via SQL Editor no Dashboard
```

## Acessibilidade

- `prefers-reduced-motion` → animações desligadas
- Modo daltônico (⚙️ no topo) → símbolos nas 6 cores de resposta
- Contraste WCAG AA no modo palco
- Navegação por teclado em todas as telas
- `aria-live` no chat e nas reações

## Scripts úteis

| Comando | O que faz |
|---------|-----------|
| `npm run dev` | Dev com hot reload (Vite + Supabase) |
| `npm run build` | Build de produção do client |
| `npm test` | Testes do motor de salas (Node.js original) |

## Variáveis de Ambiente

Crie `.env.local` baseado no `.env.example`:

```bash
# Frontend (Vite) - Obrigatórias
VITE_SUPABASE_URL=https://seu-projeto.supabase.co
VITE_SUPABASE_ANON_KEY=sua-chave-anon-aqui
```

## Deploy em Produção (R$ 0/mês)

### Arquitetura: Firebase Hosting + Supabase

```
┌─────────────────────────────────────────────────────────────┐
│  FRONTEND → Firebase Hosting (grátis)                       │
│  https://mapara-quiz.web.app                                │
├─────────────────────────────────────────────────────────────┤
│  BACKEND → Supabase Free Tier (grátis, sem cartão)         │
│  • PostgreSQL: dados persistentes                           │
│  • Realtime: WebSocket para sincronização ao vivo          │
│  • Auth: anônimo (jogadores) + email (hosts)               │
│  • Functions SQL: lógica de jogo segura                     │
└─────────────────────────────────────────────────────────────┘
```

### Passo a Passo Rápido

1. **Supabase**: Crie projeto `mapara-quiz` → execute migrações em `supabase/migrations/` + `supabase/seed.sql` → ative Realtime nas tabelas
2. **Firebase**: Crie projeto `mapara-quiz` → ative Hosting → `firebase login:ci` para gerar token
3. **GitHub Secrets**: Adicione `FIREBASE_TOKEN`, `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`
4. **Deploy**: `git push origin main` → GitHub Actions faz build + deploy automático

📖 **Guia completo**: [SETUP_SUPABASE.md](SETUP_SUPABASE.md)

### Limites do Plano Gratuito

| Recurso | Limite | Suficiente para |
|---------|--------|-----------------|
| Database | 500 MB | ~10k partidas |
| Realtime conexões | 200 simultâneas | 100 jogadores + host |
| Realtime mensagens | 2M/mês | Uso escolar normal |
| Auth usuários | 50k MAU | Muitas salas |
| Firebase Hosting | 10 GB/mês transferência | Deploy diário OK |

## Licença

MIT — use, estude, modifique, compartilhe.

---

Feito com ⚡ para salas de aula, equipes e noites de quiz.