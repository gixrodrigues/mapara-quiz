// client/src/lib/socket.js
// Camada de compatibilidade: redireciona para Supabase Realtime
// Mantém a mesma API para não quebrar imports existentes

import { supabase } from './supabase.js'

// Reexportar supabase como socket para compatibilidade
export const socket = supabase

// Eventos mapeados para canais Supabase
export const socketEvents = {
  state: 'room',
  chat: 'chat',
  reaction: 'reaction',
  kicked: 'kicked',
  roomClosed: 'room:closed'
}

// Função helper para inscrever-se em uma sala (usada por useRoom antigo se necessário)
export function subscribeToRoom(code, callbacks) {
  return supabase.channel(`room:${code}`)
    .on('postgres_changes', {
      event: '*',
      schema: 'public',
      table: 'rooms',
      filter: `code=eq.${code}`
    }, (payload) => callbacks.onState?.(payload.new))
    .on('postgres_changes', {
      event: '*',
      schema: 'public',
      table: 'participants',
      filter: `room_code=eq.${code}`
    }, (payload) => callbacks.onParticipants?.(payload.new))
    .on('postgres_changes', {
      event: 'INSERT',
      schema: 'public',
      table: 'answers',
      filter: `room_code=eq.${code}`
    }, (payload) => callbacks.onAnswer?.(payload.new))
    .on('postgres_changes', {
      event: 'INSERT',
      schema: 'public',
      table: 'chat_messages',
      filter: `room_code=eq.${code}`
    }, (payload) => callbacks.onChat?.(payload.new))
    .on('postgres_changes', {
      event: 'INSERT',
      schema: 'public',
      table: 'reactions',
      filter: `room_code=eq.${code}`
    }, (payload) => callbacks.onReaction?.(payload.new))
    .subscribe()
}