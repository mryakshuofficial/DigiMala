const { PrismaClient } = require("@prisma/client");

const prisma = new PrismaClient();

const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function required(name) {
  const value = process.env[name]?.trim();
  if (!value) {
    throw new Error(`${name} is required`);
  }
  return value;
}

async function main() {
  const userId = required("SUPER_ADMIN_USER_ID");
  if (!uuidPattern.test(userId)) {
    throw new Error("SUPER_ADMIN_USER_ID must be a Supabase auth.users.id UUID");
  }

  const email = process.env.SUPER_ADMIN_EMAIL?.trim() || null;
  const mobile = process.env.SUPER_ADMIN_MOBILE?.trim() || null;
  const fullName =
    process.env.SUPER_ADMIN_FULL_NAME?.trim() || "DigiMala Super Admin";
  const preferredLanguage =
    process.env.SUPER_ADMIN_PREFERRED_LANGUAGE?.trim() || "gu";

  await prisma.$executeRaw`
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
      ${userId}::uuid,
      ${email},
      ${mobile},
      ${fullName},
      ${preferredLanguage},
      'SUPER_ADMIN'::public.platform_role,
      'ACTIVE'::public.user_status
    )
    on conflict (id) do update set
      email = coalesce(excluded.email, public.profiles.email),
      mobile = coalesce(excluded.mobile, public.profiles.mobile),
      full_name = excluded.full_name,
      preferred_language = excluded.preferred_language,
      platform_role = 'SUPER_ADMIN'::public.platform_role,
      status = 'ACTIVE'::public.user_status,
      updated_at = now()
  `;

  console.log(`DigiMala Super Admin ready for auth user ${userId}`);
}

main()
  .catch((error) => {
    console.error(error.message);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
