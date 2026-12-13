import assert from 'node:assert/strict'

async function page(path, marker) {
  const res = await fetch(new URL(path, 'https://cheslav.space'), {signal: AbortSignal.timeout(15000)})
  assert.equal(res.status, 200, path)
  const text = await res.text()
  assert(text.length && text.includes(marker), path)
  console.log('OK', path)
  return text
}

for (const path of ['/chainpulse/', '/twa/']) {
  const html = await page(path, 'ChainPulse')
  const files = [...html.matchAll(/(?:src|href)="([^"]+\.js)"/g)]
  assert(files.length > 0)
  for (const [,file] of files) if (file.startsWith(path)) await page(file, '')
}
const prices = JSON.parse(await page('/api/chainpulse/prices', 'solana'))
assert(prices.solana > 0)
