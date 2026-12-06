import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import {
  supabase,
  rpcCreateRoom,
  rpcJoinRoom,
  rpcStartGame,
  rpcRevealQuestion,
  rpcAdvanceQuestion,
  rpcFinishGame,
  rpcKickPlayer,
  rpcUpdateRoomSettings,
  rpcSubmitAnswer,
  rpcLeaveRoom,
  rpcSetAvatar,
  rpcSendChatMessage,
  rpcSendReaction,
  rpcGetRoomState,
  signInAnonymously,
  onAuthStateChange
} from '../lib/supabase.js'
import { getPlayerName, setPlayerName } from '../lib/storage.js'

export function useRoom(code, role) {
  const [state, setState] = useState(null)
  const [status, setStatus] = useState('connecting')
  const [error, setError] = useState('')
  const [messages, setMessages] = useState([])
  const [reactions, setReactions] = useState([])
  const offsetRef = useRef(0)
  const subscriptionRef = useRef(null)
  const isMountedRef = useRef(true)
  const playerIdRef = useRef(null)

  // Horário do servidor, corrigido pelo clock skew do cliente.
  const now = useCallback(() => Date.now() + offsetRef.current, [])

  // Garantir autenticação anônima para jogadores
  useEffect(() => {
    const { data: { subscription } } = onAuthStateChange(async (event, session) => {
      if (event === 'SIGNED_OUT' && role === 'player') {
        // Reconectar anonimamente
        await signInAnonymously()
      }
    })
    return () => subscription.unsubscribe()
  }, [role])

  useEffect(() => {
    if (!code) return undefined

    isMountedRef.current = true
    const upper = String(code).toUpperCase()

    // Função para carregar estado inicial da sala
    const loadRoomState = async () => {
      try {
        const { data, error } = await rpcGetRoomState(upper, role)
        if (error) throw error
        if (!isMountedRef.current) return

        offsetRef.current = (data.serverNow || Date.now()) - Date.now()
        setState(data)
        setStatus('ready')
        setError('')

        // Guardar playerId se for player
        if (role === 'player' && data.you) {
          playerIdRef.current = data.you.id
        }
      } catch (err) {
        if (!isMountedRef.current) return
        setError(err.message || 'Erro ao carregar a sala')
        setStatus('error')
      }
    }

    // Entrar na sala
    const enter = async () => {
      setStatus('connecting')
      try {
        if (role === 'host') {
          // Host: anexar à sala existente (RPC get_room_state já valida)
          await loadRoomState()
        } else {
          // Player: garantir auth anônimo e entrar
          const { error: authError } = await signInAnonymously()
          if (authError) throw authError

          const name = getPlayerName()
          if (!name) {
            setError('Falta o seu nome para entrar na sala.')
            setStatus('error')
            return
          }

          const { data, error } = await rpcJoinRoom(upper, name, '')
          if (error) throw error

          playerIdRef.current = data.participantId
          await loadRoomState()
        }
      } catch (err) {
        if (!isMountedRef.current) return
        setError(err.message || 'Não foi possível entrar na sala.')
        setStatus('error')
      }
    }

    // Inscrever-se no Realtime
    const subscribe = () => {
      subscriptionRef.current = supabase.channel(`room:${upper}`)
        .on('postgres_changes', {
          event: '*',
          schema: 'public',
          table: 'rooms',
          filter: `code=eq.${upper}`
        }, async (payload) => {
          // Recarregar estado completo quando a sala muda
          await loadRoomState()
        })
        .on('postgres_changes', {
          event: '*',
          schema: 'public',
          table: 'participants',
          filter: `room_code=eq.${upper}`
        }, async () => {
          await loadRoomState()
        })
        .on('postgres_changes', {
          event: 'INSERT',
          schema: 'public',
          table: 'answers',
          filter: `room_code=eq.${upper}`
        }, async () => {
          await loadRoomState()
        })
        .on('postgres_changes', {
          event: 'INSERT',
          schema: 'public',
          table: 'chat_messages',
          filter: `room_code=eq.${upper}`
        }, (payload) => {
          if (!isMountedRef.current) return
          const msg = payload.new
          setMessages((prev) => [...prev.slice(-80), {
            id: msg.id,
            from: msg.sender_name,
            text: msg.text,
            ts: new Date(msg.created_at).getTime()
          }])
        })
        .on('postgres_changes', {
          event: 'INSERT',
          schema: 'public',
          table: 'reactions',
          filter: `room_code=eq.${upper}`
        }, (payload) => {
          if (!isMountedRef.current) return
          const reaction = payload.new
          const id = `${reaction.created_at}-${Math.random().toString(36).slice(2, 7)}`
          setReactions((prev) => [
            ...prev.slice(-8),
            {
              ...reaction,
              id,
              emoji: reaction.emoji,
              from: reaction.sender_name,
              ts: new Date(reaction.created_at).getTime(),
              left: 12 + Math.random() * 76,
              bottom: 10 + Math.random() * 40
            }
          ])
          window.setTimeout(
            () => setReactions((prev) => prev.filter((item) => item.id !== id)),
            2300
          )
        })
        .subscribe((status) => {
          console.log(`[Realtime] Sala ${upper}: ${status}`)
        })
    }

    enter().then(() => {
      if (isMountedRef.current) subscribe()
    })

    return () => {
      isMountedRef.current = false
      if (subscriptionRef.current) {
        supabase.removeChannel(subscriptionRef.current)
      }
    }
  }, [code, role])

  // Actions usando RPCs
  const actions = useMemo(() => ({
    start: () => rpcStartGame(code),
    reveal: () => rpcRevealQuestion(code),
    next: () => rpcAdvanceQuestion(code),
    // pause/resume não implementados no Supabase ainda - usar reveal/next
    pause: async () => ({ data: { ok: false, error: 'Não implementado' }, error: null }),
    resume: async () => ({ data: { ok: false, error: 'Não implementado' }, error: null }),
    kick: (playerId) => rpcKickPlayer(code, playerId),
    end: () => rpcFinishGame(code),
    setSettings: (settings) => rpcUpdateRoomSettings(code, settings),
    answer: (answerIndex) => rpcSubmitAnswer(code, answerIndex),
    setAvatar: (avatar) => rpcSetAvatar(code, avatar),
    leave: () => rpcLeaveRoom(code),
    chat: (text) => rpcSendChatMessage(code, text),
    reaction: (emoji) => rpcSendReaction(code, emoji)
  }), [code])

  return { state, status, error, messages, reactions, now, actions }
}