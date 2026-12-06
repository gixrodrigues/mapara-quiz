# Guia de Configuração: Mapara Quiz com Supabase + Firebase

## 🎯 Arquitetura Final
```
┌─────────────────────────────────────────────────────────────┐
│  FRONTEND (React + Vite) → Firebase Hosting (GRÁTIS)       │
│  https://mapara-quiz.web.app                                │
├─────────────────────────────────────────────────────────────┤
│  BACKEND (Supabase)                                         │
│  • PostgreSQL: dados persistentes (salas, quizzes, users)  │
│  • Realtime: WebSocket para sincronização ao vivo          │
│  • Auth: anônimo (jogadores) + email (hosts)               │
│  • Functions: lógica de jogo segura (SQL)                  │
│  https://your-project.supabase.co                          │
├─────────────────────────────────────────────────────────────┤
│  CI/CD: GitHub Actions (deploy automático)                 │
└─────────────────────────────────────────────────────────────┘
```

**Custo: R$ 0,00/mês** (dentro dos limites gratuitos)

---

## 📋 Passo a Passo

### 1️⃣ Criar Projeto no Supabase

1. Acesse [supabase.com](https://supabase.com) e crie conta (grátis, sem cartão)
2. Clique em **"New Project"**
3. Configure:
   - **Name**: `mapara-quiz`
   - **Database Password**: gere uma senha forte (salve!)
   - **Region**: `South America (São Paulo)` - mais próximo dos usuários
4. Aguarde a criação (~2 min)

### 2️⃣ Executar Migrações SQL

No Supabase Dashboard → **SQL Editor** → **New Query**, execute **em ordem**:

#### 2.1 Schema Inicial
```sql
-- Copie e cole o conteúdo de: supabase/migrations/001_initial_schema.sql
```

#### 2.2 Políticas de Segurança (RLS)
```sql
-- Copie e cole o conteúdo de: supabase/migrations/002_security_policies.sql
```

#### 2.3 Funções de Jogo (RPCs)
```sql
-- Copie e cole o conteúdo de: supabase/migrations/003_game_functions.sql
```

#### 2.4 Configuração Realtime
```sql
-- Copie e cole o conteúdo de: supabase/migrations/004_realtime.sql
```

#### 2.5 Dados Iniciais (Quizzes Seed)
```sql
-- Copie e cole o conteúdo de: supabase/seed.sql
```

### 3️⃣ Configurar Realtime

No Supabase Dashboard → **Database** → **Realtime**:
1. Ative as tabelas: `rooms`, `participants`, `answers`, `chat_messages`, `reactions`
2. Salve

### 4️⃣ Obter Credenciais

No Supabase Dashboard → **Settings** → **API**:
- **Project URL** → `VITE_SUPABASE_URL`
- **anon public** key → `VITE_SUPABASE_ANON_KEY`

### 5️⃣ Configurar Firebase Hosting

#### 5.1 Criar Projeto Firebase
1. Acesse [console.firebase.google.com](https://console.firebase.google.com)
2. **"Add project"** → `mapara-quiz`
3. Desative Google Analytics (opcional)
3. No menu lateral: **Hosting** → **Get started**

#### 5.2 Gerar Token CI
No terminal local:
```bash
npm install -g firebase-tools
firebase login
firebase login:ci
# Copie o token gerado
```

### 6️⃣ Configurar GitHub Secrets

No GitHub → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**:

| Secret | Valor |
|--------|-------|
| `FIREBASE_TOKEN` | Token do `firebase login:ci` |
| `VITE_SUPABASE_URL` | Project URL do Supabase |
| `VITE_SUPABASE_ANON_KEY` | Chave anon do Supabase |

### 7️⃣ Desenvolvimento Local

```bash
# 1. Clonar e instalar
git clone https://github.com/gixrodrigues/mapara-quiz.git
cd mapara-quiz
npm install

# 2. Criar .env.local
cp .env.example .env.local
# Edite .env.local com suas credenciais Supabase

# 3. Rodar
npm run dev
# Frontend: http://localhost:5173
# (Backend roda via Supabase - não precisa de servidor local)
```

### 8️⃣ Deploy

```bash
git add .
git commit -m "feat: migrar para Supabase + Firebase"
git push origin main
# GitHub Actions fará build + deploy automático
```

---

## 🔧 Estrutura de Arquivos Criados

```
mapara-quiz/
├── supabase/
│   ├── migrations/
│   │   ├── 001_initial_schema.sql      # Tabelas e índices
│   │   ├── 002_security_policies.sql   # RLS policies
│   │   ├── 003_game_functions.sql      # RPCs seguras (SQL)
│   │   └── 004_realtime.sql            # Config Realtime
│   └── seed.sql                        # 5 quizzes em PT-BR
├── client/
│   ├── src/
│   │   ├── lib/
│   │   │   ├── supabase.js             # Cliente Supabase + RPCs
│   │   │   └── socket.js               # Compatibilidade (usa Supabase)
│   │   └── hooks/
│   │       └── useRoom.js              # Hook principal (Supabase)
│   └── package.json                    # + @supabase/supabase-js
├── .github/workflows/
│   └── firebase-hosting-merge.yml      # Deploy automático
└── .env.example                        # Variáveis de ambiente
```

---

## 🎮 Fluxo de Uso

### Host (Apresentador)
1. Acesse `/` → **"Criar uma sala"**
2. Escolha quiz da biblioteca
3. Sala criada com código (ex: `K7X9M`)
4. Compartilhe código com jogadores
5. Clique **"Começar a partida"**

### Jogadores
1. Acesse `/entrar`
2. Digite código da sala + nome
3. Aguarde host iniciar
4. Responda no celular

### Funcionalidades Preservadas
✅ Salas por código de 5 caracteres
✅ Contagem 3-2-1 antes de cada pergunta
✅ Pontuação por velocidade + streak (até 2.5×)
✅ Ranking ao vivo para TODOS (host + jogadores)
✅ Pódio final animado com estatísticas
✅ Chat + reações emoji flutuantes
✅ Modo daltônico (símbolos nas alternativas)
✅ Editor de quiz completo (criar/editar/importar/exportar)
✅ 5 quizzes seed em PT-BR
✅ Acessibilidade (WCAG AA, reduced motion, teclado)
✅ Som e confete sintéticos (Web Audio + Canvas)

---

## 📊 Limites do Plano Gratuito

| Recurso | Limite | Impacto |
|---------|--------|---------|
| Database | 500 MB | ~10k partidas |
| Realtime conexões | 200 simultâneas | 100 jogadores + host |
| Realtime mensagens | 2M/mês | Partidas normais OK |
| Auth usuários | 50k MAU | Suficiente |
| Storage | 1 GB | Avatars/exports |
| Firebase Hosting | 10 GB/mês transferência | OK para uso escolar |
| GitHub Actions | 2000 min/mês | Deploy diário OK |

---

## 🐛 Troubleshooting

### "Failed to fetch" no Supabase
- Verifique se `VITE_SUPABASE_URL` e `VITE_SUPABASE_ANON_KEY` estão corretos
- Confirme se o projeto Supabase está ativo (não pausado por inatividade)

### Realtime não conecta
- No Supabase Dashboard → Database → Realtime: verifique se tabelas estão ativas
- Teste no SQL Editor: `SELECT * FROM rooms LIMIT 1;`

### Erro de RLS (permission denied)
- Verifique se as policies do `002_security_policies.sql` foram aplicadas
- Host deve estar autenticado (email/senha), jogadores usam auth anônimo

### Build falha no GitHub Actions
- Confirme se os 3 secrets estão configurados exatamente como acima
- Verifique logs do workflow para detalhes

---

## 🔄 Próximos Passos Opcionais

1. **Domínio personalizado**: No Firebase Hosting → **Add custom domain**
2. **Analytics**: Ativar Firebase Analytics ou Supabase Logs
3. **Monitoramento**: Supabase Dashboard → **Logs** → **Realtime**
4. **Backup**: Configurar backups automáticos no Supabase (Settings → Database → Backups)

---

## 📞 Suporte

- **Supabase Docs**: https://supabase.com/docs
- **Firebase Hosting**: https://firebase.google.com/docs/hosting
- **Issues**: https://github.com/gixrodrigues/mapara-quiz/issues

---

**Arquitetura validada para 100 jogadores simultâneos, R$ 0/mês, sem cartão de crédito.**