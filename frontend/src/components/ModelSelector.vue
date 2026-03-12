<script setup lang="ts">
import { useModels } from '@/composables/useModels'

const { models, selectedModel, selectModel } = useModels()
</script>

<template>
  <div>
    <label class="mb-1.5 block text-xs font-semibold uppercase tracking-wider text-slate-500">
      LLM Model
    </label>
    <div class="space-y-1.5">
      <button
        v-for="model in models"
        :key="model.id"
        :disabled="!model.available"
        :class="[
          'flex w-full items-center gap-3 rounded-lg border px-3 py-2.5 text-left text-sm transition-all',
          selectedModel === model.id
            ? 'border-blue-300 bg-blue-50 text-blue-900 ring-1 ring-blue-200'
            : model.available
              ? 'border-slate-200 bg-white text-slate-700 hover:border-slate-300 hover:bg-slate-50'
              : 'cursor-not-allowed border-slate-100 bg-slate-50 text-slate-400',
        ]"
        @click="selectModel(model.id)"
      >
        <span
          :class="[
            'flex h-2 w-2 shrink-0 rounded-full',
            selectedModel === model.id ? 'bg-blue-500' : model.available ? 'bg-slate-300' : 'bg-slate-200',
          ]"
        />
        <div class="min-w-0">
          <div class="truncate font-medium">{{ model.label }}</div>
          <div class="truncate text-xs text-slate-500">{{ model.description }}</div>
        </div>
      </button>
    </div>
  </div>
</template>
