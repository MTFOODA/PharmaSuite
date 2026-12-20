import { body, failure, preflight, publicKey, response, rpc, text, url } from '../_shared/accounts.ts';

// نقطة الدخول الوحيدة غير المحمية: تتحقق من كلمة المرور لدى Supabase Auth نفسه.
Deno.serve(async (request) => {
  const early = preflight(request); if (early) return early;
  try {
    const data = await body(request);
    const username = text(data, 'username', 32).trim().toLowerCase();
    const password = text(data, 'password', 256);
    if (!/^[a-z0-9][a-z0-9_.-]{2,31}$/.test(username)) return response(request, { error: 'invalid_credentials' }, 401);
    const ip = request.headers.get('x-forwarded-for')?.split(',').at(-1)?.trim() ?? 'unknown';
    const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(`${ip}|${username}`));
    const bucket = Array.from(new Uint8Array(bytes)).map((v) => v.toString(16).padStart(2, '0')).join('');
    const email = await rpc('resolve_account_login', { p_username: username, p_bucket: bucket });
    const result = await fetch(`${url}/auth/v1/token?grant_type=password`, {
      method: 'POST', headers: { apikey: publicKey, 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: email ?? 'unavailable@invalid.example', password }),
    });
    if (!result.ok || !email) return response(request, { error: 'invalid_credentials' }, 401);
    const session = await result.json();
    // لا نُرجع مزودات OAuth أو أي بيانات Admin؛ رموز الجلسة تخص صاحب بيانات الدخول فقط.
    return response(request, { access_token: session.access_token, refresh_token: session.refresh_token });
  } catch (error) { return failure(request, error); }
});
