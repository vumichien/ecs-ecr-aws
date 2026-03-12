<script setup lang="ts">
import { ref, nextTick, watch, computed } from 'vue'
import { useChat } from '@/composables/useChat'
import { useDocuments } from '@/composables/useDocuments'
import MessageBubble from './MessageBubble.vue'

const { messages, sending, sendMessage } = useChat()
const { ingestionStatus } = useDocuments()

const isIndexing = computed(() => {
  const s = ingestionStatus.value?.status
  return s === 'STARTING' || s === 'IN_PROGRESS'
})

const input = ref('')
const chatContainer = ref<HTMLElement | null>(null)

async function handleSend() {
  const text = input.value.trim()
  if (!text || sending.value) return
  input.value = ''
  await sendMessage(text)
}

function handleKeyDown(e: KeyboardEvent) {
  if (e.key === 'Enter' && !e.shiftKey) {
    e.preventDefault()
    handleSend()
  }
}

watch(
  () => messages.value.length,
  async () => {
    await nextTick()
    chatContainer.value?.scrollTo({
      top: chatContainer.value.scrollHeight,
      behavior: 'smooth',
    })
  },
)
</script>

<template>
  <div class="flex flex-1 flex-col overflow-hidden">
    <!-- Messages -->
    <div ref="chatContainer" class="flex-1 overflow-y-auto p-6">
      <div v-if="messages.length === 0" class="flex h-full flex-col items-center justify-center text-center">
        <div class="mb-4 flex h-16 w-16 items-center justify-center rounded-2xl bg-blue-100">
          <svg xmlns="http://www.w3.org/2000/svg" class="h-8 w-8 text-blue-600" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.5">
            <path stroke-linecap="round" stroke-linejoin="round" d="M8 10h.01M12 10h.01M16 10h.01M9 16H5a2 2 0 01-2-2V6a2 2 0 012-2h14a2 2 0 012 2v8a2 2 0 01-2 2h-5l-5 5v-5z" />
          </svg>
        </div>
        <h2 class="mb-1 text-xl font-semibold text-slate-800">Document Q&A</h2>
        <p class="max-w-sm text-sm text-slate-500">
          Upload documents using the sidebar, then ask questions about their content.
          Answers are generated using RAG with your selected model.
        </p>
      </div>

      <div v-else class="mx-auto flex max-w-3xl flex-col gap-4">
        <MessageBubble
          v-for="msg in messages"
          :key="msg.id"
          :message="msg"
        />

        <!-- Typing indicator -->
        <div v-if="sending" class="flex items-center gap-3">
          <div class="flex h-8 w-8 items-center justify-center rounded-full bg-slate-200 text-xs font-bold text-slate-600">
            AI
          </div>
          <div class="flex gap-1 rounded-2xl rounded-bl-md border border-slate-200 bg-white px-4 py-3">
            <span class="h-2 w-2 animate-bounce rounded-full bg-slate-400" style="animation-delay: 0ms" />
            <span class="h-2 w-2 animate-bounce rounded-full bg-slate-400" style="animation-delay: 150ms" />
            <span class="h-2 w-2 animate-bounce rounded-full bg-slate-400" style="animation-delay: 300ms" />
          </div>
        </div>
      </div>
    </div>

    <!-- Indexing warning -->
    <div
      v-if="isIndexing"
      class="flex items-center gap-2 border-t border-amber-200 bg-amber-50 px-4 py-2 text-xs text-amber-700"
    >
      <svg class="h-3.5 w-3.5 shrink-0 animate-spin" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4" />
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
      </svg>
      <span>Documents are being indexed. Queries may not return results until indexing completes (1-2 min).</span>
    </div>

    <!-- Input -->
    <div class="border-t border-slate-200 bg-white p-4">
      <div class="mx-auto flex max-w-3xl items-end gap-3">
        <textarea
          v-model="input"
          rows="1"
          placeholder="Ask a question about your documents..."
          class="flex-1 resize-none rounded-xl border border-slate-300 bg-slate-50 px-4 py-3 text-sm text-slate-800 outline-none transition placeholder:text-slate-400 focus:border-blue-400 focus:bg-white focus:ring-2 focus:ring-blue-100"
          @keydown="handleKeyDown"
        />
        <button
          :disabled="!input.trim() || sending"
          :class="[
            'flex h-11 w-11 shrink-0 items-center justify-center rounded-xl transition',
            input.trim() && !sending
              ? 'bg-blue-600 text-white hover:bg-blue-700'
              : 'bg-slate-200 text-slate-400',
          ]"
          @click="handleSend"
        >
          <svg xmlns="http://www.w3.org/2000/svg" class="h-5 w-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
            <path stroke-linecap="round" stroke-linejoin="round" d="M12 19V5m0 0l-7 7m7-7l7 7" />
          </svg>
        </button>
      </div>
    </div>
  </div>
</template>
