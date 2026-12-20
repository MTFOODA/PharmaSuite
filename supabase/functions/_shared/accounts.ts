// الأسرار تُقرأ من بيئة Edge فقط، ولا تعود إلى Flutter أو سجلات الأخطاء.
export const url = Deno.env.get('SUPABASE_URL')!;
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
export const publicKey = Deno.env.get('SUPABASE_ANON_KEY')!;
const allowedOrigins = new Set([
  'https://pharmasuite.mtfooda.workers.dev',
  'http://localhost:8080',
]);

export function response(request: Request, data: unknown, status = 200): Response {
  const origin = request.headers.get('origin');
  const headers: Record<string, string> = {
    'Content-Type': 'application/json', 'Cache-Control': 'no-store',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS', 'Vary': 'Origin',
  };
  if (origin && allowedOrigins.has(origin)) headers['Access-Control-Allow-Origin'] = origin;
  return new Response(JSON.stringify(data), { status, headers });
}

export function preflight(request: Request): Response | null {
  const origin = request.headers.get('origin');
  if (origin && !allowedOrigins.has(origin)) return response(request, { error: 'origin_not_allowed' }, 403);
  if (request.method === 'OPTIONS') return response(request, {});
  if (request.method !== 'POST') return response(request, { error: 'method_not_allowed' }, 405);
  return null;
}

export async function body(request: Request): Promise<Record<string, unknown>> {
  // القراءة محدودة حتى لو لم يرسل العميل Content-Length.
  const reader = request.body?.getReader();
  if (!reader) throw new Error('invalid_request');
  let size = 0;
  const chunks: Uint8Array[] = [];
  while (true) {
    const part = await reader.read();
    if (part.done) break;
    size += part.value.length;
    if (size > 16384) { await reader.cancel(); throw new Error('invalid_request'); }
    chunks.push(part.value);
  }
  const all = new Uint8Array(size); let offset = 0;
  for (const chunk of chunks) { all.set(chunk, offset); offset += chunk.length; }
  const data = JSON.parse(new TextDecoder().decode(all));
  if (!data || typeof data !== 'object' || Array.isArray(data)) throw new Error('invalid_request');
  return data;
}

export function text(data: Record<string, unknown>, key: string, max = 254): string {
  const value = data[key];
  if (typeof value !== 'string' || value.length === 0 || value.length > max) throw new Error('invalid_request');
  return value;
}

export async function rpc(name: string, params: Record<string, unknown>): Promise<unknown> {
  const result = await fetch(`${url}/rest/v1/rpc/${name}`, {
    method: 'POST', headers: {
      apikey: serviceKey, Authorization: `Bearer ${serviceKey}`,
      'Content-Type': 'application/json', 'Content-Profile': 'greencare',
    }, body: JSON.stringify(params),
  });
  if (!result.ok) {
    // لا نمرر رسائل SQL التي قد تحتوي أسماء أو عناوين بريد إلى استجابة عامة.
    const error = await result.json().catch(() => ({}));
    throw new Error(error.code === '23505' ? 'account_conflict' : error.code === '42501' ? 'not_allowed' : 'operation_failed');
  }
  const raw = await result.text();
  return raw ? JSON.parse(raw) : null;
}

export async function actor(request: Request): Promise<{ id: string; email: string; token: string }> {
  const token = request.headers.get('authorization')?.replace(/^Bearer\s+/i, '');
  if (!token) throw new Error('not_authenticated');
  const result = await fetch(`${url}/auth/v1/user`, { headers: {
    apikey: publicKey, Authorization: `Bearer ${token}`,
  }});
  if (!result.ok) throw new Error('not_authenticated');
  const user = await result.json();
  if (!user.id || !user.email || user.is_anonymous) throw new Error('not_authenticated');
  return { id: user.id, email: user.email, token };
}

export async function createIdentity(email: string, password: string, requestId: string): Promise<string> {
  const result = await fetch(`${url}/auth/v1/admin/users`, { method: 'POST', headers: {
    apikey: serviceKey, Authorization: `Bearer ${serviceKey}`, 'Content-Type': 'application/json',
  }, body: JSON.stringify({ email, password, email_confirm: true,
    app_metadata: { greencare_provisioning_request: requestId } }),
  });
  if (!result.ok) throw new Error('identity_creation_failed');
  const user = await result.json();
  if (typeof user.id !== 'string') throw new Error('identity_creation_failed');
  return user.id;
}

export function failure(request: Request, error: unknown): Response {
  const code = error instanceof Error ? error.message : 'operation_failed';
  const allowed = ['invalid_request', 'not_authenticated', 'not_allowed', 'account_conflict', 'identity_creation_failed', 'old_password_invalid', 'activation_pending'];
  return response(request, { error: allowed.includes(code) ? code : 'operation_failed' },
    code === 'not_authenticated' ? 401 : code === 'not_allowed' ? 403 : code === 'account_conflict' ? 409 : 400);
}
