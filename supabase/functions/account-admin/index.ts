import { actor, body, createIdentity, failure, preflight, publicKey, response, rpc, text, url } from '../_shared/accounts.ts';

// لا نعتمد على user_metadata أو اسم fooda في منح الصلاحية؛ القرار من قاعدة البيانات.
Deno.serve(async (request) => {
  const early = preflight(request); if (early) return early;
  try {
    const user = await actor(request);
    const data = await body(request);
    const action = text(data, 'action', 40);
    if (action === 'change_password') {
      const oldPassword = text(data, 'old_password', 256);
      const newPassword = text(data, 'new_password', 72);
      if (newPassword.length < 8 || newPassword === oldPassword) throw new Error('invalid_request');
      // إثبات مستقل لكلمة المرور القديمة، حتى لو تجاهل إصدار Auth القديم current_password.
      const verified = await fetch(`${url}/auth/v1/token?grant_type=password`, {
        method: 'POST', headers: { apikey: publicKey, 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: user.email, password: oldPassword }),
      });
      if (!verified.ok) throw new Error('old_password_invalid');
      const verification = await verified.json();
      if (verification.user?.id !== user.id) throw new Error('old_password_invalid');
      await fetch(`${url}/auth/v1/logout?scope=local`, { method: 'POST', headers: {
        apikey: publicKey, Authorization: `Bearer ${verification.access_token}`,
      }});
      const changed = await fetch(`${url}/auth/v1/user`, {
        method: 'PUT', headers: { apikey: publicKey, Authorization: `Bearer ${user.token}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ password: newPassword, current_password: oldPassword }),
      });
      if (!changed.ok) throw new Error('old_password_invalid');
      try { await rpc('finish_password_change', { p_user_id: user.id }); }
      catch { return response(request, { error: 'activation_pending', password_updated: true }, 503); }
      // إبطال رموز التجديد للأجهزة الأخرى بعد تغيير كلمة المرور.
      await fetch(`${url}/auth/v1/logout?scope=others`, { method: 'POST', headers: {
        apikey: publicKey, Authorization: `Bearer ${user.token}`,
      }});
      return response(request, { changed: true });
    }
    if (action !== 'provision') throw new Error('invalid_request');
    const requestId = text(data, 'request_id', 36);
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(requestId)) throw new Error('invalid_request');
    const username = text(data, 'username', 32).trim().toLowerCase();
    const email = text(data, 'email').trim().toLowerCase();
    const password = text(data, 'password', 72);
    if (password.length < 8) throw new Error('invalid_request');
    const pending = await rpc('reserve_account_provision', {
      p_actor: user.id, p_request_id: requestId, p_username: username, p_email: email,
      p_role: text(data, 'role', 20), p_pharmacy_id: data.pharmacy_id ?? null,
      p_pharmacy_name: data.pharmacy_id ? null : text(data, 'pharmacy_name', 200).trim(),
    }) as { completed: boolean; user_id?: string; pharmacy_id: string };
    if (pending.completed) return response(request, { user_id: pending.user_id, pharmacy_id: pending.pharmacy_id });
    // يعالج فقد الاستجابة من Auth دون إنشاء حساب ثانٍ أو الاستيلاء على حساب موجود.
    const existing = await rpc('find_provisioned_identity', { p_request_id: requestId }) as string | null;
    const id = existing ?? await createIdentity(email, password, requestId);
    const completed = await rpc('finish_account_provision', { p_actor: user.id, p_request_id: requestId, p_user_id: id });
    return response(request, completed);
  } catch (error) { return failure(request, error); }
});
