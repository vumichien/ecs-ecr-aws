export interface Document {
  document_id: string
  filename: string
  s3_key: string
  content_type: string
  file_size: number
  status: 'uploading' | 'indexing' | 'indexed' | string
  created_at: number
}

export interface ChatMessage {
  id: string
  role: 'user' | 'assistant'
  content: string
  citations?: Citation[]
  model?: string
  timestamp: number
}

export interface Citation {
  text: string
  source: string
}

export type ModelType = 'claude' | 'nova' | 'sagemaker-mistral'

export interface ModelOption {
  id: ModelType
  label: string
  description: string
  available: boolean
}

export interface QueryResponse {
  answer: string
  citations: Citation[]
  model: string
}

export interface UploadResponse {
  message: string
  document: Document
  ingestion_job_id: string
}
