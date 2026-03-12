import { ref, onUnmounted } from 'vue'
import type { Document } from '@/types'
import * as api from '@/services/api'
import type { IngestionStatus } from '@/services/api'

const documents = ref<Document[]>([])
const loading = ref(false)
const uploading = ref(false)
const ingestionStatus = ref<IngestionStatus | null>(null)

let pollTimer: ReturnType<typeof setInterval> | null = null

export function useDocuments() {
  async function refresh() {
    loading.value = true
    try {
      const res = await api.listDocuments()
      documents.value = res.documents
    } catch (err) {
      console.error('Failed to list documents:', err)
    } finally {
      loading.value = false
    }
  }

  async function checkIngestionStatus() {
    try {
      ingestionStatus.value = await api.getIngestionStatus()

      if (
        ingestionStatus.value.status === 'COMPLETE' ||
        ingestionStatus.value.status === 'FAILED' ||
        ingestionStatus.value.status === 'NO_JOBS'
      ) {
        stopPolling()
        // Refresh document list so status badges (indexing → indexed) update
        await refresh()
      }
    } catch (err) {
      console.error('Failed to check ingestion status:', err)
    }
  }

  function startPolling() {
    stopPolling()
    checkIngestionStatus()
    pollTimer = setInterval(checkIngestionStatus, 5000)
  }

  function stopPolling() {
    if (pollTimer) {
      clearInterval(pollTimer)
      pollTimer = null
    }
  }

  async function upload(file: File) {
    uploading.value = true
    try {
      await api.uploadDocument(file)
      await refresh()
      ingestionStatus.value = { status: 'STARTING', message: 'Indexing started...' }
      startPolling()
    } catch (err) {
      console.error('Failed to upload document:', err)
      throw err
    } finally {
      uploading.value = false
    }
  }

  async function remove(documentId: string) {
    try {
      await api.deleteDocument(documentId)
      documents.value = documents.value.filter((d) => d.document_id !== documentId)
      // Reset indexed count immediately and start polling so the badge updates
      ingestionStatus.value = { status: 'STARTING', message: 'Removing from index...' }
      startPolling()
    } catch (err) {
      console.error('Failed to delete document:', err)
    }
  }

  onUnmounted(stopPolling)

  return {
    documents,
    loading,
    uploading,
    ingestionStatus,
    refresh,
    upload,
    remove,
    checkIngestionStatus,
  }
}
