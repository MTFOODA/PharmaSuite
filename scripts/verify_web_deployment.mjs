import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';

// فحص HTTP ومطابقة ملفات البناء؛ لا يُعد مقارنة بصرية أو اختبارًا لموافقة Google.
const base = 'https://pharmasuite.mtfooda.workers.dev';
const files = ['index.html', 'main.dart.js', 'manifest.json', 'flutter_bootstrap.js',
  'assets/config/runtime.public.json',
  'assets/assets/brand/pharmasuite-emblem-3d-v2.png', 'icons/Icon-192.png',
  'assets/assets/backgrounds/pharma-light.png', 'assets/assets/backgrounds/pharma-dark.png',
  'assets/assets/brand/google-g.png', 'passkey_bridge.js', '.well-known/assetlinks.json'];
const hash = (value) => createHash('sha256').update(value).digest('hex');
for (const file of files) {
  const response = await fetch(`${base}/${file}`, { cache: 'no-store' });
  assert.equal(response.status, 200, `${file} unavailable`);
  const remote = Buffer.from(await response.arrayBuffer());
  const local = readFileSync(`frontend/greencare/build/web/${file}`);
  assert.equal(hash(remote), hash(local), `${file} differs from verified release`);
  if (file === 'index.html') assert.match(remote.toString(), /<title>PharmaSuite<\/title>/);
  if (file === 'manifest.json') assert.equal(JSON.parse(remote).name, 'PharmaSuite');
  if (file === '.well-known/assetlinks.json') {
    assert.match(response.headers.get('content-type') ?? '', /application\/json/);
    const links = JSON.parse(remote);
    assert.equal(links[0].target.package_name, 'com.example.greencare');
    assert.ok(links[0].relation.includes('delegate_permission/common.get_login_creds'));
    assert.ok(links[0].target.sha256_cert_fingerprints.length > 0);
  }
  if (file === 'assets/config/runtime.public.json') {
    const config = JSON.parse(remote);
    assert.deepEqual(Object.keys(config).sort(), ['SUPABASE_PUBLISHABLE_KEY', 'SUPABASE_URL']);
    assert.equal(config.SUPABASE_URL, 'https://ughstqmynlougwlwsbgm.supabase.co');
    assert.match(config.SUPABASE_PUBLISHABLE_KEY, /^sb_publishable_[A-Za-z0-9_-]+$/);
  }
  if (file === 'main.dart.js') {
    assert.equal(/sb_secret_[A-Za-z0-9_-]+/.test(remote.toString()), false,
      'Privileged key prefix in browser bundle');
    for (const rpc of ['pharmacy_workspace','workspace_records','staff_switch_directory','confirm_pos_sale','transfer_stock','demo_scenario','browse_customer_products','set_customer_favorite']) {
      assert.ok(remote.includes(Buffer.from(rpc)), `Missing operational integration: ${rpc}`);
    }
  }
}
const callback = await fetch(`${base}/auth/callback`, { cache: 'no-store' });
assert.equal(callback.status, 200, 'SPA callback unavailable');
assert.match(await callback.text(), /<title>PharmaSuite<\/title>/);
console.log(`${files.length+1} deployed HTTP/asset checks passed; public release bytes match the local build. Browser/Google/device acceptance remains separate.`);
