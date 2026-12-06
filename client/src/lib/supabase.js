// client/src/lib/supabase.js
// Cliente Supabase para Mapara Quiz
// Substitui socket.js - usa Supabase Realtime + PostgreSQL Functions

import { createClient } from '@supabase/supabase-js'

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL
const SUPABASE_ANON_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY

if (!SUPABASE_URL || !SUPABASE_ANON_KEY) {
  console.warn('⚠️ Variáveis VITE_SUPABASE_URL e VITE_SUPABASE_ANON_KEY não configuradas')
}

export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true
  },
  realtime: {
    params: {
      eventsPerSecond: 100 // limite do plano gratuito
    }
  }
})

// ============================================================
// TIPOS TYPESCRIPT (para referência - JS usa JSDoc)
// ============================================================

/**
 * @typedef {Object} RoomState
 * @property {string} code
 * @property {'lobby'|'question'|'reveal'|'final'} status
 * @property {Object} settings
 * @property {boolean} paused
 * @property {number|null} countdownEndsAt
 * @property {number} serverNow
 * @property {number} playerCount
 * @property {number} answeredCount
 * @property {Object} quiz
 * @property {number} questionIndex
 * @property {Object|null} question
 * @property {Array} players
 * @property {Array} leaderboard
 * @property {Array} liveDistribution
 * @property {Object|null} roundStats
 * @property {Object|null} summary
 * @property {Array} history
 */

/**
 * @typedef {Object} PlayerState
 * @property {string} id
 * @property {string} name
 * @property {string} avatar
 * @property {number} score
 * @property {number} streak
 * @property {number} bestStreak
 * @property {number} correct
 * @property {number} answered
 * @property {boolean} connected
 */

// ============================================================
// FUNÇÕES RPC (chamadas seguras ao backend)
// ============================================================

