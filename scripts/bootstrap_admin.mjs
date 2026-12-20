import { execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';

// أداة إعداد محلية فقط: لا تُضاف كلمات المرور أو مفاتيح الخدمة إلى أي ملف أو مخرجات.
const project = 'ughstqmynlougwlwsbgm';
const api = `https://${project}.supabase.co`;
const cliPath = process.env.SUPABASE_CLI_PATH;
if (!cliPath) throw new Error('SUPABASE_CLI_PATH is required');
function cli(args) {
  try {
    const value = execFileSync(process.execPath, [cliPath, ...args, '--output', 'json'], {
      encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'],
    });
    return JSON.parse(value);
  } catch {
    throw new Error('Supabase CLI request failed; credential-bearing output suppressed.');
  }
}
const keys = cli(['projects','api-keys',`--remote=${project}`,'--reveal']);
const rows = Array.isArray(keys) ? keys : keys.keys ?? keys.api_keys ?? keys.rows;
if (!Array.isArray(rows)) throw new Error('Unexpected API key response');
const service = rows.find((row) => row.name === 'service_role');
const serviceKey = service?.api_key ?? service?.key;
if (!serviceKey) throw new Error('Service key unavailable');
if (process.argv.includes('--inspect')) {
  console.log('Authorized project service credential available; value not printed.');
  process.exit(0);
}
if (!process.argv.includes('--provision')) throw new Error('Use --inspect or --provision');
const email = process.env.PHARMASUITE_ADMIN_EMAIL?.trim().toLowerCase();
const password = process.env.PHARMASUITE_BOOTSTRAP_PASSWORD;
if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || !password || password.length < 8) {
  throw new Error('Admin email and an initial password of at least 8 characters are required');
}
const headers = { apikey: serviceKey, Authorization: `Bearer ${serviceKey}`, 'Content-Type': 'application/json' };
const literal = (value) => `'${value.replaceAll("'", "''")}'`;
const queryFile = resolve('supabase/.temp/bootstrap-account.sql');
writeFileSync(queryFile, `select id from auth.users where lower(email)=${literal(email)};`, 'utf8');
const found = cli(['db','query',`--remote=${project}`,'--read-only','--file',queryFile]);
let userId = found.rows?.[0]?.id;
if (userId) {
  // الحساب المطابق لبريد المالك فقط؛ نحافظ على هويات Google المرتبطة ونحدّث كلمة البداية بطلبه.
  const result = await fetch(`${api}/auth/v1/admin/users/${userId}`, { method: 'PUT', headers,
    body: JSON.stringify({ password, email_confirm: true }) });
  if (!result.ok) throw new Error(`Requested account update failed (${result.status})`);
} else {
  const result = await fetch(`${api}/auth/v1/admin/users`, { method: 'POST', headers,
    body: JSON.stringify({ email, password, email_confirm: true, app_metadata: { greencare_bootstrap: true } }) });
  if (!result.ok) throw new Error(`Requested account creation failed (${result.status})`);
  userId = (await result.json()).id;
}
if (typeof userId !== 'string' || !/^[0-9a-f-]{36}$/i.test(userId)) throw new Error('Invalid identity response');
writeFileSync(queryFile, `begin;
insert into greencare.accounts(user_id,username,email,password_change_required)
values(${literal(userId)}::uuid,'fooda',${literal(email)},true)
on conflict(user_id) do update set username='fooda',email=excluded.email,password_change_required=true;
insert into greencare.profiles(id,display_name) values(${literal(userId)}::uuid,'fooda') on conflict(id) do nothing;
insert into greencare.platform_admins(user_id) values(${literal(userId)}::uuid) on conflict(user_id) do update set active=true;
commit;`, 'utf8');
cli(['db','query',`--remote=${project}`,'--file',queryFile,'--yes']);
writeFileSync(resolve('supabase/.temp/bootstrap-result.json'), JSON.stringify({ user_id: userId, username: 'fooda', password_change_required: true }));
console.log('Requested fooda account provisioned; initial password change required. Credentials not printed.');
