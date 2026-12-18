# Deployment

Nothing has been deployed or verified from this repository. A future release
should build Flutter Web and serve static files through Cloudflare Pages or an
appropriate Cloudflare static-hosting service, with SPA fallback, HTTPS,
security headers, correct asset caching, API origin and OAuth callbacks.
Flutter build-time values exposed to browsers must be public.

FastAPI requires a separate Python/container-compatible host and a private
PostgreSQL connection. Static Cloudflare hosting alone does not run the Python
backend. Keep staging and production separate, protect secrets using the host's
secret manager, and verify migrations, rollback, backups and health checks.

Do not deploy, change DNS, buy services, or enable automatic production
deployment without explicit owner approval. Do not claim a Cloudflare build or
domain is working until independently verified.
