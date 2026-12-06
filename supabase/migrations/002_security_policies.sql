-- 002_security_policies.sql
-- Políticas de segurança (Row Level Security) para Mapara Quiz
-- Execute no Supabase SQL Editor APÓS 001_initial_schema.sql

-- ============================================================
-- HABILITAR RLS EM TODAS AS TABELAS
-- ============================================================

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE quizzes ENABLE ROW LEVEL SECURITY;
ALTER TABLE rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE answers ENABLE ROW LEVEL SECURITY;
ALTER TABLE matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE match_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE reactions ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- POLÍTICAS PARA PROFILES
-- ============================================================

-- Usuário vê e edita apenas seu próprio perfil
CREATE POLICY "profiles_select_own" ON profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "profiles_insert_own" ON profiles
    FOR INSERT WITH CHECK (auth.uid() = id);

CREATE POLICY "profiles_update_own" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- Hosts podem ver perfis de participantes de suas salas
CREATE POLICY "profiles_select_room_participants" ON profiles
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM rooms r
            JOIN participants p ON p.room_code = r.code
            WHERE r.host_id = auth.uid() AND p.user_id = profiles.id
        )
    );

-- ============================================================
-- POLÍTICAS PARA QUIZZES
-- ============================================================

-- Todos podem ler quizzes seed (biblioteca pública)
CREATE POLICY "quizzes_select_seed" ON quizzes
    FOR SELECT USING (source = 'seed');

-- Usuário autenticado vê seus próprios quizzes customizados
CREATE POLICY "quizzes_select_own_custom" ON quizzes
    FOR SELECT USING (source = 'custom' AND author_id = auth.uid());

-- Host pode ler quiz da sala que está apresentando
CREATE POLICY "quizzes_select_host_room" ON quizzes
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM rooms WHERE rooms.host_id = auth.uid() AND rooms.quiz_id = quizzes.id
        )
    );

-- Jogador pode ler quiz da sala em que está participando
CREATE POLICY "quizzes_select_player_room" ON quizzes
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM participants
            WHERE participants.room_code IN (
                SELECT code FROM rooms WHERE rooms.quiz_id = quizzes.id
            )
            AND (participants.user_id = auth.uid() OR participants.user_id IS NULL)
        )
    );

-- Usuário autenticado cria quizzes customizados
CREATE POLICY "quizzes_insert_custom" ON quizzes
    FOR INSERT WITH CHECK (
        source = 'custom' AND author_id = auth.uid()
    );

-- Autor pode atualizar seus quizzes customizados
CREATE POLICY "quizzes_update_own" ON quizzes
    FOR UPDATE USING (source = 'custom' AND author_id = auth.uid());

-- Autor pode excluir seus quizzes customizados
CREATE POLICY "quizzes_delete_own" ON quizzes
    FOR DELETE USING (source = 'custom' AND author_id = auth.uid());

-- ============================================================
-- POLÍTICAS PARA ROOMS (SALAS)
-- ============================================================

-- Host vê suas próprias salas
CREATE POLICY "rooms_select_host" ON rooms
    FOR SELECT USING (host_id = auth.uid());

-- Participante vê a sala em que está
CREATE POLICY "rooms_select_participant" ON rooms
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM participants
            WHERE participants.room_code = rooms.code
            AND (participants.user_id = auth.uid() OR participants.user_id IS NULL)
        )
    );

-- Host cria salas
CREATE POLICY "rooms_insert_host" ON rooms
    FOR INSERT WITH CHECK (host_id = auth.uid());

-- Host atualiza sua sala (iniciar, avançar, finalizar, configurações)
CREATE POLICY "rooms_update_host" ON rooms
    FOR UPDATE USING (host_id = auth.uid());

-- Host exclui sua sala (apenas se estiver no lobby)
CREATE POLICY "rooms_delete_host" ON rooms
    FOR DELETE USING (host_id = auth.uid() AND status = 'lobby');

-- ============================================================
-- POLÍTICAS PARA PARTICIPANTS
-- ============================================================

-- Host vê participantes de suas salas
CREATE POLICY "participants_select_host" ON participants
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM rooms WHERE rooms.host_id = auth.uid() AND rooms.code = participants.room_code
        )
    );

-- Participante vê a si mesmo e outros na mesma sala
CREATE POLICY "participants_select_room" ON participants
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM participants p2
            WHERE p2.room_code = participants.room_code
            AND (p2.user_id = auth.uid() OR p2.user_id IS NULL)
        )
    );

