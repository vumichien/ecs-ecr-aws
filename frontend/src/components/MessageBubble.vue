<script setup lang="ts">
import type { ChatMessage } from '@/types'

defineProps<{
  message: ChatMessage
}>()

function formatTime(ts: number): string {
  return new Date(ts).toLocaleTimeString(undefined, {
    hour: '2-digit',
    minute: '2-digit',
  })
}
</script>

<template>
  <div
    :class="[
      'flex w-full gap-3',
      message.role === 'user' ? 'justify-end' : 'justify-start',
    ]"
  >
    <!-- Avatar -->
    <div
      v-if="message.role === 'assistant'"
      class="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-slate-200 text-xs font-bold text-slate-600"
    >
      AI
    </div>

    <div
      :class="[
        'max-w-[75%] rounded-2xl px-4 py-3',
        message.role === 'user'
          ? 'rounded-br-md bg-blue-600 text-white'
          : 'rounded-bl-md border border-slate-200 bg-white text-slate-800',
      ]"
    >
      <p class="whitespace-pre-wrap text-sm leading-relaxed">{{ message.content }}</p>

      <!-- Citations -->
      <div
        v-if="message.citations && message.citations.length > 0"
        class="mt-3 border-t pt-2"
        :class="message.role === 'user' ? 'border-blue-500' : 'border-slate-200'"
      >
        <p
          :class="[
            'mb-1.5 text-[10px] font-semibold uppercase tracking-wider',
            message.role === 'user' ? 'text-blue-200' : 'text-slate-400',
          ]"
        >
          Sources
        </p>
        <ul class="space-y-1">
          <li
            v-for="(citation, idx) in message.citations"
            :key="idx"
            :class="[
              'rounded px-2 py-1 text-xs',
              message.role === 'user' ? 'bg-blue-700 text-blue-100' : 'bg-slate-50 text-slate-600',
            ]"
          >
            <span class="font-medium">{{ citation.source.split('/').pop() }}</span>
            <span v-if="citation.text" class="block truncate opacity-70">{{ citation.text }}</span>
          </li>
        </ul>
      </div>

      <!-- Metadata -->
      <div
        :class="[
          'mt-1.5 flex items-center gap-2 text-[10px]',
          message.role === 'user' ? 'text-blue-200' : 'text-slate-400',
        ]"
      >
        <span>{{ formatTime(message.timestamp) }}</span>
        <span v-if="message.model" class="rounded-full bg-slate-100 px-1.5 py-0.5 text-slate-500">
          {{ message.model }}
        </span>
      </div>
    </div>

    <!-- User avatar -->
    <div
      v-if="message.role === 'user'"
      class="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-blue-600 text-xs font-bold text-white"
    >
      U
    </div>
  </div>
</template>
