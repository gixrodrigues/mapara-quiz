-- 003_game_functions.sql
-- Funções SQL seguras para lógica de jogo do Mapara Quiz
-- Execute no Supabase SQL Editor APÓS 001_initial_schema.sql e 002_security_policies.sql

-- ============================================================
-- CONFIGURAÇÕES DE PONTUAÇÃO (igual ao scoring.js original)
-- ============================================================

CREATE OR REPLACE FUNCTION calculate_score(
    p_is_correct BOOLEAN,
    p_elapsed_ms INT,
    p_duration_ms INT,
    p_streak_before INT DEFAULT 0
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_min_score CONSTANT INT := 300;
    v_max_score CONSTANT INT := 1000;
    v_streak_step CONSTANT NUMERIC := 0.15;
    v_streak_cap CONSTANT NUMERIC := 2.5;
    v_base INT;
    v_streak_mult NUMERIC;
    v_speed_ratio NUMERIC;
    v_points INT;
    v_label TEXT;
BEGIN
    IF NOT p_is_correct THEN
        RETURN jsonb_build_object(
            'points', 0,
            'base', 0,
            'streakMultiplier', 1.0,
            'speedRatio', 0.0,
            'label', 'errou'
        );
    END IF;

    v_duration := GREATEST(1, p_duration_ms);
    v_remaining := GREATEST(0, v_duration - LEAST(p_elapsed_ms, v_duration));
    v_speed_ratio := LEAST(1.0, v_remaining::NUMERIC / v_duration);
    v_base := ROUND(v_min_score + (v_max_score - v_min_score) * v_speed_ratio);
    v_streak_mult := LEAST(1.0 + v_streak_step * p_streak_before, v_streak_cap);
    v_points := ROUND(v_base * v_streak_mult);

    IF v_speed_ratio >= 0.75 THEN
        v_label := 'Relâmpago';
    ELSIF v_speed_ratio >= 0.45 THEN
        v_label := 'No tempo';
    ELSE
        v_label := 'Na última hora';
    END IF;

    RETURN jsonb_build_object(
        'points', v_points,
        'base', v_base,
        'streakMultiplier', ROUND(v_streak_mult::NUMERIC, 2),
        'speedRatio', ROUND(v_speed_ratio::NUMERIC, 3),
        'label', v_label
    );
END;
$$;

-- ============================================================
-- FUNÇÃO: CRIAR SALA (host only)
-- ============================================================

CREATE OR REPLACE FUNCTION create_room(
    p_quiz_id TEXT,
    p_settings JSONB DEFAULT '{}',
    p_host_name TEXT,
    p_host_avatar TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_code TEXT;
    v_room rooms%ROWTYPE;
    v_host_id UUID := auth.uid();
    v_participant participants%ROWTYPE;
    v_attempt INT := 0;
    v_chars CONSTANT TEXT := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    v_len CONSTANT INT := 5;
BEGIN
    -- Verificar quiz existe
    IF NOT EXISTS (SELECT 1 FROM quizzes WHERE id = p_quiz_id) THEN
        RAISE EXCEPTION 'Quiz não encontrado';
    END IF;

    -- Gerar código único
    LOOP
        v_code := '';
        FOR i IN 1..v_len LOOP
            v_code := v_code || substr(v_chars, floor(random() * length(v_chars) + 1)::INT, 1);
        END LOOP;
        EXIT WHEN NOT EXISTS (SELECT 1 FROM rooms WHERE code = v_code);
        v_attempt := v_attempt + 1;
        IF v_attempt >= 80 THEN
            v_code := 'Q' || substr(encode(gen_random_bytes(4), 'hex'), 1, 4);
            EXIT;
        END IF;
    END LOOP;

    -- Criar sala
    INSERT INTO rooms (code, quiz_id, host_id, settings, status)
    VALUES (v_code, p_quiz_id, v_host_id,
        jsonb_build_object(
            'questionTime', COALESCE(p_settings->>'questionTime', '25')::INT,
            'revealTime', COALESCE(p_settings->>'revealTime', '16')::INT,
            'autoAdvance', COALESCE(p_settings->>'autoAdvance', 'true')::BOOL,
            'countdown', COALESCE(p_settings->>'countdown', 'true')::BOOL,
            'sound', COALESCE(p_settings->>'sound', 'true')::BOOL
        ),
        'lobby')
    RETURNING * INTO v_room;

    -- Adicionar host como participante (para tracking)
    INSERT INTO participants (room_code, user_id, name, avatar, score, connected)
    VALUES (v_code, v_host_id, p_host_name, p_host_avatar, 0, true)
    RETURNING * INTO v_participant;

    RETURN jsonb_build_object(
        'code', v_room.code,
        'room', jsonb_build_object(
            'code', v_room.code,
            'status', v_room.status,
            'settings', v_room.settings,
            'quiz_id', v_room.quiz_id,
            'host_id', v_room.host_id
        ),
        'participant', jsonb_build_object(
            'id', v_participant.id,
            'name', v_participant.name,
            'avatar', v_participant.avatar
        )
    );
END;
$$;

-- ============================================================
-- FUNÇÃO: ENTRAR NA SALA (player)
-- ============================================================

CREATE OR REPLACE FUNCTION join_room(
    p_code TEXT,
    p_name TEXT,
    p_avatar TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
    v_participant participants%ROWTYPE;
    v_existing participants%ROWTYPE;
    v_user_id UUID := auth.uid(); -- pode ser NULL para anônimo
    v_clean_name TEXT := regexp_replace(trim(p_name), '\s+', ' ', 'g');
BEGIN
    -- Validar nome
    IF length(v_clean_name) < 2 THEN
        RAISE EXCEPTION 'Nome deve ter pelo menos 2 letras';
    END IF;
    IF length(v_clean_name) > 20 THEN
        v_clean_name := substr(v_clean_name, 1, 20);
    END IF;

    -- Buscar sala
    SELECT * INTO v_room FROM rooms WHERE code = upper(p_code);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sala não encontrada';
    END IF;

    IF v_room.status <> 'lobby' THEN
        RAISE EXCEPTION 'A partida já começou';
    END IF;

    -- Verificar se nome já existe na sala
    SELECT * INTO v_existing
    FROM participants
    WHERE room_code = v_room.code AND lower(name) = lower(v_clean_name);

    IF FOUND THEN
        IF v_existing.connected THEN
            RAISE EXCEPTION 'Nome já em uso nesta sala';
        ELSE
            -- Reconexão: reativar participante existente
            UPDATE participants
            SET connected = true, user_id = COALESCE(v_user_id, user_id), avatar = COALESCE(p_avatar, avatar)
            WHERE id = v_existing.id
            RETURNING * INTO v_participant;
        END IF;
    ELSE
        -- Novo participante
        INSERT INTO participants (room_code, user_id, name, avatar, score, connected)
        VALUES (v_room.code, v_user_id, v_clean_name, p_avatar, 0, true)
        RETURNING * INTO v_participant;
    END IF;

    RETURN jsonb_build_object(
        'code', v_room.code,
        'participantId', v_participant.id,
        'room', jsonb_build_object(
            'code', v_room.code,
            'status', v_room.status,
            'settings', v_room.settings,
            'quiz_id', v_room.quiz_id
        )
    );
END;
$$;

-- ============================================================
-- FUNÇÃO: INICIAR PARTIDA (host only)
-- ============================================================

CREATE OR REPLACE FUNCTION start_game(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
    v_quiz quizzes%ROWTYPE;
    v_question_count INT;
    v_first_question JSONB;
    v_duration_ms INT;
    v_countdown_ms INT;
BEGIN
    -- Verificar host
    SELECT * INTO v_room FROM rooms WHERE code = p_code AND host_id = auth.uid();
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Você não é o apresentador desta sala';
    END IF;

    IF v_room.status <> 'lobby' THEN
        RAISE EXCEPTION 'A partida já começou';
    END IF;

    -- Verificar se há jogadores
    IF NOT EXISTS (SELECT 1 FROM participants WHERE room_code = p_code AND connected = true AND user_id IS NOT NULL) THEN
        RAISE EXCEPTION 'Esperando pelo menos um jogador para começar';
    END IF;

    -- Buscar quiz
    SELECT * INTO v_quiz FROM quizzes WHERE id = v_room.quiz_id;
    v_question_count := jsonb_array_length(v_quiz.questions);

    IF v_question_count = 0 THEN
        RAISE EXCEPTION 'Este quiz não tem perguntas válidas';
    END IF;

    -- Primeira pergunta
    v_first_question := v_quiz.questions->0;
    v_duration_ms := COALESCE((v_first_question->>'time')::INT, v_room.settings->>'questionTime')::INT * 1000;
    v_duration_ms := GREATEST(5000, LEAST(60000, v_duration_ms));
    v_countdown_ms := CASE WHEN (v_room.settings->>'countdown')::BOOL THEN 3000 ELSE 0 END;

    -- Atualizar sala
    UPDATE rooms
    SET status = CASE WHEN v_countdown_ms > 0 THEN 'countdown' ELSE 'question' END,
        question_index = 0,
        question_started_at = CASE WHEN v_countdown_ms > 0 THEN NULL ELSE NOW() END,
        question_ends_at = CASE WHEN v_countdown_ms > 0 THEN NULL ELSE NOW() + (v_duration_ms || ' milliseconds')::INTERVAL END,
        countdown_ends_at = CASE WHEN v_countdown_ms > 0 THEN NOW() + (v_countdown_ms || ' milliseconds')::INTERVAL ELSE NULL END,
        answers = '{}'::JSONB,
        correct_indexes = (v_first_question->'correct')::INT[],
        round_stats = NULL,
        paused = false,
        updated_at = NOW()
    WHERE code = p_code
    RETURNING * INTO v_room;

    RETURN jsonb_build_object(
        'ok', true,
        'room', jsonb_build_object(
            'code', v_room.code,
            'status', v_room.status,
            'questionIndex', v_room.question_index,
            'questionStartedAt', v_room.question_started_at,
            'questionEndsAt', v_room.question_ends_at,
            'countdownEndsAt', v_room.countdown_ends_at,
            'correctIndexes', v_room.correct_indexes
        )
    );
END;
$$;

-- ============================================================
-- FUNÇÃO: ENVIAR RESPOSTA (player)
-- ============================================================

CREATE OR REPLACE FUNCTION submit_answer(
    p_code TEXT,
    p_answer_index INT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
    v_participant participants%ROWTYPE;
    v_quiz quizzes%ROWTYPE;
    v_question JSONB;
    v_answer_count INT;
    v_existing_answer answers%ROWTYPE;
BEGIN
    -- Buscar participante (pode ser anônimo)
    SELECT p.* INTO v_participant
    FROM participants p
    WHERE p.room_code = p_code
    AND (p.user_id = auth.uid() OR (p.user_id IS NULL AND auth.uid() IS NULL))
    AND p.connected = true
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Você não está em uma sala';
    END IF;

    -- Buscar sala
    SELECT * INTO v_room FROM rooms WHERE code = p_code;
    IF v_room.status <> 'question' THEN
        RAISE EXCEPTION 'A pergunta não está aberta';
    END IF;
    IF v_room.paused THEN
        RAISE EXCEPTION 'A partida está pausada';
    END IF;

    -- Verificar resposta duplicada
    SELECT * INTO v_existing_answer
    FROM answers
    WHERE room_code = p_code AND question_index = v_room.question_index AND participant_id = v_participant.id;
    IF FOUND THEN
        RAISE EXCEPTION 'Você já respondeu esta pergunta';
    END IF;

    -- Buscar quiz e pergunta
    SELECT * INTO v_quiz FROM quizzes WHERE id = v_room.quiz_id;
    v_question := v_quiz.questions->v_room.question_index;
    v_answer_count := jsonb_array_length(v_question->'answers');

    IF p_answer_index < 0 OR p_answer_index >= v_answer_count THEN
        RAISE EXCEPTION 'Resposta inválida';
    END IF;

    -- Registrar resposta
    INSERT INTO answers (room_code, question_index, participant_id, answer_index, answered_at)
    VALUES (p_code, v_room.question_index, v_participant.id, p_answer_index, NOW());

    RETURN jsonb_build_object('ok', true);
END;
$$;

-- ============================================================
-- FUNÇÃO: REVELAR RESPOSTA / FINALIZAR PERGUNTA (host)
-- ============================================================

CREATE OR REPLACE FUNCTION reveal_question(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
    v_quiz quizzes%ROWTYPE;
    v_question JSONB;
    v_correct_indexes INT[];
    v_participant participants%ROWTYPE;
    v_answer answers%ROWTYPE;
    v_distribution INT[];
    v_awards JSONB := '{}'::JSONB;
    v_score_result JSONB;
    v_elapsed_ms INT;
    v_duration_ms INT;
    v_is_correct BOOLEAN;
    v_points INT;
    v_new_streak INT;
    v_reveal_time_ms INT;
BEGIN
    -- Verificar host
    SELECT * INTO v_room FROM rooms WHERE code = p_code AND host_id = auth.uid();
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Você não é o apresentador desta sala';
    END IF;

    IF v_room.status NOT IN ('countdown', 'question') THEN
        RAISE EXCEPTION 'Não há pergunta em andamento';
    END IF;

    -- Se estava em countdown, pular para question
    IF v_room.status = 'countdown' THEN
        UPDATE rooms SET status = 'question', question_started_at = NOW(),
            question_ends_at = NOW() + ((COALESCE((v_quiz.questions->v_room.question_index->>'time')::INT, (v_room.settings->>'questionTime')::INT) * 1000) || ' milliseconds')::INTERVAL,
            countdown_ends_at = NULL,
            updated_at = NOW()
        WHERE code = p_code
        RETURNING * INTO v_room;
        RETURN jsonb_build_object('ok', true, 'skippedCountdown', true);
    END IF;

    -- Buscar quiz e pergunta
    SELECT * INTO v_quiz FROM quizzes WHERE id = v_room.quiz_id;
    v_question := v_quiz.questions->v_room.question_index;
    v_correct_indexes := v_room.correct_indexes;
    v_duration_ms := v_room.question_ends_at - v_room.question_started_at;
    v_duration_ms := EXTRACT(EPOCH FROM v_duration_ms)::INT * 1000;

    -- Calcular distribuição e pontuação
    v_distribution := ARRAY[]::INT[];
    FOR i IN 0..jsonb_array_length(v_question->'answers')-1 LOOP
        v_distribution := v_distribution || 0;
    END LOOP;

    FOR v_participant IN
        SELECT * FROM participants WHERE room_code = p_code
    LOOP
        SELECT * INTO v_answer
        FROM answers
        WHERE room_code = p_code AND question_index = v_room.question_index AND participant_id = v_participant.id;

        IF NOT FOUND THEN
            -- Não respondeu
            UPDATE participants SET streak = 0 WHERE id = v_participant.id;
            v_awards := v_awards || jsonb_build_object(v_participant.id::TEXT, jsonb_build_object(
                'isCorrect', false,
                'points', 0,
                'answerIndex', NULL,
                'elapsedMs', NULL,
                'newStreak', 0
            ));
            CONTINUE;
        END IF;

        v_distribution[v_answer.answer_index + 1] := v_distribution[v_answer.answer_index + 1] + 1;
        v_elapsed_ms := EXTRACT(EPOCH FROM (v_answer.answered_at - v_room.question_started_at))::INT * 1000;
        v_is_correct := v_answer.answer_index = ANY(v_correct_indexes);

        v_score_result := calculate_score(v_is_correct, v_elapsed_ms, v_duration_ms, v_participant.streak);
        v_points := (v_score_result->>'points')::INT;

        IF v_is_correct THEN
            v_new_streak := v_participant.streak + 1;
            UPDATE participants
            SET score = score + v_points,
                streak = v_new_streak,
                correct = correct + 1,
                answered = answered + 1,
                best_streak = GREATEST(best_streak, v_new_streak),
                answer_times = answer_times || v_elapsed_ms
            WHERE id = v_participant.id;
        ELSE
            v_new_streak := 0;
            UPDATE participants
            SET streak = 0,
                answered = answered + 1
            WHERE id = v_participant.id;
        END IF;

        UPDATE answers
        SET is_correct = v_is_correct, points = v_points, elapsed_ms = v_elapsed_ms
        WHERE id = v_answer.id;

        v_awards := v_awards || jsonb_build_object(v_participant.id::TEXT, jsonb_build_object(
            'isCorrect', v_is_correct,
            'points', v_points,
            'answerIndex', v_answer.answer_index,
            'elapsedMs', v_elapsed_ms,
            'newStreak', v_new_streak,
            'base', (v_score_result->>'base')::INT,
            'streakMultiplier', (v_score_result->>'streakMultiplier')::NUMERIC,
            'speedRatio', (v_score_result->>'speedRatio')::NUMERIC,
            'label', v_score_result->>'label'
        ));
    END LOOP;

    -- Atualizar sala para reveal
    v_reveal_time_ms := GREATEST(3000, (v_room.settings->>'revealTime')::INT * 1000);

    UPDATE rooms
    SET status = 'reveal',
        round_stats = jsonb_build_object(
            'reason', 'host',
            'questionIndex', v_room.question_index,
            'correctIndexes', v_correct_indexes,
            'distribution', v_distribution,
            'awards', v_awards,
            'answeredCount', (SELECT count(*) FROM answers WHERE room_code = p_code AND question_index = v_room.question_index)
        ),
        history = COALESCE(history, '[]'::JSONB) || jsonb_build_object(
            'index', v_room.question_index,
            'text', v_question->>'text',
            'emoji', v_question->>'emoji',
            'correctIndexes', v_correct_indexes,
            'distribution', v_distribution,
            'answeredCount', (SELECT count(*) FROM answers WHERE room_code = p_code AND question_index = v_room.question_index),
            'total', (SELECT count(*) FROM participants WHERE room_code = p_code)
        ),
        updated_at = NOW()
    WHERE code = p_code;

    RETURN jsonb_build_object('ok', true);
END;
$$;

-- ============================================================
-- FUNÇÃO: AVANÇAR PARA PRÓXIMA PERGUNTA (host)
-- ============================================================

CREATE OR REPLACE FUNCTION advance_question(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
    v_quiz quizzes%ROWTYPE;
    v_next_question JSONB;
    v_duration_ms INT;
    v_countdown_ms INT;
BEGIN
    SELECT * INTO v_room FROM rooms WHERE code = p_code AND host_id = auth.uid();
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Você não é o apresentador desta sala';
    END IF;

    IF v_room.status = 'countdown' THEN
        -- Pular countdown e ir para pergunta
        RETURN reveal_question(p_code);
    END IF;

    IF v_room.status = 'question' THEN
        -- Finalizar pergunta atual
        RETURN reveal_question(p_code);
    END IF;

    IF v_room.status <> 'reveal' THEN
        RAISE EXCEPTION 'Não há pergunta para avançar';
    END IF;

    -- Verificar se é última pergunta
    SELECT * INTO v_quiz FROM quizzes WHERE id = v_room.quiz_id;
    IF v_room.question_index + 1 >= jsonb_array_length(v_quiz.questions) THEN
        -- Finalizar jogo
        RETURN finish_game(p_code);
    END IF;

    -- Próxima pergunta
    v_next_question := v_quiz.questions->(v_room.question_index + 1);
    v_duration_ms := COALESCE((v_next_question->>'time')::INT, (v_room.settings->>'questionTime')::INT) * 1000;
    v_duration_ms := GREATEST(5000, LEAST(60000, v_duration_ms));
    v_countdown_ms := CASE WHEN (v_room.settings->>'countdown')::BOOL THEN 3000 ELSE 0 END;

    UPDATE rooms
    SET question_index = question_index + 1,
        status = CASE WHEN v_countdown_ms > 0 THEN 'countdown' ELSE 'question' END,
        question_started_at = CASE WHEN v_countdown_ms > 0 THEN NULL ELSE NOW() END,
        question_ends_at = CASE WHEN v_countdown_ms > 0 THEN NULL ELSE NOW() + (v_duration_ms || ' milliseconds')::INTERVAL END,
        countdown_ends_at = CASE WHEN v_countdown_ms > 0 THEN NOW() + (v_countdown_ms || ' milliseconds')::INTERVAL ELSE NULL END,
        correct_indexes = (v_next_question->'correct')::INT[],
        round_stats = NULL,
        paused = false,
        updated_at = NOW()
    WHERE code = p_code
    RETURNING * INTO v_room;

    RETURN jsonb_build_object(
        'ok', true,
        'room', jsonb_build_object(
            'code', v_room.code,
            'status', v_room.status,
            'questionIndex', v_room.question_index,
            'questionStartedAt', v_room.question_started_at,
            'questionEndsAt', v_room.question_ends_at,
            'countdownEndsAt', v_room.countdown_ends_at,
            'correctIndexes', v_room.correct_indexes
        )
    );
END;
$$;

-- ============================================================
-- FUNÇÃO: FINALIZAR JOGO (host)
-- ============================================================

CREATE OR REPLACE FUNCTION finish_game(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
    v_quiz quizzes%ROWTYPE;
    v_match matches%ROWTYPE;
    v_participant participants%ROWTYPE;
    v_total_answers INT;
    v_total_correct INT;
    v_all_times INT[];
    v_avg_time INT;
    v_fastest_time INT;
    v_best_streak INT;
BEGIN
    SELECT * INTO v_room FROM rooms WHERE code = p_code AND host_id = auth.uid();
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Você não é o apresentador desta sala';
    END IF;

    IF v_room.status = 'lobby' THEN
        -- Sala no lobby: apenas deletar
        DELETE FROM rooms WHERE code = p_code;
        RETURN jsonb_build_object('ok', true, 'closed', true);
    END IF;

    SELECT * INTO v_quiz FROM quizzes WHERE id = v_room.quiz_id;

    -- Criar registro da partida
    INSERT INTO matches (room_code, quiz_id, host_id, started_at, finished_at, total_questions, total_participants, settings)
    VALUES (v_room.code, v_room.quiz_id, v_room.host_id, v_room.created_at, NOW(),
        jsonb_array_length(v_quiz.questions),
        (SELECT count(*) FROM participants WHERE room_code = p_code),
        v_room.settings)
    RETURNING * INTO v_match;

    -- Estatísticas globais
    SELECT
        COALESCE(SUM(answered), 0),
        COALESCE(SUM(correct), 0),
        COALESCE(ARRAY_AGG(t) FILTER (WHERE t IS NOT NULL), '{}'::INT[]),
        COALESCE(MAX(best_streak), 0)
    INTO v_total_answers, v_total_correct, v_all_times, v_best_streak
    FROM participants WHERE room_code = p_code;

    v_avg_time := CASE WHEN array_length(v_all_times, 1) > 0 THEN
        (SELECT AVG(x)::INT FROM unnest(v_all_times) AS x) ELSE 0 END;
    v_fastest_time := CASE WHEN array_length(v_all_times, 1) > 0 THEN
        (SELECT MIN(x)::INT FROM unnest(v_all_times) AS x) ELSE 0 END;

    -- Salvar resultados
    FOR v_participant IN
        SELECT * FROM participants WHERE room_code = p_code ORDER BY score DESC, joined_at ASC
    LOOP
        INSERT INTO match_results (match_id, participant_id, rank, name, avatar, score, correct, answered, best_streak, answer_times)
        VALUES (v_match.id, v_participant.id,
            (SELECT COUNT(*) + 1 FROM match_results mr2 WHERE mr2.match_id = v_match.id AND mr2.score > v_participant.score),
            v_participant.name, v_participant.avatar, v_participant.score,
            v_participant.correct, v_participant.answered, v_participant.best_streak, v_participant.answer_times);
    END LOOP;

    -- Atualizar sala para final
    UPDATE rooms
    SET status = 'final',
        summary = jsonb_build_object(
            'totalQuestions', jsonb_array_length(v_quiz.questions),
            'totalAnswers', v_total_answers,
            'totalCorrect', v_total_correct,
            'accuracy', CASE WHEN v_total_answers > 0 THEN v_total_correct::NUMERIC / v_total_answers ELSE 0 END,
            'averageTimeMs', v_avg_time,
            'fastestAnswerMs', v_fastest_time,
            'bestStreak', v_best_streak
        ),
        updated_at = NOW()
    WHERE code = p_code;

    RETURN jsonb_build_object(
        'ok', true,
        'summary', jsonb_build_object(
            'totalQuestions', jsonb_array_length(v_quiz.questions),
            'totalAnswers', v_total_answers,
            'totalCorrect', v_total_correct,
            'accuracy', CASE WHEN v_total_answers > 0 THEN v_total_correct::NUMERIC / v_total_answers ELSE 0 END,
            'averageTimeMs', v_avg_time,
            'fastestAnswerMs', v_fastest_time,
            'bestStreak', v_best_streak
        )
    );
END;
$$;

-- ============================================================
-- FUNÇÕES AUXILIARES
-- ============================================================

-- Host: kick player
CREATE OR REPLACE FUNCTION kick_player(p_code TEXT, p_participant_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM rooms WHERE code = p_code AND host_id = auth.uid()) THEN
        RAISE EXCEPTION 'Você não é o apresentador desta sala';
    END IF;

    DELETE FROM participants WHERE id = p_participant_id AND room_code = p_code;
    RETURN jsonb_build_object('ok', true);
END;
$$;

-- Host: update settings
CREATE OR REPLACE FUNCTION update_room_settings(p_code TEXT, p_settings JSONB)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
BEGIN
    SELECT * INTO v_room FROM rooms WHERE code = p_code AND host_id = auth.uid();
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Você não é o apresentador desta sala';
    END IF;
    IF v_room.status <> 'lobby' THEN
        RAISE EXCEPTION 'Configurações só mudam antes de começar';
    END IF;

    UPDATE rooms
    SET settings = jsonb_build_object(
        'questionTime', GREATEST(5, LEAST(60, COALESCE(p_settings->>'questionTime', settings->>'questionTime')::INT))),
        'revealTime', GREATEST(3, LEAST(60, COALESCE(p_settings->>'revealTime', settings->>'revealTime')::INT))),
        'autoAdvance', COALESCE(p_settings->>'autoAdvance', settings->>'autoAdvance')::BOOL,
        'countdown', COALESCE(p_settings->>'countdown', settings->>'countdown')::BOOL,
        'sound', COALESCE(p_settings->>'sound', settings->>'sound')::BOOL
    ),
    updated_at = NOW()
    WHERE code = p_code
    RETURNING * INTO v_room;

    RETURN jsonb_build_object('ok', true, 'settings', v_room.settings);
END;
$$;

-- Player: leave room
CREATE OR REPLACE FUNCTION leave_room(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_participant participants%ROWTYPE;
BEGIN
    SELECT * INTO v_participant
    FROM participants
    WHERE room_code = p_code
    AND (user_id = auth.uid() OR (user_id IS NULL AND auth.uid() IS NULL))
    LIMIT 1;

    IF FOUND THEN
        UPDATE participants SET connected = false WHERE id = v_participant.id;
    END IF;
    RETURN jsonb_build_object('ok', true);
END;
$$;

-- Player: set avatar
CREATE OR REPLACE FUNCTION set_avatar(p_code TEXT, p_avatar TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_participant participants%ROWTYPE;
BEGIN
    SELECT * INTO v_participant
    FROM participants
    WHERE room_code = p_code
    AND (user_id = auth.uid() OR (user_id IS NULL AND auth.uid() IS NULL))
    LIMIT 1;

    IF FOUND THEN
        UPDATE participants SET avatar = substr(p_avatar, 1, 4) WHERE id = v_participant.id;
    END IF;
    RETURN jsonb_build_object('ok', true);
END;
$$;

-- Send chat message
CREATE OR REPLACE FUNCTION send_chat_message(p_code TEXT, p_text TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_participant participants%ROWTYPE;
    v_sender_name TEXT;
    v_room rooms%ROWTYPE;
BEGIN
    -- Verificar se é host
    SELECT * INTO v_room FROM rooms WHERE code = p_code AND host_id = auth.uid();
    IF FOUND THEN
        v_sender_name := 'Apresentador';
    ELSE
        SELECT * INTO v_participant
        FROM participants
        WHERE room_code = p_code
        AND (user_id = auth.uid() OR (user_id IS NULL AND auth.uid() IS NULL))
        LIMIT 1;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Você não está em uma sala';
        END IF;
        v_sender_name := v_participant.name;
    END IF;

    INSERT INTO chat_messages (room_code, participant_id, sender_name, text)
    VALUES (p_code,
        CASE WHEN v_room.host_id = auth.uid() THEN NULL ELSE v_participant.id END,
        v_sender_name,
        substr(regexp_replace(p_text, '\s+', ' ', 'g'), 1, 240)
    );

    RETURN jsonb_build_object('ok', true);
END;
$$;

-- Send reaction
CREATE OR REPLACE FUNCTION send_reaction(p_code TEXT, p_emoji TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_participant participants%ROWTYPE;
    v_sender_name TEXT;
    v_room rooms%ROWTYPE;
    v_allowed_emojis CONSTANT TEXT[] := ARRAY['🔥','😂','🎉','😮','😱','👏','💡','😍','🤔','😎'];
BEGIN
    IF p_emoji <> ALL(v_allowed_emojis) THEN
        RAISE EXCEPTION 'Reação desconhecida';
    END IF;

    SELECT * INTO v_room FROM rooms WHERE code = p_code AND host_id = auth.uid();
    IF FOUND THEN
        v_sender_name := 'Apresentador';
    ELSE
        SELECT * INTO v_participant
        FROM participants
        WHERE room_code = p_code
        AND (user_id = auth.uid() OR (user_id IS NULL AND auth.uid() IS NULL))
        LIMIT 1;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Você não está em uma sala';
        END IF;
        v_sender_name := v_participant.name;
    END IF;

    INSERT INTO reactions (room_code, participant_id, sender_name, emoji)
    VALUES (p_code,
        CASE WHEN v_room.host_id = auth.uid() THEN NULL ELSE v_participant.id END,
        v_sender_name, p_emoji);

    RETURN jsonb_build_object('ok', true);
END;
$$;

-- Get room state (para sincronização inicial)
CREATE OR REPLACE FUNCTION get_room_state(p_code TEXT, p_role TEXT DEFAULT 'player')
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_room rooms%ROWTYPE;
    v_quiz quizzes%ROWTYPE;
    v_question JSONB;
    v_participants JSONB;
    v_leaderboard JSONB;
    v_distribution INT[];
    v_reveal BOOLEAN;
BEGIN
    SELECT * INTO v_room FROM rooms WHERE code = p_code;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sala não encontrada';
    END IF;

    -- Verificar acesso
    IF p_role = 'host' THEN
        IF v_room.host_id <> auth.uid() THEN
            RAISE EXCEPTION 'Você não é o apresentador desta sala';
        END IF;
    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM participants
            WHERE room_code = p_code AND (user_id = auth.uid() OR user_id IS NULL)
        ) THEN
            RAISE EXCEPTION 'Você não está nesta sala';
        END IF;
    END IF;

    SELECT * INTO v_quiz FROM quizzes WHERE id = v_room.quiz_id;
    v_reveal := v_room.status IN ('reveal', 'final');
    v_question := v_quiz.questions->v_room.question_index;

    -- Montar pergunta pública
    IF v_question IS NOT NULL THEN
        v_question := jsonb_build_object(
            'index', v_room.question_index,
            'total', jsonb_array_length(v_quiz.questions),
            'id', v_question->>'id',
            'text', v_question->>'text',
            'emoji', v_question->>'emoji',
            'answers', (
                SELECT jsonb_agg(jsonb_build_object(
                    'index', idx,
                    'text', ans->>'text',
                    'emoji', ans->>'emoji',
                    'correct', CASE WHEN v_reveal THEN (idx = ANY(v_room.correct_indexes)) ELSE NULL END
                )) FROM jsonb_array_elements(v_question->'answers') WITH ORDINALITY AS a(ans, idx)
            ),
            'explanation', CASE WHEN v_reveal THEN v_question->>'explanation' ELSE NULL END,
            'durationMs', EXTRACT(EPOCH FROM (v_room.question_ends_at - v_room.question_started_at))::INT * 1000,
            'startedAt', EXTRACT(EPOCH FROM v_room.question_started_at)::BIGINT * 1000,
            'endsAt', EXTRACT(EPOCH FROM v_room.question_ends_at)::BIGINT * 1000,
            'paused', v_room.paused
        );
    END IF;

    -- Participantes e leaderboard
    SELECT jsonb_agg(jsonb_build_object(
        'id', id, 'name', name, 'avatar', avatar, 'score', score,
        'streak', streak, 'bestStreak', best_streak, 'correct', correct,
        'answered', answered, 'connected', connected
    ) ORDER BY score DESC, joined_at ASC)
    INTO v_leaderboard
    FROM participants WHERE room_code = p_code;

    IF p_role = 'host' THEN
        SELECT jsonb_agg(jsonb_build_object(
            'id', id, 'name', name, 'avatar', avatar, 'score', score,
            'streak', streak, 'answered', EXISTS(SELECT 1 FROM answers a WHERE a.participant_id = p.id AND a.question_index = v_room.question_index),
            'connected', connected
        ))
        INTO v_participants
        FROM participants p WHERE room_code = p_code;

        -- Distribuição ao vivo
        SELECT ARRAY(
            SELECT COUNT(*) FROM answers
            WHERE room_code = p_code AND question_index = v_room.question_index AND answer_index = idx
        ) INTO v_distribution
        FROM generate_series(0, jsonb_array_length(v_question->'answers')-1) AS idx;

        RETURN jsonb_build_object(
            'code', v_room.code, 'status', v_room.status, 'settings', v_room.settings,
            'paused', v_room.paused, 'countdownEndsAt', EXTRACT(EPOCH FROM v_room.countdown_ends_at)::BIGINT * 1000,
            'serverNow', EXTRACT(EPOCH FROM NOW())::BIGINT * 1000,
            'playerCount', (SELECT COUNT(*) FROM participants WHERE room_code = p_code),
            'answeredCount', (SELECT COUNT(*) FROM answers WHERE room_code = p_code AND question_index = v_room.question_index),
            'quiz', jsonb_build_object(
                'id', v_quiz.id, 'title', v_quiz.title, 'description', v_quiz.description,
                'emoji', v_quiz.emoji, 'category', v_quiz.category,
                'questionCount', jsonb_array_length(v_quiz.questions)
            ),
            'questionIndex', v_room.question_index, 'question', v_question,
            'players', v_participants, 'leaderboard', v_leaderboard,
            'liveDistribution', v_distribution, 'roundStats', v_room.round_stats,
            'summary', v_room.summary, 'history', v_room.history
        );
    ELSE
        -- Player view
        DECLARE
            v_me participants%ROWTYPE;
            v_my_answer answers%ROWTYPE;
            v_my_award JSONB;
        BEGIN
            SELECT * INTO v_me FROM participants
            WHERE room_code = p_code AND (user_id = auth.uid() OR user_id IS NULL) LIMIT 1;

            IF v_me IS NOT NULL THEN
                SELECT * INTO v_my_answer FROM answers
                WHERE room_code = p_code AND question_index = v_room.question_index AND participant_id = v_me.id;

                IF v_room.round_stats IS NOT NULL THEN
                    v_my_award := v_room.round_stats->'awards'->>v_me.id::TEXT;
                END IF;
            END IF;

            SELECT jsonb_agg(jsonb_build_object(
                'id', id, 'name', name, 'avatar', avatar, 'score', score,
                'streak', streak, 'answered', EXISTS(SELECT 1 FROM answers a WHERE a.participant_id = p.id AND a.question_index = v_room.question_index),
                'connected', connected
            ))
            INTO v_participants
            FROM participants p WHERE room_code = p_code;

            RETURN jsonb_build_object(
                'code', v_room.code, 'status', v_room.status, 'settings', v_room.settings,
                'paused', v_room.paused, 'countdownEndsAt', EXTRACT(EPOCH FROM v_room.countdown_ends_at)::BIGINT * 1000,
                'serverNow', EXTRACT(EPOCH FROM NOW())::BIGINT * 1000,
                'playerCount', (SELECT COUNT(*) FROM participants WHERE room_code = p_code),
                'answeredCount', (SELECT COUNT(*) FROM answers WHERE room_code = p_code AND question_index = v_room.question_index),
                'quiz', jsonb_build_object(
                    'id', v_quiz.id, 'title', v_quiz.title, 'description', v_quiz.description,
                    'emoji', v_quiz.emoji, 'category', v_quiz.category,
                    'questionCount', jsonb_array_length(v_quiz.questions)
                ),
                'questionIndex', v_room.question_index, 'question', v_question,
                'you', CASE WHEN v_me IS NOT NULL THEN jsonb_build_object(
                    'id', v_me.id, 'name', v_me.name, 'avatar', v_me.avatar,
                    'score', v_me.score, 'streak', v_me.streak, 'bestStreak', v_me.best_streak,
                    'correct', v_me.correct, 'answered', v_me.answered
                ) END,
                'myAnswer', CASE WHEN v_my_answer IS NOT NULL THEN jsonb_build_object(
                    'answerIndex', v_my_answer.answer_index, 'at', EXTRACT(EPOCH FROM v_my_answer.answered_at)::BIGINT * 1000
                ) END,
                'award', v_my_award,
                'players', v_participants, 'leaderboard', v_leaderboard,
                'roundStats', CASE WHEN v_room.round_stats IS NOT NULL THEN jsonb_build_object(
                    'correctIndexes', v_room.round_stats->'correctIndexes',
                    'distribution', v_room.round_stats->'distribution',
                    'answeredCount', v_room.round_stats->'answeredCount'
                ) END,
                'summary', v_room.summary
            );
        END;
    END IF;
END;
$$;

-- List quizzes
CREATE OR REPLACE FUNCTION list_quizzes()
RETURNS SETOF quizzes
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT * FROM quizzes
    WHERE source = 'seed' OR author_id = auth.uid()
    ORDER BY source DESC, title ASC;
END;
$$;

-- Get quiz
CREATE OR REPLACE FUNCTION get_quiz(p_id TEXT)
RETURNS quizzes
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_quiz quizzes%ROWTYPE;
BEGIN
    SELECT * INTO v_quiz FROM quizzes WHERE id = p_id;
    IF NOT FOUND THEN
        RETURN NULL;
    END IF;
    -- Verificar acesso
    IF v_quiz.source = 'custom' AND v_quiz.author_id <> auth.uid() THEN
        -- Verificar se é host de sala usando esse quiz
        IF NOT EXISTS (SELECT 1 FROM rooms WHERE quiz_id = p_id AND host_id = auth.uid()) THEN
            -- Verificar se é participante de sala usando esse quiz
            IF NOT EXISTS (
                SELECT 1 FROM participants p
                JOIN rooms r ON r.code = p.room_code
                WHERE r.quiz_id = p_id AND (p.user_id = auth.uid() OR p.user_id IS NULL)
            ) THEN
                RETURN NULL;
            END IF;
        END IF;
    END IF;
    RETURN v_quiz;
END;
$$;

-- Save custom quiz
CREATE OR REPLACE FUNCTION save_custom_quiz(p_quiz JSONB)
RETURNS quizzes
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_quiz quizzes%ROWTYPE;
    v_id TEXT;
    v_normalized JSONB;
BEGIN
    v_id := COALESCE(p_quiz->>'id', 'meu-' || substr(encode(gen_random_bytes(8), 'hex'), 1, 8));

    -- Normalizar quiz (similar ao rooms.js)
    v_normalized := jsonb_build_object(
        'id', v_id,
        'title', substr(COALESCE(p_quiz->>'title', 'Quiz sem título'), 1, 80),
        'description', substr(COALESCE(p_quiz->>'description', ''), 1, 200),
        'emoji', substr(COALESCE(p_quiz->>'emoji', '✨'), 1, 8),
        'category', substr(COALESCE(p_quiz->>'category', 'Geral'), 1, 40),
        'source', 'custom',
        'questions', (
            SELECT jsonb_agg(q ORDER BY idx)
            FROM jsonb_array_elements(p_quiz->'questions') WITH ORDINALITY AS elem(q_raw, idx)
            CROSS JOIN LATERAL (
                SELECT jsonb_build_object(
                    'id', COALESCE(q_raw->>'id', 'q' || idx || '-' || substr(encode(gen_random_bytes(6), 'hex'), 1, 6)),
                    'text', substr(COALESCE(q_raw->>'text', ''), 1, 300),
                    'emoji', substr(COALESCE(q_raw->>'emoji', ''), 1, 8),
                    'answers', (
                        SELECT jsonb_agg(jsonb_build_object(
                            'text', substr(COALESCE(ans->>'text', ans_raw), 1, 120),
                            'emoji', substr(COALESCE(ans->>'emoji', ''), 1, 8)
                        )) FROM jsonb_array_elements(q_raw->'answers') AS ans_raw
                        CROSS JOIN LATERAL (SELECT COALESCE(ans_raw->>'text', ans_raw::TEXT) AS text) AS ans
                        WHERE (COALESCE(ans_raw->>'text', ans_raw::TEXT)) IS NOT NULL
                        AND trim(COALESCE(ans_raw->>'text', ans_raw::TEXT)) <> ''
                        LIMIT 6
                    ),
                    'correct', (
                        SELECT jsonb_agg(idx - 1) FROM jsonb_array_elements(
                            CASE
                                WHEN jsonb_typeof(q_raw->'correct') = 'array' THEN q_raw->'correct'
                                ELSE jsonb_build_array(q_raw->'correct')
                            END
                        ) WITH ORDINALITY AS c(val, idx)
                        WHERE (val)::INT >= 0 AND (val)::INT < jsonb_array_length(
                            (SELECT jsonb_agg(jsonb_build_object('text', substr(COALESCE(a->>'text', a_raw), 1, 120)))
                             FROM jsonb_array_elements(q_raw->'answers') AS a_raw
                             CROSS JOIN LATERAL (SELECT COALESCE(a_raw->>'text', a_raw::TEXT) AS text) AS a
                             WHERE (COALESCE(a_raw->>'text', a_raw::TEXT)) IS NOT NULL
                             AND trim(COALESCE(a_raw->>'text', a_raw::TEXT)) <> ''
                        )
                    ),
                    'explanation', substr(COALESCE(q_raw->>'explanation', ''), 1, 400),
                    'time', CASE WHEN (q_raw->>'time')::INT BETWEEN 5 AND 60 THEN (q_raw->>'time')::INT ELSE NULL END
                )
            ) AS normalized_q
            WHERE (SELECT jsonb_array_length(normalized_q.normalized_q->'answers')) >= 2
            AND jsonb_array_length(normalized_q.normalized_q->'correct') > 0
            AND trim(normalized_q.normalized_q->>'text') <> ''
            LIMIT 60
        )
    );

    IF jsonb_array_length(v_normalized->'questions') = 0 THEN
        RAISE EXCEPTION 'O quiz precisa de pelo menos uma pergunta válida';
    END IF;

    INSERT INTO quizzes (id, title, description, emoji, category, source, questions, author_id)
    VALUES (v_normalized->>'id', v_normalized->>'title', v_normalized->>'description',
        v_normalized->>'emoji', v_normalized->>'category', 'custom',
        v_normalized->'questions', auth.uid())
    ON CONFLICT (id) DO UPDATE SET
        title = EXCLUDED.title,
        description = EXCLUDED.description,
        emoji = EXCLUDED.emoji,
        category = EXCLUDED.category,
        questions = EXCLUDED.questions,
        updated_at = NOW()
    RETURNING * INTO v_quiz;

    RETURN v_quiz;
END;
$$;

-- Delete custom quiz
CREATE OR REPLACE FUNCTION delete_custom_quiz(p_id TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    DELETE FROM quizzes WHERE id = p_id AND source = 'custom' AND author_id = auth.uid();
    RETURN FOUND;
END;
$$;