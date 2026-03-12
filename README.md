# AWS Serverless RAG Demo

A fully serverless Retrieval-Augmented Generation (RAG) system on AWS, deployed with Terraform. Upload PDF, DOC, and DOCX documents and ask questions about their content using different LLM models.

## Architecture

```
Vue 3 SPA (S3 + CloudFront)
        │
  Cognito JWT Auth (Google sign-in)
        │
  API Gateway HTTP API (JWT authorizer)
        │
  Lambda Functions (Python 3.12)
        │
  ┌─────┴──────────────────────────┐
  │                                │
  Bedrock Knowledge Bases          SageMaker (optional)
  ├─ Titan Embeddings v2           └─ Mistral 7B Instruct
  ├─ OpenSearch Serverless
  └─ Auto chunking + indexing
        │
  ┌─────┴───────────┐
  │                  │
  S3 (documents)   DynamoDB (metadata)
```

### LLM Options

| Model | Provider | Type |
|---|---|---|
| Claude 3.5 Sonnet | Amazon Bedrock | Managed, pay-per-token |
| Mistral Large | Amazon Bedrock | Open-weight via Bedrock |
| Mistral 7B Instruct | SageMaker (optional) | Self-hosted, GPU instance |

## Prerequisites

- **AWS CLI** configured with credentials (`aws configure`)
- **Terraform** >= 1.5.0
- **Node.js** >= 18
- **Python** >= 3.12
- **pip**
- **Bedrock model access**: Enable Claude 3.5 Sonnet, Mistral Large, and Titan Embeddings v2 in the [AWS Bedrock console](https://console.aws.amazon.com/bedrock/home#/modelaccess)

## Quick Start

### 1. Clone and configure

```bash
git clone <repo-url>
cd ecs-ecr-aws

# Copy and edit variables
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit terraform/terraform.tfvars as needed
```

### 2. Set up Google OAuth (for Google sign-in)

To enable "Sign in with Google", create OAuth credentials in Google Cloud Console:

1. Go to [Google Cloud Console > APIs & Services > Credentials](https://console.cloud.google.com/apis/credentials)
2. Click **Create Credentials** > **OAuth client ID**
3. Application type: **Web application**
4. Add **Authorized redirect URI** — you will get this after the first deploy (see step 4 below). For now, leave it empty or add a placeholder.
5. Copy the **Client ID** and **Client secret** into `terraform/terraform.tfvars`:

```hcl
google_client_id     = "123456789-abc.apps.googleusercontent.com"
google_client_secret = "GOCSPX-..."
```

> **No Google credentials?** Leave `google_client_id` empty. Cognito will fall back to email/password sign-up.

### 3. Deploy

```bash
chmod +x scripts/deploy.sh
./scripts/deploy.sh
```

This will:
1. Run `terraform apply` to create all AWS resources (including Cognito)
2. Build the Vue frontend (with auth config baked in)
3. Upload the frontend to S3
4. Invalidate the CloudFront cache

### 4. Complete Google OAuth setup

After the first deploy, Terraform outputs the redirect URI that Google needs:

```bash
cd terraform
terraform output cognito_google_redirect_uri
# Example: https://rag-demo-dev-a1b2c3d4.auth.ap-northeast-1.amazoncognito.com/oauth2/idpresponse
```

Go back to [Google Cloud Console > Credentials](https://console.cloud.google.com/apis/credentials), edit your OAuth client, and add this URL as an **Authorized redirect URI**. Save.

### 5. Access the application

```bash
terraform output cloudfront_url
# Example: https://d1234abcdef.cloudfront.net
```

Open that URL in your browser. You will see a login screen — click "Sign in with Google" to authenticate.

## Usage

1. **Sign in** — Click "Sign in with Google" on the login screen. All API requests require authentication.

2. **Upload documents** — Use the sidebar to drag-and-drop or browse for PDF, DOC, or DOCX files. Documents are automatically indexed by Bedrock Knowledge Bases (this may take 1-2 minutes).

3. **Select a model** — Choose between Bedrock Claude 3.5 Sonnet, Bedrock Mistral Large, or SageMaker Mistral 7B (if enabled).

4. **Ask questions** — Type your question in the chat input. The system retrieves relevant document chunks and generates an answer with source citations.

## Authentication

The application uses **Amazon Cognito** with a JWT authorizer on API Gateway:

- **Identity provider**: Google (OAuth 2.0) or Cognito email/password
- **Flow**: Authorization Code Grant with PKCE (secure for SPAs)
- **Token**: The Vue frontend obtains a JWT ID token from Cognito and sends it as `Authorization: Bearer <token>` with every API request
- **Validation**: API Gateway validates the JWT signature, expiry, issuer, and audience before forwarding to Lambda
- **Cost**: Cognito is free for the first 50,000 monthly active users

### Security features

| Layer | Protection |
|---|---|
| Cognito JWT | Only authenticated users can call API endpoints |
| PKCE | Prevents authorization code interception attacks |
| CORS | Locked to CloudFront domain + localhost (no wildcard) |
| HTTPS | All traffic encrypted (API Gateway + CloudFront enforce TLS) |
| Token expiry | ID/access tokens expire after 1 hour; refresh tokens after 30 days |
| IAM least-privilege | Each Lambda role scoped to only its required AWS services |

## Enable SageMaker Mistral 7B (Optional)

To deploy a self-hosted Mistral 7B endpoint on SageMaker:

```hcl
# terraform/terraform.tfvars
enable_sagemaker_mistral = true
sagemaker_instance_type  = "ml.g5.xlarge"
```

> **Cost warning**: This provisions an `ml.g5.xlarge` GPU instance (~$1.2/hr). Remember to destroy when not in use.

## Project Structure

```
├── terraform/               # Infrastructure as Code
│   ├── main.tf              # Root module composition
│   ├── variables.tf         # All configurable variables
│   ├── modules/
│   │   ├── auth/            # Cognito User Pool + Google IdP
│   │   ├── storage/         # S3 + DynamoDB
│   │   ├── rag/             # Bedrock KB + OpenSearch Serverless
│   │   ├── lambda/          # Lambda functions + layer
│   │   ├── api/             # API Gateway HTTP API + JWT authorizer
│   │   ├── frontend/        # S3 + CloudFront
│   │   └── sagemaker/       # Optional Mistral 7B endpoint
├── backend/                 # Python Lambda code
│   ├── handlers/            # Lambda entry points
│   └── services/            # Business logic
├── frontend/                # Vue 3 + Vite + TypeScript
│   └── src/
│       ├── components/      # Vue components
│       ├── composables/     # Reactive state management (incl. auth)
│       └── services/        # API client (with JWT injection)
└── scripts/                 # Deploy / destroy helpers
```

## API Endpoints

All endpoints require a valid JWT token in the `Authorization: Bearer <token>` header.

| Method | Path | Description |
|---|---|---|
| `POST` | `/documents` | Upload a document (base64-encoded body) |
| `GET` | `/documents` | List all uploaded documents |
| `DELETE` | `/documents/{id}` | Delete a document |
| `POST` | `/query` | Ask a question (RAG query) |

### Query request body

```json
{
  "question": "What are the key findings?",
  "model": "claude"
}
```

Model options: `claude`, `mistral`, `sagemaker-mistral`

## Cost Estimate

| Resource | Monthly Cost |
|---|---|
| Cognito (< 50K MAU) | $0 (free tier) |
| Bedrock KB + OpenSearch Serverless | ~$25-50 |
| Bedrock LLM inference | Pay-per-token |
| Lambda + API Gateway + DynamoDB | ~$0 (free tier) |
| S3 + CloudFront | ~$1-2 |
| SageMaker Mistral 7B (if enabled) | ~$870 |

## Tear Down

```bash
chmod +x scripts/destroy.sh
./scripts/destroy.sh
```

## License

Apache License 2.0
