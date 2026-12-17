const { readFile } = require('node:fs/promises')

async function request(method, path, body, headers = {}) {
  const response = await fetch(`https://hub.docker.com/v2/${path}`, {
    method,
    headers: { 'Content-Type': 'application/json', ...headers },
    body: JSON.stringify(body),
    redirect: 'error',
    signal: AbortSignal.timeout(30_000),
  })

  if (!response.ok) {
    throw new Error(`Docker Hub ${method} ${path} failed with HTTP ${response.status}`)
  }
  return response
}

async function main() {
  const [repository, file] = process.argv.slice(2)
  const { DH_USERNAME: identifier, DH_PASSWORD: secret } = process.env
  if (!repository || !file) throw new Error('Expected a Docker Hub repository and README path')
  if (!identifier || !secret) throw new Error('Missing DH_USERNAME or DH_PASSWORD')

  const readme = await readFile(file, 'utf8')
  const login = await request('POST', 'auth/token', { identifier, secret })
  // JSON parse errors can include fragments of the token.
  const auth = await login.json().catch(() => null)
  if (typeof auth?.access_token !== 'string' || !auth.access_token) {
    throw new Error('Docker Hub did not return a valid access token')
  }

  const update = await request('PATCH', `repositories/${repository}/`, {
    full_description: readme,
  }, {
    Authorization: `Bearer ${auth.access_token}`,
  })
  await update.text()
  console.log(`Updated Docker Hub README for ${repository}`)
}

main().catch(error => {
  console.error(`::error::${error.message}`)
  process.exitCode = 1
})
