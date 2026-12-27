# Dot Tailor

**Start small. Solve real problems. Improve dot by dot.**

Dot Tailor is a mobile-first management application for tailoring businesses, initially focused on Afghanistan. The agreed v1.0 targets Android and iOS using Flutter and Supabase/PostgreSQL.

## Development status

This is a development repository, not a production release. The existing browser evaluation and mobile source are the starting point. Use fictional data only until database access control, authentication, recovery and native-device tests pass.

## Version 1.0

- Email and password accounts for the development pilot; phone-number login is deferred.
- Separate workspaces for each shop, with owner, manager and employee permissions.
- Customer records, configurable measurements and preserved measurement history.
- Orders, job assignments, production stages, quality approval and delivery.
- Manual partial payments, balances and business reports.
- Owner-managed employees and connected employees.
- Pashto, Dari and English; AFN default.
- Internal notifications and feedback.

Receipts, customer tracking, WhatsApp/SMS customer notifications, printer integrations, subscriptions, online payments and full offline sync are deferred.

## Security and development standards

Never commit secrets or customer records. Use only the Supabase publishable key in clients. Customer and employee contact numbers are unverified and must not be used as proof of ownership. Implement safe account recovery before public launch. Enforce shop isolation at the database layer, not only in the UI.

The dedicated Dot Tailor database must be separate from any existing projects. Do not use AMK Care's database.

No features are considered production-ready until they have been implemented, tested and documented.

**One step forward. Dot by dot.**


## Run the native development app

Install Flutter stable and Android Studio, then generate native runners (preserve the checked-in application source and pubspec).

```sh
flutter create --platforms=android,ios --org com.dotbydot --project-name dot_tailor .
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_KEY=YOUR_PUBLISHABLE_KEY
```

Use a dedicated Supabase development project. Review and test supabase/schema.sql against a fresh database before real data. Enable the Email provider, keep email confirmation on, and leave Phone disabled for the development pilot. Verify the actual provider configuration, email delivery and secure recovery before launch. Native builds and hosted backend have not yet been verified.

See docs/ROADMAP.md, docs/BRAND.md and the automated test workflow. The initial source implements one garment type and one assigned employee per order. Manager provisioning, translations, notifications, multi-item orders and release hardening remain outstanding.

## v0.3 live development pilot

Use the dedicated dot-tailors Supabase project. The GitHub Actions debug APK includes the project's public client URL and publishable key (not a server secret). Live schema and the original isolated CI bootstrap are different; do not apply the old schema.sql to the live project. See supabase/live-upgrades/mobile_pilot_v03_api.sql. The mobile pilot currently supports creating and progressing a single garment type/job per order; complex orders are summary-only. Email delivery and device sign-in require verification; use fictional records only. Employee pay and localisation are deferred. The teal/mint palette is applied; the original logo artwork is still pending.

## v0.3.1 — email authentication

The pilot uses native Supabase email/password signup and sign-in. Confirm the account using the email link if confirmation is enabled, then return to the app and sign in. Supabase's default email sender is limited to authorized team email addresses and is not suitable for public onboarding. Use an authorized team email for testing or create an explicitly confirmed test user through the project's Authentication > Users dashboard. Do not disable email confirmation for a public pilot. Configure production SMTP, confirmation redirects and secure account recovery before public release. No Twilio credentials are needed. Customer and employee contact phone numbers remain supported. Existing shop and database records are unchanged.
