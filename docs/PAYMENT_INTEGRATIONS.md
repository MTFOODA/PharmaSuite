# Payment integrations

No payment gateway or webhook is implemented. The target methods are cash on
delivery, authorized card/wallet hosted checkout, and InstaPay where permitted.
COD begins unpaid. InstaPay references or evidence require authorized manual
verification unless an official merchant integration is available.

Evaluate Paymob and other licensed providers against current official
documentation and merchant agreements before choosing. Backend-created payment
sessions, server-calculated amounts, verified signatures, idempotent events,
reconciliation and explicit refund states are mandatory. Never store raw card
data or claim simulated transactions succeeded. Sandbox and merchant credentials
must be supplied securely and live methods remain disabled until verified.
