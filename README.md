# Tender Assist

Native Flutter Android app for tender discovery, document readiness, eligibility matching and guided bid preparation.

## Phase 2 foundation
- Indus Appstore distribution target
- Server-controlled 14-day full-access trial
- Trial does not reset on reinstall for the same account
- Subscription entitlement gate after trial
- Monthly/yearly plan catalog is server-configurable
- Server-side enforcement for premium writes and eligibility/bid workflows
- Existing user documents remain readable/exportable after expiry
- Supabase Auth, Postgres/RLS, private Storage, Edge eligibility engine
- GitHub Actions builds release APK + AAB

Payment merchant credentials and final plan prices are intentionally not stored in the app or public repository. They will be connected server-side before store release.