-- Qualquer um (incluindo anônimo) pode entrar na sala (INSERT via RPC)
CREATE POLICY "participants_insert_join" ON participants
    FOR INSERT WITH CHECK (true);

-- Participante atualiza seus próprios dados (avatar, etc.)
CREATE POLICY "participants_update_own" ON participants
    FOR UPDATE USING (
        user_id = auth.uid() OR user_id IS NULL
    );

-- Host pode remover participantes (kick)
CREATE POLICY "participants_delete_host" ON participants
    FOR DELETE USING (
        EXISTS (
            SELECT 1 FROM rooms WHERE rooms.host_id = auth.uid() AND rooms.code = participants.room_code
        )
    );

-- ============================================================
-- POLÍTICAS PARA ANSWERS
-- ============================================================

-- Host vê todas as respostas de suas salas
CREATE POLICY "answers_select_host" ON answers
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM rooms WHERE rooms.host_id = auth.uid() AND rooms.code = answers.room_code
        )
    );

-- Participante vê apenas suas próprias respostas
CREATE POLICY "answers_select_own" ON answers
    FOR SELECT USING (
        participant_id IN (
            SELECT id FROM participants WHERE user_id = auth.uid() OR user_id IS NULL
        )
    );

-- Participante envia resposta (INSERT via RPC segura)
CREATE POLICY "answers_insert_player" ON answers
    FOR INSERT WITH CHECK (true);

-- ============================================================
-- POLÍTICAS PARA MATCHES E MATCH_RESULTS
-- ============================================================

-- Host vê suas partidas
CREATE POLICY "matches_select_host" ON matches
    FOR SELECT USING (host_id = auth.uid());

-- Participante vê partidas em que jogou
CREATE POLICY "matches_select_participant" ON matches
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM match_results mr
            JOIN participants p ON p.id = mr.participant_id
            WHERE mr.match_id = matches.id
            AND (p.user_id = auth.uid() OR p.user_id IS NULL)
        )
    );

-- Resultados: host vê tudo, participante vê seu resultado
CREATE POLICY "match_results_select_host" ON match_results
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM matches WHERE matches.host_id = auth.uid() AND matches.id = match_results.match_id
        )
    );

CREATE POLICY "match_results_select_own" ON match_results
    FOR SELECT USING (
        participant_id IN (
            SELECT id FROM participants WHERE user_id = auth.uid() OR user_id IS NULL
        )
    );

-- ============================================================
-- POLÍTICAS PARA CHAT_MESSAGES
-- ============================================================

-- Todos na sala veem mensagens
CREATE POLICY "chat_select_room" ON chat_messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM participants
            WHERE participants.room_code = chat_messages.room_code
            AND (participants.user_id = auth.uid() OR participants.user_id IS NULL)
        )
        OR EXISTS (
            SELECT 1 FROM rooms WHERE rooms.host_id = auth.uid() AND rooms.code = chat_messages.room_code
        )
    );

-- Participante ou host envia mensagem
CREATE POLICY "chat_insert_room" ON chat_messages
    FOR INSERT WITH CHECK (true);

-- ============================================================
-- POLÍTICAS PARA REACTIONS
-- ============================================================

-- Todos na sala veem reactions
CREATE POLICY "reactions_select_room" ON reactions
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM participants
            WHERE participants.room_code = reactions.room_code
            AND (participants.user_id = auth.uid() OR participants.user_id IS NULL)
        )
        OR EXISTS (
            SELECT 1 FROM rooms WHERE rooms.host_id = auth.uid() AND rooms.code = reactions.room_code
        )
    );

-- Participante ou host envia reaction
CREATE POLICY "reactions_insert_room" ON reactions
    FOR INSERT WITH CHECK (true);

-- ============================================================
-- FUNÇÕES AUXILIARES PARA RLS
-- ============================================================

-- Verifica se usuário é host da sala
CREATE OR REPLACE FUNCTION is_room_host(room_code TEXT)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
AS $$
    SELECT EXISTS (
        SELECT 1 FROM rooms WHERE code = room_code AND host_id = auth.uid()
    );
$$;

-- Verifica se usuário é participante da sala
CREATE OR REPLACE FUNCTION is_room_participant(room_code TEXT)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
AS $$
    SELECT EXISTS (
        SELECT 1 FROM participants
        WHERE room_code = is_room_participant.room_code
        AND (user_id = auth.uid() OR user_id IS NULL)
    );
$$;