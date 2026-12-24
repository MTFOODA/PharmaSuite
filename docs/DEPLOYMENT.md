# Deployment

Nothing has been deployed. The target web architecture is a compiled Flutter
Web application served as static assets through Cloudflare Pages or a suitable
static host. Supabase provides Auth and business data APIs; it is not a
separate Python service. Cloudflare static hosting does not run PostgreSQL or
transactional database code.

Before a future release, configure environment-specific public Supabase URL
and publishable key, restrict redirect origins, set security headers and cache
rules, verify SPA refresh behavior, camera permissions and fresh asset
deployment. Keep all service-role, database and provider credentials server-
side in Supabase Edge Function secrets.

No Cloudflare account, domain, DNS, production build pipeline or deployment
credential has been configured. Do not deploy, change DNS or purchase
infrastructure without explicit owner approval.
