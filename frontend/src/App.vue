<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useAuth } from '@/composables/useAuth'
import ChatInterface from '@/components/ChatInterface.vue'
import DocumentList from '@/components/DocumentList.vue'
import FileUpload from '@/components/FileUpload.vue'
import ModelSelector from '@/components/ModelSelector.vue'

const { isAuthenticated, user, loading, login, logout, init } = useAuth()
const sidebarOpen = ref(true)

onMounted(() => {
  init()
})
</script>

<template>
  <!-- Loading spinner -->
  <div v-if="loading" class="flex h-screen items-center justify-center bg-slate-50">
    <div class="text-center">
      <div
        class="mx-auto h-8 w-8 animate-spin rounded-full border-4 border-blue-600 border-t-transparent"
      />
      <p class="mt-3 text-sm text-slate-500">Loading...</p>
    </div>
  </div>

  <!-- Login screen -->
  <div v-else-if="!isAuthenticated" class="flex h-screen items-center justify-center bg-slate-50">
    <div class="w-full max-w-sm rounded-2xl bg-white p-8 text-center shadow-lg">
      <div
        class="mx-auto flex h-14 w-14 items-center justify-center rounded-xl bg-blue-600 text-2xl font-bold text-white"
      >
        R
      </div>
      <h1 class="mt-4 text-2xl font-semibold text-slate-900">RAG Demo</h1>
      <p class="mt-2 text-sm text-slate-500">Sign in to ask questions about your documents</p>
      <button
        class="mt-6 flex w-full items-center justify-center gap-2 rounded-lg bg-blue-600 px-4 py-2.5 text-sm font-medium text-white transition-colors hover:bg-blue-700"
        @click="login"
      >
        <svg class="h-5 w-5" viewBox="0 0 24 24" fill="currentColor">
          <path
            d="M12.545 10.239v3.821h5.445c-.712 2.315-2.647 3.972-5.445 3.972a6.033 6.033 0 110-12.064c1.498 0 2.866.549 3.921 1.453l2.814-2.814A9.969 9.969 0 0012.545 2C7.021 2 2.543 6.477 2.543 12s4.478 10 10.002 10c8.396 0 10.249-7.85 9.426-11.748l-9.426-.013z"
          />
        </svg>
        Sign in with Google
      </button>
    </div>
  </div>

  <!-- Authenticated app -->
  <div v-else class="flex h-screen overflow-hidden bg-slate-50">
    <!-- Sidebar -->
    <aside
      :class="[
        'flex flex-col border-r border-slate-200 bg-white transition-all duration-300',
        sidebarOpen ? 'w-80' : 'w-0 overflow-hidden',
      ]"
    >
      <div class="flex items-center gap-2 border-b border-slate-200 px-5 py-4">
        <div
          class="flex h-8 w-8 items-center justify-center rounded-lg bg-blue-600 text-sm font-bold text-white"
        >
          R
        </div>
        <h1 class="text-lg font-semibold text-slate-900">RAG Demo</h1>
      </div>

      <div class="flex flex-1 flex-col gap-4 overflow-y-auto p-4">
        <ModelSelector />
        <FileUpload />
        <DocumentList />
      </div>

      <!-- User info + Logout -->
      <div class="border-t border-slate-200 px-4 py-3">
        <div class="flex items-center justify-between">
          <div class="flex items-center gap-2 overflow-hidden">
            <div
              class="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-blue-100 text-xs font-medium text-blue-700"
            >
              {{ user?.email?.charAt(0).toUpperCase() }}
            </div>
            <span class="truncate text-xs text-slate-600">{{ user?.email }}</span>
          </div>
          <button
            class="shrink-0 rounded px-2 py-1 text-xs text-slate-500 hover:bg-slate-100 hover:text-slate-700"
            @click="logout"
          >
            Sign out
          </button>
        </div>
      </div>
    </aside>

    <!-- Main Content -->
    <main class="flex flex-1 flex-col">
      <!-- Header -->
      <header class="flex items-center gap-3 border-b border-slate-200 bg-white px-4 py-3">
        <button
          class="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 hover:text-slate-700"
          @click="sidebarOpen = !sidebarOpen"
        >
          <svg
            xmlns="http://www.w3.org/2000/svg"
            class="h-5 w-5"
            fill="none"
            viewBox="0 0 24 24"
            stroke="currentColor"
            stroke-width="2"
          >
            <path stroke-linecap="round" stroke-linejoin="round" d="M4 6h16M4 12h16M4 18h16" />
          </svg>
        </button>
        <span class="text-sm text-slate-500">Ask questions about your uploaded documents</span>
      </header>

      <ChatInterface />
    </main>
  </div>
</template>
