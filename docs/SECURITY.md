# Security

This is a security plan, not a completed security assessment. Keep secrets,
real customer records, prescriptions, database backups and payment details out
of Git. Never trust roles, identity, prices, eligibility, delivery coverage or
payment success provided by the client.

Verify Supabase tokens and enforce tenant-scoped authorization server-side.
Public registration must not grant staff roles. Restrict PostgreSQL to private
network access and use least-privilege database roles. Store prescription files
privately, validate uploads, authorize short-lived access and audit safe
metadata without logging prescription contents, passwords or tokens.

Use atomic, audited and idempotent stock/financial operations; exact monetary
values; provider-verified webhook signatures; and explicit error responses.
Disable unverified payment and regulated medicine ordering in production.
Obtain appropriate professional and legal review before enabling dispensing.
