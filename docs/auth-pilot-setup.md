# Dot Tailor authentication pilot setup

The Android client now uses email verification codes for signup and password recovery, not browser redirects. Existing email/password logins remain supported.

## Required hosted configuration (not automatically deployed)

Open the Dot Tailor Supabase project `shtwxjazzhntqdlhrity` in the dashboard. Keep email confirmation enabled, set the password minimum to 8 characters, and ensure the password policy matches the application. Do not disable email confirmation to work around redirects.

In Authentication → Email Templates replace Confirm signup and Reset password contents with code-based templates. Supabase may require custom SMTP, a Send Email hook or a paid plan to edit hosted templates. See https://supabase.com/docs/guides/auth/auth-email-templates and https://supabase.com/docs/guides/auth/passwords. Configure SMTP and test delivery to an external pilot address before inviting users; built-in mail delivery may have restrictions.

### Confirm signup

Subject: Dot Tailor — د حساب تایید

```html
<div style="font-family:Arial,sans-serif;max-width:480px;margin:auto;padding:24px">
<h2 style="color:#106e68">Dot Tailor</h2>
<p dir="rtl">د خپل حساب د تایید لپاره لاندې کوډ په اپلیکیشن کې ولیکئ.</p>
<p>Enter this verification code in Dot Tailor:</p>
<p dir="ltr" style="font-size:28px;font-weight:bold;letter-spacing:4px">{{ .Token }}</p>
<p dir="rtl">دا کوډ له بل چا سره مه شریکوئ.</p>
<p>If you did not request this, ignore this email. Never share this code.</p>
</div>
```

### Reset password

Subject: Dot Tailor — د پټنوم بدلول

```html
<div style="font-family:Arial,sans-serif;max-width:480px;margin:auto;padding:24px">
<h2 style="color:#106e68">Dot Tailor</h2>
<p dir="rtl">د پټنوم بدلولو لپاره لاندې کوډ په اپلیکیشن کې ولیکئ.</p>
<p>Enter this recovery code in Dot Tailor:</p>
<p dir="ltr" style="font-size:28px;font-weight:bold;letter-spacing:4px">{{ .Token }}</p>
<p dir="rtl">دا کوډ له بل چا سره مه شریکوئ.</p>
<p>If you did not request this, ignore this email. Never share this code.</p>
</div>
```

Do not include the default localhost confirmation link in these templates. For any remaining link-based auth flow, configure a real verified application URL separately; no public web callback is currently implemented.

## Release checks

- Register a new test account with an 8-character password; receive code and verify inside the app.
- Confirm incorrect or expired code fails; resend after the cooldown.
- Sign in with existing confirmed account; check session persists across app restart.
- Request recovery code; enter it; verify password and confirmation fields; sign in using the new password.
- Cancel recovery and ensure it signs out.
- Test wrong email, incorrect credentials, network failure and email rate limits.
- Check Pashto, Dari and English layouts and messages.
- Do not add fictional customer records in the existing live shop.

No actual email credentials or OTPs belong in source control. Hosted configuration and real-device testing must be completed before marking auth ready.
