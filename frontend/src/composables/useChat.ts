import { ref } from 'vue'
import type { ChatMessage } from '@/types'
import { useModels } from './useModels'
import * as api from '@/services/api'

const messages = ref<ChatMessage[]>([])
const sending = ref(false)

let idCounter = 0
function nextId(): string {
  return `msg-${++idCounter}-${Date.now()}`
}

export function useChat() {
  const { selectedModel } = useModels()

  async function sendMessage(question: string) {
    const userMsg: ChatMessage = {
      id: nextId(),
      role: 'user',
      content: question,
      timestamp: Date.now(),
    }
    messages.value.push(userMsg)

    sending.value = true
    try {
      const result = await api.queryRAG(question, selectedModel.value)

      const assistantMsg: ChatMessage = {
        id: nextId(),
        role: 'assistant',
        content: result.answer,
        citations: result.citations,
        model: result.model,
        timestamp: Date.now(),
      }
      messages.value.push(assistantMsg)
    } catch (err) {
      const errorMsg: ChatMessage = {
        id: nextId(),
        role: 'assistant',
        content: `Sorry, something went wrong: ${err instanceof Error ? err.message : 'Unknown error'}`,
        timestamp: Date.now(),
      }
      messages.value.push(errorMsg)
    } finally {
      sending.value = false
    }
  }

  function clearMessages() {
    messages.value = []
  }

  return {
    messages,
    sending,
    sendMessage,
    clearMessages,
  }
}