/** @returns {Promise<{data: RoomState, error: any}>} */
export async function rpcCreateRoom(quizId, settings, hostName, hostAvatar) {
  const { data, error } = await supabase.rpc('create_room', {
    p_quiz_id: quizId,
    p_settings: settings,
    p_host_name: hostName,
    p_host_avatar: hostAvatar
  })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcJoinRoom(code, name, avatar) {
  const { data, error } = await supabase.rpc('join_room', {
    p_code: code,
    p_name: name,
    p_avatar: avatar
  })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcStartGame(code) {
  const { data, error } = await supabase.rpc('start_game', { p_code: code })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcSubmitAnswer(code, answerIndex) {
  const { data, error } = await supabase.rpc('submit_answer', {
    p_code: code,
    p_answer_index: answerIndex
  })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcRevealQuestion(code) {
  const { data, error } = await supabase.rpc('reveal_question', { p_code: code })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcAdvanceQuestion(code) {
  const { data, error } = await supabase.rpc('advance_question', { p_code: code })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcFinishGame(code) {
  const { data, error } = await supabase.rpc('finish_game', { p_code: code })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcKickPlayer(code, participantId) {
  const { data, error } = await supabase.rpc('kick_player', {
    p_code: code,
    p_participant_id: participantId
  })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcUpdateRoomSettings(code, settings) {
  const { data, error } = await supabase.rpc('update_room_settings', {
    p_code: code,
    p_settings: settings
  })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcLeaveRoom(code) {
  const { data, error } = await supabase.rpc('leave_room', { p_code: code })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcSetAvatar(code, avatar) {
  const { data, error } = await supabase.rpc('set_avatar', {
    p_code: code,
    p_avatar: avatar
  })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcSendChatMessage(code, text) {
  const { data, error } = await supabase.rpc('send_chat_message', {
    p_code: code,
    p_text: text
  })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcSendReaction(code, emoji) {
  const { data, error } = await supabase.rpc('send_reaction', {
    p_code: code,
    p_emoji: emoji
  })
  return { data, error }
}

/** @returns {Promise<{data: RoomState, error: any}>} */
export async function rpcGetRoomState(code, role = 'player') {
  const { data, error } = await supabase.rpc('get_room_state', {
    p_code: code,
    p_role: role
  })
  return { data, error }
}

/** @returns {Promise<{data: any[], error: any}>} */
export async function rpcListQuizzes() {
  const { data, error } = await supabase.rpc('list_quizzes')
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcGetQuiz(id) {
  const { data, error } = await supabase.rpc('get_quiz', { p_id: id })
  return { data, error }
}

/** @returns {Promise<{data: any, error: any}>} */
export async function rpcSaveCustomQuiz(quiz) {
  const { data, error } = await supabase.rpc('save_custom_quiz', { p_quiz: quiz })
  return { data, error }
}

/** @returns {Promise<{data: boolean, error: any}>} */
export async function rpcDeleteCustomQuiz(id) {
  const { data, error } = await supabase.rpc('delete_custom_quiz', { p_id: id })
  return { data, error }
}

// ============================================================
// REALTIME SUBSCRIPTIONS
// ============================================================

/**
 * Inscreve-se nas mudanças de uma sala
 * @param {string} code - Código da sala
 * @param {Function} onStateChange - Callback quando estado muda
 * @returns {Object} Subscription object com método unsubscribe()
 */
export function subscribeToRoom(code, onStateChange) {
  const channel = supabase
    .channel(`room:${code}`)
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'rooms',
        filter: `code=eq.${code}`
      },
      (payload) => {
        // Recarregar estado completo da sala
        onStateChange('room', payload)
      }
    )
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'participants',
        filter: `room_code=eq.${code}`
      },
      (payload) => {
        onStateChange('participants', payload)
      }
    )
    .on(
      'postgres_changes',
      {
        event: 'INSERT',
        schema: 'public',
        table: 'answers',
        filter: `room_code=eq.${code}`
      },
      (payload) => {
        onStateChange('answers', payload)
      }
    )
    .on(
      'postgres_changes',
      {
        event: 'INSERT',
        schema: 'public',
        table: 'chat_messages',
        filter: `room_code=eq.${code}`
      },
      (payload) => {
        onStateChange('chat', payload)
      }
    )
    .on(
      'postgres_changes',
      {
        event: 'INSERT',
        schema: 'public',
        table: 'reactions',
        filter: `room_code=eq.${code}`
      },
      (payload) => {
        onStateChange('reaction', payload)
      }
    )
    .subscribe((status) => {
      console.log(`[Realtime] Sala ${code}: ${status}`)
    })

  return {
    unsubscribe: () => {
      supabase.removeChannel(channel)
    }
  }
}

// ============================================================
// AUTH HELPERS
// ============================================================

/** @returns {Promise<{user: any, error: any}>} */
export async function signInAnonymously() {
  const { data, error } = await supabase.auth.signInAnonymously()
  return { user: data?.user, error }
}

/** @returns {Promise<{user: any, error: any}>} */
export async function signInWithEmail(email, password) {
  const { data, error } = await supabase.auth.signInWithPassword({ email, password })
  return { user: data?.user, error }
}

/** @returns {Promise<{user: any, error: any}>} */
export async function signUpWithEmail(email, password, name) {
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: { data: { name } }
  })
  return { user: data?.user, error }
}

/** @returns {Promise<{error: any}>} */
export async function signOut() {
  const { error } = await supabase.auth.signOut()
  return { error }
}

/** @returns {Promise<{session: any, error: any}>} */
export async function getSession() {
  const { data, error } = await supabase.auth.getSession()
  return { session: data?.session, error }
}

/** @returns {Promise<{user: any, error: any}>} */
export async function getUser() {
  const { data, error } = await supabase.auth.getUser()
  return { user: data?.user, error }
}

/** @param {Function} callback */
export function onAuthStateChange(callback) {
  return supabase.auth.onAuthStateChange(callback)
}

// ============================================================
// STORAGE HELPERS (para avatars, exports, etc.)
// ============================================================

/** @returns {Promise<{data: any, error: any}>} */
export async function uploadAvatar(userId, file) {
  const fileName = `${userId}/${Date.now()}-${file.name}`
  const { data, error } = await supabase.storage
    .from('avatars')
    .upload(fileName, file, { upsert: true })
  return { data, error }
}

/** @returns {string} */
export function getAvatarUrl(path) {
  const { data } = supabase.storage.from('avatars').getPublicUrl(path)
  return data.publicUrl
}