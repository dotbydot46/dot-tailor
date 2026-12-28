# Dot Tailor mobile database

The mobile app uses the v03 API with shop_members, order_items and jobs. The standalone schema.sql and its CI workflow use a different model. They cannot provision or upgrade the pilot. A complete clean-install baseline for v03 is still needed.

## Production stages

The two migrations recorded in supabase/production_stages_pilot.sql were applied separately on 28 December 2026. The first adds the enum value. The second updates the transition function, label mapping and worker job list. Neither rewrites existing orders. Older builds that request Finishing immediately after Stitching must be updated.

Use a client that follows Assigned → Cutting → Stitching → Trouser stitching → Finishing → Quality check → Ready → Delivered. Staff can return an order from Quality check to Finishing. Workers pass job IDs and staff pass order IDs.

## Verify an existing pilot

Use a disposable environment with the same schema when available. Run test/sql/pilot_workflow.sql as postgres in one session. It creates fictional identities inside a transaction and switches to authenticated for app calls. It tests all twelve mobile RPCs, duplicate requests, overpayment, measurement snapshots, worker visibility, outsider access, rework, contact and delivery. Success returns “passed and rolled back”. Sequence counters may advance. Review any external triggers before running on another environment.

Avoid restoring the previous functions while jobs use trouser_stitching. Keep the enum and correct transition logic in a follow-up migration.
