<script setup lang="ts">
import { ref } from 'vue'
import { useDocuments } from '@/composables/useDocuments'

const { upload, uploading } = useDocuments()

const dragActive = ref(false)
const fileInput = ref<HTMLInputElement | null>(null)

const ACCEPT = '.pdf,.doc,.docx'
const ACCEPT_TYPES = [
  'application/pdf',
  'application/msword',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
]

function handleDrop(e: DragEvent) {
  dragActive.value = false
  const files = Array.from(e.dataTransfer?.files ?? [])
  processFiles(files)
}

function handleFileSelect(e: Event) {
  const input = e.target as HTMLInputElement
  const files = Array.from(input.files ?? [])
  processFiles(files)
  input.value = ''
}

async function processFiles(files: File[]) {
  const valid = files.filter((f) => ACCEPT_TYPES.includes(f.type))
  for (const file of valid) {
    await upload(file)
  }
}
</script>

<template>
  <div>
    <label class="mb-1.5 block text-xs font-semibold uppercase tracking-wider text-slate-500">
      Upload Documents
    </label>

    <div
      :class="[
        'relative flex flex-col items-center justify-center rounded-lg border-2 border-dashed p-4 text-center transition-all',
        dragActive
          ? 'border-blue-400 bg-blue-50'
          : 'border-slate-300 bg-slate-50 hover:border-blue-300 hover:bg-blue-50/50',
        uploading ? 'pointer-events-none opacity-60' : 'cursor-pointer',
      ]"
      @dragenter.prevent="dragActive = true"
      @dragover.prevent="dragActive = true"
      @dragleave.prevent="dragActive = false"
      @drop.prevent="handleDrop"
      @click="fileInput?.click()"
    >
      <svg
        v-if="!uploading"
        xmlns="http://www.w3.org/2000/svg"
        class="mb-2 h-8 w-8 text-slate-400"
        fill="none"
        viewBox="0 0 24 24"
        stroke="currentColor"
        stroke-width="1.5"
      >
        <path stroke-linecap="round" stroke-linejoin="round" d="M7 16a4 4 0 01-.88-7.903A5 5 0 1115.9 6L16 6a5 5 0 011 9.9M15 13l-3-3m0 0l-3 3m3-3v12" />
      </svg>

      <div v-if="uploading" class="flex items-center gap-2">
        <svg class="h-5 w-5 animate-spin text-blue-600" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
          <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4" />
          <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
        </svg>
        <span class="text-sm text-blue-600">Uploading...</span>
      </div>
      <template v-else>
        <p class="text-sm font-medium text-slate-600">
          Drop files or <span class="text-blue-600">browse</span>
        </p>
        <p class="mt-0.5 text-xs text-slate-400">PDF, DOC, DOCX</p>
      </template>

      <input
        ref="fileInput"
        type="file"
        :accept="ACCEPT"
        multiple
        class="hidden"
        @change="handleFileSelect"
      />
    </div>
  </div>
</template>
