# Dot Tailor v0.6.5 Android authentication pilot

This build uses Supabase's default confirmation and recovery email links. No custom domain or SMTP is needed to test with eligible recipients. Do not use the old code-only templates with this build.

## Required dashboard configuration (not changed automatically)

Open https://supabase.com/dashboard/project/shtwxjazzhntqdlhrity/auth/url-configuration

Add these two exact **Redirect URLs** (no wildcard):

- com.dotbydot.dottailor://auth-callback/confirm
- com.dotbydot.dottailor://auth-callback/recovery

Keep email confirmation enabled. Keep default link-based Confirm signup and Reset password email templates. Set the hosted minimum password length to 8 if it is currently higher, retaining other appropriate password protections. The app passes explicit redirect URLs; the old localhost site URL is not a valid fallback. Do not set a fictitious website URL; configure a real HTTPS website for general site links when available.

Install v0.6.5 on the Android phone. Open the confirmation/recovery email **on the same Android phone** where the request was made. PKCE exchanges a short-lived code using the local verifier. Do not forward or paste the authentication link into chat. Do not open a recovery link on another phone or clear app data between requesting and opening it. If a link expires, request a new one. Old emails may still contain the old localhost destination.

The custom scheme is an Android pilot solution; it is not a verified HTTPS app link. Use verified app links when a domain is available. The app rejects implicit bearer-token callbacks and requires the SDK to exchange a PKCE code; it does not silently replace a signed-in shop session. Session persistence currently uses the SDK default storage; encrypted storage and full security validation remain release tasks.

## Acceptance checks (physical device)

- Register with a valid email and 8+ character password; the next screen must ask for an email link, not a code.
- Open the new email on the same Android phone, allow Dot Tailor to open, and sign in if required.
- Confirm normal sign-in, restart and sign-out.
- While signed out, request password reset, open the newest email on that phone, choose and confirm new password, then sign in again.
- Verify expired/invalid/duplicate links, cancellation, different device, and killed-app recovery.
- Verify recovery cannot replace an active shop account.
- Test Pashto, Dari, English and narrow screens.
- Test with an eligible email address first. Supabase default SMTP may only deliver to project team addresses and is rate limited; configure custom SMTP before external rollout. Do not invite tailors to the project dashboard or grant admin permissions to work around email delivery.
- Use separate test shops and fictional customers.

Official reference: https://supabase.com/docs/guides/auth/native-mobile-deep-linking and https://supabase.com/docs/guides/auth/redirect-urls.

No existing user or customer records should be modified for this setup. The build and real email flow must pass before pilot distribution.
