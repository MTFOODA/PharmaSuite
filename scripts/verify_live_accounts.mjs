import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

// فحص محدود للحساب المطلوب: لا يغير كلمة المرور ولا ينشئ مستخدمين أو معاملات.
const config = JSON.parse(readFileSync('supabase/.temp/public-runtime.json', 'utf8'));
const base = config.SUPABASE_URL;
const key = config.SUPABASE_PUBLISHABLE_KEY;
const origin = 'https://pharmasuite.mtfooda.workers.dev';
const username = process.env.PHARMASUITE_TEST_USERNAME;
const password = process.env.PHARMASUITE_TEST_PASSWORD;
if (!username || !password) throw new Error('Test credentials must be supplied in process environment');
const headers = { apikey: key, 'Content-Type': 'application/json', Origin: origin };
let checks = 0;
async function post(path, data, token) {
  return fetch(`${base}${path}`, { method: 'POST', headers: {
    ...headers, ...(token ? { Authorization: `Bearer ${token}` } : {}),
  }, body: JSON.stringify(data) });
}
const settings = await fetch(`${base}/auth/v1/settings`, { headers: { apikey: key } });
assert.equal(settings.ok, true);
const auth = await settings.json();
assert.equal(auth.disable_signup, true); checks++;
assert.equal(auth.mailer_autoconfirm, true); checks++;
assert.equal(auth.external.google, true); checks++;
const anonymous = await post('/functions/v1/account-admin', { action: 'provision' });
assert.equal(anonymous.status, 401); checks++;
const bad = await post('/functions/v1/account-login', { username, password: 'not-the-actual-password' });
assert.equal(bad.status, 401); checks++;
const login = await post('/functions/v1/account-login', { username, password });
assert.equal(login.status, 200, 'Username/password login failed');
const session = await login.json();
assert.equal(typeof session.access_token, 'string'); checks++;
assert.equal(login.headers.get('access-control-allow-origin'), origin); checks++;
// PostgREST schema is explicit; never probe an unrelated public-schema function.
const contextResponse = await fetch(`${base}/rest/v1/rpc/account_context`, { method: 'POST', headers: {
    ...headers, Authorization: `Bearer ${session.access_token}`, 'Content-Profile': 'greencare',
  }, body: '{}' });
  assert.equal(contextResponse.ok, true, 'Provisioned account context unavailable');
  const info = await contextResponse.json();
  assert.equal(info.username, username); checks++;
  assert.equal(info.password_change_required, true); checks++;
  assert.equal(info.is_platform_admin, false); checks++;
const blocked = await post('/functions/v1/account-admin', {
  action: 'provision', request_id: crypto.randomUUID(), username: 'must-not-create',
  email: 'must-not-create@example.invalid', password: crypto.randomUUID(),
  role: 'owner', pharmacy_name: 'Must not create before password change',
}, session.access_token);
assert.equal(blocked.status, 403); checks++;
const incorrectOld = await post('/functions/v1/account-admin', {
  action: 'change_password', old_password: 'not-the-actual-password', new_password: crypto.randomUUID(),
}, session.access_token);
assert.equal(incorrectOld.status, 400); checks++;
const privateRpc = await fetch(`${base}/rest/v1/rpc/finish_password_change`, {
  method: 'POST', headers: { ...headers, Authorization: `Bearer ${session.access_token}`, 'Content-Profile': 'greencare' },
  body: JSON.stringify({ p_user_id: crypto.randomUUID() }),
});
assert.ok([401,403,404].includes(privateRpc.status)); checks++;
await fetch(`${base}/auth/v1/logout?scope=local`, { method: 'POST', headers: {
  apikey: key, Authorization: `Bearer ${session.access_token}`,
}});
console.log(`${checks} hosted account checks passed. Password, session tokens and personal data were not printed.`);
