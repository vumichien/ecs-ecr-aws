import { ref } from 'vue'
import type { ModelType, ModelOption } from '@/types'

const selectedModel = ref<ModelType>('claude')

const models = ref<ModelOption[]>([
  {
    id: 'claude',
    label: 'Claude 3 Haiku',
    description: 'Anthropic, fastest & cheapest',
    available: true,
  },
  {
    id: 'nova',
    label: 'Amazon Nova Lite',
    description: 'Amazon, fast & cheap',
    available: true,
  },
  {
    id: 'sagemaker-mistral',
    label: 'SageMaker Mistral 7B',
    description: 'Self-hosted open source',
    available: false,
  },
])

export function useModels() {
  function selectModel(id: ModelType) {
    const model = models.value.find((m) => m.id === id)
    if (model?.available) {
      selectedModel.value = id
    }
  }

  function setSageMakerAvailable(available: boolean) {
    const sm = models.value.find((m) => m.id === 'sagemaker-mistral')
    if (sm) sm.available = available
  }

  return {
    models,
    selectedModel,
    selectModel,
    setSageMakerAvailable,
  }
}
