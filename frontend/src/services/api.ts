import type { Document, QueryResponse, UploadResponse } from '@/types'
import { useAuth } from '@/composables/useAuth'

const API_BASE = import.meta.env.VITE_API_ENDPOINT || ''

async function request<T>(path: string, options?: RequestInit): Promise<T> {
  const { getIdToken, refreshTokens } = useAuth()

  let token = getIdToken()
  if (!token) {
    const refreshed = await refreshTokens()
    if (refreshed) token = getIdToken()
  }

  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
  }

  if (token) {
    headers['Authorization'] = `Bearer ${token}`
  }

  const res = await fetch(`${API_BASE}${path}`, {
    ...options,
    headers,
  })

  const data = await res.json()

  if (!res.ok) {
    throw new Error(data.error || `Request failed with status ${res.status}`)
  }

  return data as T
}

export async function uploadDocument(file: File): Promise<UploadResponse> {
  const buffer = await file.arrayBuffer()
  const base64 = btoa(
    new Uint8Array(buffer).reduce((s, b) => s + String.fromCharCode(b), ''),
  )

  return request<UploadResponse>('/documents', {
    method: 'POST',
    body: JSON.stringify({
      file_content: base64,
      filename: file.name,
      content_type: file.type,
    }),
  })
}

export async function listDocuments(): Promise<{ documents: Document[] }> {
  return request<{ documents: Document[] }>('/documents')
}

export async function deleteDocument(id: string): Promise<{ message: string }> {
  return request<{ message: string }>(`/documents/${id}`, { method: 'DELETE' })
}

export async function queryRAG(question: string, model: string): Promise<QueryResponse> {
  return request<QueryResponse>('/query', {
    method: 'POST',
    body: JSON.stringify({ question, model }),
  })
}

export interface IngestionStatus {
  status: string
  started_at?: string
  updated_at?: string
  documents_scanned?: number
  documents_indexed?: number
  documents_failed?: number
  message?: string
}

export async function getIngestionStatus(): Promise<IngestionStatus> {
  return request<IngestionStatus>('/documents/ingestion-status')
}
