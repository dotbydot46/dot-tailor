# Dot Tailor

**Start small. Solve real problems. Improve dot by dot.**

Dot Tailor is a mobile-first management application for tailoring businesses, initially focused on Afghanistan. The agreed v1.0 targets Android and iOS using Flutter and Supabase/PostgreSQL.

## Development status

This is a development repository, not a production release. The existing browser evaluation and mobile source are the starting point. Use fictional data only until database access control, authentication, recovery and native-device tests pass.

## Version 1.0

- Phone-number and password accounts; no SMS OTP in the first release.
- Separate workspaces for each shop, with owner, manager and employee permissions.
- Customer records, configurable measurements and preserved measurement history.
- Orders, job assignments, production stages, quality approval and delivery.
- Manual partial payments, balances and business reports.
- Owner-managed employees and connected employees.
- Pashto, Dari and English; AFN default.
- Internal notifications and feedback.

Receipts, customer tracking, WhatsApp/SMS customer notifications, printer integrations, subscriptions, online payments and full offline sync are deferred.

## Security and development standards

Never commit secrets or customer records. Use only the Supabase publishable key in clients. The phone number is unverified and must not be used as proof of ownership. Implement safe account recovery before public launch. Enforce shop isolation at the database layer, not only in the UI.

The dedicated Dot Tailor database must be separate from any existing projects. Do not use AMK Care's database.

No features are considered production-ready until they have been implemented, tested and documented.

**One step forward. Dot by dot.**
