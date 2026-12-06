-- 004_realtime.sql
-- Configuração do Supabase Realtime para Mapara Quiz
-- Execute no Supabase SQL Editor APÓS as migrações anteriores

-- ============================================================
-- HABILITAR REALTIME NAS TABELAS NECESSÁRIAS
-- ============================================================

-- Publicar tabelas no Realtime
ALTER PUBLICATION supabase_realtime ADD TABLE rooms;
ALTER PUBLICATION supabase_realtime ADD TABLE participants;
ALTER PUBLICATION supabase_realtime ADD TABLE answers;
ALTER PUBLICATION supabase_realtime ADD TABLE chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE reactions;

-- ============================================================
-- CONFIGURAR REPLICA IDENTITY PARA CAPTURAR DADOS ANTIGOS/NOVOS
-- ============================================================

ALTER TABLE rooms REPLICA IDENTITY FULL;
ALTER TABLE participants REPLICA IDENTITY FULL;
ALTER TABLE answers REPLICA IDENTITY FULL;
ALTER TABLE chat_messages REPLICA IDENTITY FULL;
ALTER PUBLICATION supabase_realtime ADD TABLE matches;
ALTER PUBLICATION supabase_realtime ADD TABLE match_results;
ALTER TABLE matches REPLICA IDENTITY FULL;
ALTER TABLE match_results REPLICA IDENTITY FULL;

-- ============================================================
-- FUNÇÕES PARA FILTRAR EVENTOS REALTIME POR SALA
-- ============================================================

-- View para filtrar eventos de participantes por sala (usada no frontend)
CREATE OR REPLACE VIEW room_participants AS
SELECT p.*, r.code as room_code
FROM participants p
JOIN rooms r ON r.code = p.room_code;

-- View para respostas por sala
CREATE OR REPLACE VIEW room_answers AS
SELECT a.*, r.code as room_code
FROM answers a
JOIN rooms r ON r.code = a.room_code;

-- View para chat por sala
CREATE OR REPLACE VIEW room_chat AS
SELECT c.*, r.code as room_code
FROM chat_messages c
JOIN rooms r ON r.code = c.room_code;

-- View para reactions por sala
CREATE OR REPLACE VIEW room_reactions AS
SELECT r.*, rm.code as room_code
FROM reactions r
JOIN rooms rm ON rm.code = r.room_code;

-- ============================================================
-- NOTA: No Supabase Dashboard, configure os canais Realtime:
-- Vá em Database → Realtime → Tables
-- Ative: rooms, participants, answers, chat_messages, reactions
-- Isso permite que o frontend escute mudanças via supabase.channel()
-- ============================================================