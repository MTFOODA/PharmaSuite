import { execFileSync } from 'node:child_process';
import { writeFileSync, unlinkSync } from 'node:fs';
import { resolve } from 'node:path';
import { randomUUID } from 'node:crypto';

// مخرجات الأوامر الحاملة للمفاتيح لا تُطبع؛ الملفات المؤقتة SQL فقط وليست أسراراً.
export const project = 'ughstqmynlougwlwsbgm';
export const api = `https://${project}.supabase.co`;
export function cli(args) {
  const path = process.env.SUPABASE_CLI_PATH;
  if (!path) throw new Error('SUPABASE_CLI_PATH is required');
  try {
    return JSON.parse(execFileSync(process.execPath, [path, ...args, '--output', 'json'],
      { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 12 * 1024 * 1024 }));
  } catch (error) {
    // SQL errors contain no credential; only expose a bounded diagnostic when requested.
    const message = String(error.stderr ?? '').match(/ERROR:[\s\S]{0,350}/)?.[0] ??
      String(error.stderr??'').match(/[^\r\n]*read.only[^\r\n]*/i)?.[0];
    throw new Error(`Supabase request failed${message ? `: ${message}` : '; command output suppressed'}`);
  }
}
export function sql(query, readOnly = false) {
  const path = resolve(`supabase/.temp/scenario-${randomUUID()}.sql`);
  writeFileSync(path, query, 'utf8');
  try {
    return cli(['db', 'query', `--remote=${project}`, '--file', path,
      ...(readOnly ? ['--read-only'] : ['--yes'])]).rows;
  } finally { unlinkSync(path); }
}
export function serviceHeaders() {
  const result = cli(['projects', 'api-keys', `--remote=${project}`, '--reveal']);
  const rows = Array.isArray(result) ? result : result.keys ?? result.api_keys ?? result.rows;
  const key = rows.find(r => r.name === 'service_role');
  const secret = key?.api_key ?? key?.key;
  if (!secret) throw new Error('Authorized service credential unavailable');
  return { apikey: secret, Authorization: `Bearer ${secret}`, 'Content-Type': 'application/json', 'Content-Profile': 'greencare' };
}
export const literal = value => value == null ? 'null' : `'${String(value).replaceAll("'", "''")}'`;
export async function serviceRpc(headers, name, body) {
  const response = await fetch(`${api}/rest/v1/rpc/${name}`, { method: 'POST', headers, body: JSON.stringify(body) });
  if (!response.ok) throw new Error(`${name} failed (${response.status}); response suppressed`);
  return response.json();
}
