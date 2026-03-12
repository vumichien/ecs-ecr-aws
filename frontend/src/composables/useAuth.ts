import { ref, computed } from 'vue'

interface AuthTokens {
  id_token: string
  access_token: string
  refresh_token: string
  expires_at: number
}

export interface AuthUser {
  email: string
  name?: string
}

const COGNITO_DOMAIN = import.meta.env.VITE_COGNITO_DOMAIN
const CLIENT_ID = import.meta.env.VITE_COGNITO_CLIENT_ID
const REDIRECT_URI = import.meta.env.VITE_COGNITO_REDIRECT_URI
const REGION = import.meta.env.VITE_AWS_REGION

const tokens = ref<AuthTokens | null>(null)
const user = ref<AuthUser | null>(null)
const loading = ref(true)

function tokenEndpoint(): string {
  return `https://${COGNITO_DOMAIN}.auth.${REGION}.amazoncognito.com/oauth2/token`
}

function base64UrlEncode(buffer: ArrayBuffer): string {
  const bytes = new Uint8Array(buffer)
  let str = ''
  bytes.forEach((b) => (str += String.fromCharCode(b)))
  return btoa(str).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

async function generatePKCE(): Promise<{ verifier: string; challenge: string }> {
  const array = new Uint8Array(32)
  crypto.getRandomValues(array)
  const verifier = base64UrlEncode(array.buffer)

  const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier))
  const challenge = base64UrlEncode(hash)

  return { verifier, challenge }
}

function parseJwt(token: string): Record<string, unknown> {
  const base64 = token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')
  return JSON.parse(atob(base64))
}

function storeSession(t: AuthTokens, u: AuthUser) {
  tokens.value = t
  user.value = u
  sessionStorage.setItem('auth_tokens', JSON.stringify(t))
  sessionStorage.setItem('auth_user', JSON.stringify(u))
}

function clearSession() {
  tokens.value = null
  user.value = null
  sessionStorage.removeItem('auth_tokens')
  sessionStorage.removeItem('auth_user')
  sessionStorage.removeItem('pkce_verifier')
}

async function exchangeCodeForTokens(code: string, verifier: string): Promise<boolean> {
  try {
    const body = new URLSearchParams({
      grant_type: 'authorization_code',
      client_id: CLIENT_ID,
      code,
      redirect_uri: REDIRECT_URI,
      code_verifier: verifier,
    })

    const res = await fetch(tokenEndpoint(), {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body,
    })

    if (!res.ok) return false

    const data = await res.json()
    const claims = parseJwt(data.id_token)

    storeSession(
      {
        id_token: data.id_token,
        access_token: data.access_token,
        refresh_token: data.refresh_token,
        expires_at: Date.now() + data.expires_in * 1000,
      },
      {
        email: claims.email as string,
        name: (claims.name as string) || (claims.email as string),
      },
    )

    return true
  } catch (err) {
    console.error('Token exchange failed:', err)
    return false
  }
}

export function useAuth() {
  const isAuthenticated = computed(() => {
    return !!tokens.value && tokens.value.expires_at > Date.now()
  })

  async function login() {
    const { verifier, challenge } = await generatePKCE()
    sessionStorage.setItem('pkce_verifier', verifier)

    const params = new URLSearchParams({
      response_type: 'code',
      client_id: CLIENT_ID,
      redirect_uri: REDIRECT_URI,
      scope: 'openid email profile',
      code_challenge: challenge,
      code_challenge_method: 'S256',
    })

    window.location.href = `https://${COGNITO_DOMAIN}.auth.${REGION}.amazoncognito.com/login?${params}`
  }

  async function refreshTokens(): Promise<boolean> {
    if (!tokens.value?.refresh_token) return false

    try {
      const body = new URLSearchParams({
        grant_type: 'refresh_token',
        client_id: CLIENT_ID,
        refresh_token: tokens.value.refresh_token,
      })

      const res = await fetch(tokenEndpoint(), {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body,
      })

      if (!res.ok) return false

      const data = await res.json()
      const claims = parseJwt(data.id_token)

      storeSession(
        {
          id_token: data.id_token,
          access_token: data.access_token,
          refresh_token: tokens.value.refresh_token,
          expires_at: Date.now() + data.expires_in * 1000,
        },
        {
          email: claims.email as string,
          name: (claims.name as string) || (claims.email as string),
        },
      )

      return true
    } catch {
      return false
    }
  }

  function logout() {
    clearSession()

    const params = new URLSearchParams({
      client_id: CLIENT_ID,
      logout_uri: REDIRECT_URI,
    })

    window.location.href = `https://${COGNITO_DOMAIN}.auth.${REGION}.amazoncognito.com/logout?${params}`
  }

  function getIdToken(): string | null {
    if (!tokens.value) return null
    if (tokens.value.expires_at <= Date.now()) return null
    return tokens.value.id_token
  }

  async function init() {
    loading.value = true

    const params = new URLSearchParams(window.location.search)
    const code = params.get('code')

    if (code) {
      const verifier = sessionStorage.getItem('pkce_verifier')
      if (verifier) {
        await exchangeCodeForTokens(code, verifier)
      }
      window.history.replaceState({}, '', window.location.pathname)
      loading.value = false
      return
    }

    const stored = sessionStorage.getItem('auth_tokens')
    const storedUser = sessionStorage.getItem('auth_user')

    if (stored && storedUser) {
      tokens.value = JSON.parse(stored)
      user.value = JSON.parse(storedUser)

      if (tokens.value && tokens.value.expires_at <= Date.now()) {
        const ok = await refreshTokens()
        if (!ok) clearSession()
      }
    }

    loading.value = false
  }

  return {
    isAuthenticated,
    user,
    loading,
    login,
    logout,
    getIdToken,
    refreshTokens,
    init,
  }
}
