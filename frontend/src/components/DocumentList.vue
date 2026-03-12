<script setup lang="ts">
import { computed } from 'vue'
import { useDocuments } from '@/composables/useDocuments'

const { documents, loading, ingestionStatus, remove, refresh, checkIngestionStatus } = useDocuments()

function formatSize(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`
}

function formatDate(ts: number): string {
  return new Date(ts * 1000).toLocaleDateString(undefined, {
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  })
}

function fileIcon(contentType: string): string {
  if (contentType === 'application/pdf') return 'PDF'
  if (contentType.includes('word')) return 'DOC'
  return 'FILE'
}

const isIndexing = computed(() => {
  const s = ingestionStatus.value?.status
  return s === 'STARTING' || s === 'IN_PROGRESS'
})

const statusLabel = computed(() => {
  if (!ingestionStatus.value) return ''
  const msg = ingestionStatus.value.message
  switch (ingestionStatus.value.status) {
    case 'STARTING': return msg ?? 'Indexing starting...'
    case 'IN_PROGRESS': return 'Indexing documents...'
    case 'COMPLETE': return 'Index up to date'
    case 'FAILED': return 'Indexing failed'
    default: return ''
  }
})

refresh()
checkIngestionStatus()
</script>

<template>
  <div class="flex flex-1 flex-col overflow-hidden">
    <div class="flex items-center justify-between">
      <label class="text-xs font-semibold uppercase tracking-wider text-slate-500">
        Documents ({{ documents.length }})
      </label>
      <button
        class="rounded p-1 text-slate-400 hover:bg-slate-100 hover:text-slate-600"
        title="Refresh"
        @click="refresh()"
      >
        <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
          <path stroke-linecap="round" stroke-linejoin="round" d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
        </svg>
      </button>
    </div>

    <!-- Ingestion status banner -->
    <div
      v-if="ingestionStatus && ingestionStatus.status !== 'NO_JOBS'"
      :class="[
        'mt-2 flex items-center gap-2 rounded-lg px-3 py-2 text-xs',
        isIndexing ? 'bg-amber-50 text-amber-700' : '',
        ingestionStatus.status === 'COMPLETE' ? 'bg-green-50 text-green-700' : '',
        ingestionStatus.status === 'FAILED' ? 'bg-red-50 text-red-700' : '',
      ]"
    >
      <svg
        v-if="isIndexing"
        class="h-3.5 w-3.5 shrink-0 animate-spin"
        xmlns="http://www.w3.org/2000/svg"
        fill="none"
        viewBox="0 0 24 24"
      >
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4" />
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
      </svg>
      <span>{{ statusLabel }}</span>
      <span
        v-if="ingestionStatus.status === 'COMPLETE' && ingestionStatus.documents_indexed != null"
        class="ml-auto font-medium"
      >
        {{ ingestionStatus.documents_indexed }} indexed
      </span>
    </div>

    <div v-if="loading" class="mt-3 flex justify-center">
      <svg class="h-5 w-5 animate-spin text-slate-400" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4" />
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
      </svg>
    </div>

    <div v-else-if="documents.length === 0" class="mt-3 text-center text-xs text-slate-400">
      No documents uploaded yet
    </div>

    <ul v-else class="mt-2 flex-1 space-y-1.5 overflow-y-auto">
      <li
        v-for="doc in documents"
        :key="doc.document_id"
        class="group flex items-start gap-2.5 rounded-lg border border-slate-200 bg-white p-2.5 transition hover:border-slate-300"
      >
        <span
          :class="[
            'mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded text-[10px] font-bold',
            doc.content_type === 'application/pdf'
              ? 'bg-red-100 text-red-700'
              : 'bg-blue-100 text-blue-700',
          ]"
        >
          {{ fileIcon(doc.content_type) }}
        </span>

        <div class="min-w-0 flex-1">
          <p class="truncate text-sm font-medium text-slate-800">{{ doc.filename }}</p>
          <p class="text-xs text-slate-400">
            {{ formatSize(doc.file_size) }} &middot; {{ formatDate(doc.created_at) }}
          </p>
          <span
            v-if="doc.status === 'indexing'"
            class="mt-0.5 inline-flex items-center gap-1 text-[10px] font-medium text-amber-600"
          >
            <svg class="h-2.5 w-2.5 animate-spin" fill="none" viewBox="0 0 24 24">
              <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
              <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z"/>
            </svg>
            Indexing...
          </span>
          <span
            v-else-if="doc.status === 'indexed'"
            class="mt-0.5 inline-flex items-center gap-1 text-[10px] font-medium text-green-600"
          >
            ✓ Indexed
          </span>
        </div>

        <button
          class="shrink-0 rounded p-1 text-slate-300 opacity-0 transition hover:bg-red-50 hover:text-red-500 group-hover:opacity-100"
          title="Delete document"
          @click.stop="remove(doc.document_id)"
        >
          <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
            <path stroke-linecap="round" stroke-linejoin="round" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
          </svg>
        </button>
      </li>
    </ul>
  </div>
</template>
