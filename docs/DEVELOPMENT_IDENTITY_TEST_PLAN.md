# Scoped Auth identity verification proposal

Current inspection found zero Auth users. Anonymous/non-member denial tests
pass, but owner/pharmacist success paths need a genuine Supabase Auth subject.
The existing instruction excluding Auth changes remains in force; this proposal
requires explicit permission. It does not implement login/registration UI.

Proposed operation on the existing project only:

1. Generate a random email under reserved `example.invalid` and a random
   password in process memory. Use official Auth Admin `POST /auth/v1/admin/users`
   with `email_confirm: true` so no email is sent. Read a server credential from
   existing private CLI configuration only; never print, save or pass it to
   Flutter.
2. Create a unique throwaway pharmacy and membership for that returned user ID
   inside `greencare`. No existing user, pharmacy or membership is changed.
3. Obtain a genuine short-lived user session through the official Auth API.
   Exercise category/product creation, global draft selection with exact local
   prices, duplicate selection and cross-tenant denial using that user's JWT.
4. Clean up only rows belonging to that exact generated test pharmacy, revoke
   the test session, and delete only the Auth user returned in step 1 through
   `DELETE /auth/v1/admin/users/{id}`. Verify those exact fixture IDs are absent.

No paid branch, new infrastructure, production bypass, Auth configuration
change, or unrelated-data deletion is proposed. Successful testing would permit
progress on protected runtime workflows while final authentication UI remains
deferred.
