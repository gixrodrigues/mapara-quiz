-- 001_initial_schema.sql
-- Esquema inicial do banco de dados Mapara Quiz
-- Execute no Supabase SQL Editor

-- Extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================
-- TABELAS PRINCIPAIS
-- ============================================================

-- Perfis de usuários (hosts e jogadores identificados)
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    avatar TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Quizzes (biblioteca + customizados)
CREATE TABLE quizzes (
    id TEXT PRIMARY KEY, -- 'geo-brasil', 'meu-abc123', etc.
    title TEXT NOT NULL,
    description TEXT,
    emoji TEXT,
    category TEXT,
    source TEXT CHECK (source IN ('seed', 'custom')) DEFAULT 'custom',
    questions JSONB NOT NULL, -- array completo de perguntas normalizadas
    author_id UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Salas de jogo
CREATE TABLE rooms (
    code TEXT PRIMARY KEY, -- K7X9M (5 chars)
    quiz_id TEXT NOT NULL REFERENCES quizzes(id),
    host_id UUID NOT NULL REFERENCES profiles(id),
    status TEXT CHECK (status IN ('lobby', 'question', 'reveal', 'final')) DEFAULT 'lobby',
    settings JSONB NOT NULL DEFAULT '{}',
    question_index INT DEFAULT -1,
    question_started_at TIMESTAMPTZ,
    question_ends_at TIMESTAMPTZ,
    correct_indexes INT[],
    round_stats JSONB,
    summary JSONB,
    history JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Participantes nas salas
CREATE TABLE participants (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    room_code TEXT NOT NULL REFERENCES rooms(code) ON DELETE CASCADE,
    user_id UUID REFERENCES profiles(id), -- NULL = jogador anônimo
    name TEXT NOT NULL,
    avatar TEXT,
    score INT DEFAULT 0,
    streak INT DEFAULT 0,
    best_streak INT DEFAULT 0,
    correct INT DEFAULT 0,
    answered INT DEFAULT 0,
    connected BOOLEAN DEFAULT TRUE,
    joined_at TIMESTAMPTZ DEFAULT NOW()
);

-- Respostas por pergunta
CREATE TABLE answers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    room_code TEXT NOT NULL REFERENCES rooms(code) ON DELETE CASCADE,
    question_index INT NOT NULL,
    participant_id UUID NOT NULL REFERENCES participants(id) ON DELETE CASCADE,
    answer_index INT NOT NULL,
    answered_at TIMESTAMPTZ DEFAULT NOW(),
    is_correct BOOLEAN,
    points INT DEFAULT 0,
    elapsed_ms INT,
    UNIQUE(room_code, question_index, participant_id)
);

-- Histórico de partidas finalizadas
CREATE TABLE matches (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    room_code TEXT NOT NULL,
    quiz_id TEXT NOT NULL REFERENCES quizzes(id),
    host_id UUID NOT NULL REFERENCES profiles(id),
    started_at TIMESTAMPTZ NOT NULL,
    finished_at TIMESTAMPTZ NOT NULL,
    total_questions INT NOT NULL,
    total_participants INT NOT NULL,
    settings JSONB NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Resultados finais (ranking + estatísticas)
CREATE TABLE match_results (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
    participant_id UUID NOT NULL REFERENCES participants(id),
    rank INT NOT NULL,
    name TEXT NOT NULL,
    avatar TEXT,
    score INT NOT NULL,
    correct INT NOT NULL,
    answered INT NOT NULL,
    best_streak INT NOT NULL,
    answer_times INT[],
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Chat da sala
CREATE TABLE chat_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    room_code TEXT NOT NULL REFERENCES rooms(code) ON DELETE CASCADE,
    participant_id UUID REFERENCES participants(id), -- NULL = host
    sender_name TEXT NOT NULL,
    text TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Reactions (emojis flutuantes)
CREATE TABLE reactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    room_code TEXT NOT NULL REFERENCES rooms(code) ON DELETE CASCADE,
    participant_id UUID REFERENCES participants(id), -- NULL = host
    sender_name TEXT NOT NULL,
    emoji TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- ÍNDICES PARA PERFORMANCE
-- ============================================================

CREATE INDEX idx_rooms_host ON rooms(host_id);
CREATE INDEX idx_rooms_status ON rooms(status);
CREATE INDEX idx_participants_room ON participants(room_code);
CREATE INDEX idx_participants_user ON participants(user_id);
CREATE INDEX idx_answers_room_question ON answers(room_code, question_index);
CREATE INDEX idx_chat_room_time ON chat_messages(room_code, created_at);
CREATE INDEX idx_reactions_room_time ON reactions(room_code, created_at);
CREATE INDEX idx_matches_host ON matches(host_id);