-- DigiMala one-time Super Admin bootstrap.
-- Run only after the real first admin has signed up in Supabase Auth.
-- Replace the UUID with Authentication > Users > target user > User UID.
-- Never run this from Flutter and never put database passwords/service-role keys in the app.

insert into public.profiles (
  id,
  email,
  mobile,
  full_name,
  preferred_language,
  platform_role,
  status
)
values (
  '00000000-0000-0000-0000-000000000000'::uuid,
  null,
  null,
  'DigiMala Super Admin',
  'gu',
  'SUPER_ADMIN'::public.platform_role,
  'ACTIVE'::public.user_status
)
on conflict (id) do update set
  platform_role = 'SUPER_ADMIN'::public.platform_role,
  status = 'ACTIVE'::public.user_status,
  updated_at = now();
