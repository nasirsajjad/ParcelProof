const apiUrl = new URL(process.env.PARCELPROOF_API_URL || 'http://127.0.0.1:5000/api');
const email = process.env.PARCELPROOF_DEMO_SEED_EMAIL || 'seller@parcelproof.pk';
const password = process.env.PARCELPROOF_DEMO_SEED_PASSWORD;

const isLoopback = ['127.0.0.1', 'localhost', '::1'].includes(apiUrl.hostname);
if (process.env.NODE_ENV !== 'development' || process.env.PARCELPROOF_ENABLE_DEMO_SEED !== '1') {
  throw new Error('Demo seeding requires NODE_ENV=development and PARCELPROOF_ENABLE_DEMO_SEED=1.');
}
if (apiUrl.protocol !== 'http:' || !isLoopback) {
  throw new Error('Demo seeding only accepts a local HTTP API URL.');
}
if (!password) {
  throw new Error('Set PARCELPROOF_DEMO_SEED_PASSWORD for the development demo seller.');
}

const requestJson = async (url, options) => {
  const response = await fetch(url, options);
  const body = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(body.message || `Request failed with HTTP ${response.status}.`);
  }
  return body;
};

const endpoint = (path) => new URL(`${apiUrl.toString().replace(/\/+$/, '')}/${path}`);

const run = async () => {
  const login = await requestJson(endpoint('auth/login'), {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password }),
  });
  if (!login.token) throw new Error('The local API did not return an authentication token.');

  const result = await requestJson(endpoint('dev/seed-demo'), {
    method: 'POST',
    headers: { Authorization: `Bearer ${login.token}` },
  });
  console.log(JSON.stringify(result, null, 2));
};

run().catch((error) => {
  console.error(`Demo seed failed: ${error.message}`);
  process.exitCode = 1;
});
