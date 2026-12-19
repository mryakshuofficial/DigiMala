# DigiMala Backend

API/server only. This project does not add a web frontend.

Stack:

- NestJS
- PostgreSQL
- Prisma ORM
- JWT access + refresh sessions
- Swagger/OpenAPI in development/staging when enabled

Production requirements before REMOTE/HYBRID app verification:

- PostgreSQL database URL
- deployed HTTPS API domain
- SMS and/or email OTP provider credentials
- object storage credentials for image/audio media
- long random JWT secrets

`OTP_MODE=development` is allowed only for local development. Production must use a real provider and must not log OTPs.

## Supabase zero-cost starter path

For an initial central database on Supabase, create a Supabase project and
review/apply `backend/supabase/schema.sql` in the Supabase SQL Editor or your
migration tooling. The SQL prepares PostgreSQL tables, indexes, foreign keys,
storage metadata, and starter Row Level Security policies.

Flutter receives only public client values through `--dart-define`:

```powershell
flutter run -d <DEVICE_ID> --debug --dart-define=SUPABASE_URL=YOUR_PROJECT_URL --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY --dart-define=DIGIMALA_BACKEND_MODE=HYBRID
```

Never put the Supabase service-role key, database password, JWT secrets, SMTP
secrets, or storage private keys inside the Flutter app. Those belong only in a
trusted backend/server environment.
