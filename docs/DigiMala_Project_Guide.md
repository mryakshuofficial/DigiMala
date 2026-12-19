# DigiMala — Complete Project Guide & Architecture Documentation

**Application ID:** `app.digimala.mobile`  
**App Name:** DigiMala  
**Version:** `1.0.0+1`  
**Platform:** Android (Flutter + Dart, Material 3, Riverpod, GoRouter, Native Kotlin Channels)  
**Backend / Database:** Supabase PostgreSQL + Row Level Security (RLS) + RPCs (with optional NestJS + Prisma API foundation in `backend/`)

---

## 1. Project Overview

**DigiMala** is an offline-first spiritual Jap, Mandir/Sanstha workspace, community, event, and Granthalaya (spiritual library) Android application built with Flutter and Material 3.

- **Offline-first counting:** Mala bead tapping and swiping remain 100% instant locally (`SharedPreferences` + native Android haptics + TTS) with zero network latency per bead.
- **HYBRID Cloud Synchronization:** When configured with `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `DIGIMALA_BACKEND_MODE=HYBRID`, authenticated users synchronize profiles, Jap sessions, workspaces, memberships, campaigns, contributions, community posts/comments/reactions/reports, events, library metadata, notifications, and settings with Supabase PostgreSQL.
- **Languages & Themes:** Full English, Hindi, and Gujarati localization (`lib/l10n/`), dynamic color themes, 5 spiritual presets, light/dark/system modes, reduced-motion support, and adjustable text scale.

---

## 2. Complete Feature List

1. **Onboarding & Localization:** First-launch language picker (`English`, `हिन्दी`, `ગુજરાતી`), 3-slide onboarding tour (replayable from Settings).
2. **Authentication:** Registration (Mobile + optional Email), Login (Email or Mobile + Password), Forgot Password / OTP-ready flow, Password Update, Guest mode, auto-refreshing JWT tokens stored in `FlutterSecureStorage`.
3. **Morphing Logo & Native Identity:** Custom `MorphingDigiMalaMark` splash animation (Bindu → 12-bead Mala ring → 3-petal Lotus), matching adaptive Android vector launcher icon (`ic_launcher_foreground.xml` / `ic_launcher_background.xml`) and legacy PNG mipmaps.
4. **Home Dashboard:** Greeting header, workspace selector chip, unread notifications badge, daily Jap progress ring/bar, Start Jap quick launch, quick actions (`Join`, `Workspace`, `History`, `Goals`, `Library`), active workspace/campaign preview, Daily Mantra card, upcoming event, and 7-day progress bars.
5. **Mala / Jap Counter:** Custom `MalaPainter` bead ring (108 or custom bead count), tap & swipe-up counting, Personal / Workspace / Campaign session context selector, pause/resume/reset/end controls, custom Jap definitions, `flutter_tts` per-bead voice guidance (language, voice, speed, volume, interval), and native Android haptics.
6. **Personal Dashboard & Goals:** `My` tab (Today / 7 Days / 30 Days / All), daily target editor, current & best streaks, time spent, achievements, full Jap History screen with repeat-Jap, and dedicated `GoalsScreen` (`/home/goals`).
7. **Workspace System:** Create Mandir / Sanstha / Trust / Ashram / Group / Family workspace with logo/cover/entrance image picker, full address & focus details, auto-generated 16-digit joining code, native Android Share sheet, and 16-digit code join flow (auto-entry, admin approval, or invite-only).
8. **Membership & Roles:** Member directory, role assignment (`Owner`, `Admin`, `Moderator`, `Member`), join request approve/reject, invitations, bulk entry (up to 100 identifiers), suspend/reactivate/remove.
9. **Group Campaigns & Workspace Dashboard (`Our` Tab):** Create/edit/publish/pause/cancel Jap campaigns, auto-count or manual entry contributions, approval queue, campaign leaderboard, and Workspace Admin overview (`/workspaces/:id/admin`).
10. **Community & Moderation:** Posts, pinned announcements, prayer requests, comments, reactions (`Like`, `Pray`, `Respect`), content reporting, workspace moderation queue, and community posting settings.
11. **Events:** Satsang, Aarti, Pooja, Katha, Festival, Yatra, Seva, Meeting, Online events; capacity + automatic waitlist promotion; family registration count; attendance check-in / no-show tracking; automatic local reminder notifications.
12. **Spiritual Library (Granthalaya):** Built-in sample mantras/chalisa/aarti/quotes + workspace-managed content, search & category filters, calm `ReadingViewScreen` (font scale, line spacing, night mode, scroll memory), bookmarking, native audio file picker (`ACTION_OPEN_DOCUMENT`) + `audioplayers` playback, and external video launcher.
13. **Notifications:** Local scheduled Daily Jap Reminder & Event Reminders (`flutter_local_notifications` + `timezone` + `BOOT_COMPLETED` receiver), quiet hours, category toggles, and notification inbox.
14. **World Dashboard (`World` Tab):** Fetches live aggregated `get_world_dashboard_stats()` RPC when online in HYBRID mode (with safe offline fallback).
15. **Profile & Advanced Settings:** Live Jap stats, joined workspaces list, dynamic achievements, Edit Profile (syncs to `public.profiles`), Change Password, Appearance, Language, Jap & Voice settings, Privacy toggles, JSON Data Export (via native Share), Cache clear, and Preferences reset.
16. **DigiMala Platform Super Admin (`/admin/platform`):** Strictly gated by server-side `profiles.platform_role = 'SUPER_ADMIN'` via `is_super_admin()` RLS & RPCs.
17. **Fingerprint Mala (Experimental):** Accessibility service (`FingerprintMalaAccessibilityService.kt`) for Android `FingerprintGestureController` swipe-down bead counting where exposed by device hardware/OEM.

---

## 3. Role-Wise Permissions

### 1. Guest (Unauthenticated Local Mode)
- Can use personal Mala counter, local Jap history, Goals, Library reading/audio, Appearance, Language, and Notification settings.
- Cannot join/manage cloud workspaces or edit cloud profile (prompted with Login Required).

### 2. Normal Signed-In User (`PlatformRole.user`)
- Full personal Jap tracking, history, and cross-device cloud sync for personal sessions and settings.
- Can create a new workspace (becoming its `Owner`) or join workspaces via 16-digit code / invitation.
- Cannot access Platform Super Admin or self-assign `SUPER_ADMIN` (blocked by PostgreSQL RLS `profiles_update_own_basic` and `SECURITY DEFINER` RPC checks).

### 3. Workspace Member (`WorkspaceRole.member`)
- View workspace dashboard, campaigns, events, community feed, and workspace library.
- Contribute Mala Jap sessions to workspace/campaigns; manually log contributions if allowed.
- Create community posts (subject to workspace `postApproval` setting), comment, react, report content, and register/cancel for events.
- Cannot change roles, approve members, moderate others' content, or edit workspace settings.

### 4. Moderator (`WorkspaceRole.moderator`)
- All Member capabilities, plus:
- Approve/reject pending posts, hide/remove posts and comments, review/resolve community reports (`ModerationScreen`), and view workspace reports.
- Cannot change member roles, suspend admins, delete workspace, or edit workspace settings.

### 5. Admin (`WorkspaceRole.admin`)
- All Moderator capabilities, plus:
- Approve/reject join requests, invite/bulk-add members, suspend/reactivate/remove Members & Moderators, assign roles up to `Admin` (cannot modify `Owner`).
- Create/manage/approve campaigns and contributions, create/manage events and mark attendance, and add/edit workspace library content.
- Access `WorkspaceAdminScreen` (`/workspaces/:id/admin`).

### 6. Workspace Owner (`WorkspaceRole.owner`)
- Full authority inside their workspace: all Admin capabilities plus regenerating 16-digit join codes, editing/archiving/deleting the workspace, managing workspace community/dashboard settings, and promoting/demoting `Admin`s.
- Scoped strictly to workspaces they own — no platform-wide access.

### 7. DigiMala Super Admin (`PlatformRole.superAdmin`)
- Assigned **only** server-side in PostgreSQL (`backend/supabase/bootstrap_super_admin.sql` or Supabase SQL Editor).
- Accesses `PlatformAdminScreen` (`/admin/platform`) backed by `SECURITY DEFINER` RPCs (`admin_platform_overview`, `admin_set_user_status`, `admin_set_workspace_status`, `admin_resolve_report`) and `is_super_admin()` RLS:
  - View platform-wide statistics (users, workspaces, suspended workspaces, open reports, global campaigns, total Jap)
  - Suspend / restore user accounts
  - Suspend / activate temples, sansthas, and workspaces
  - Review and resolve reported content globally (hide post/comment or dismiss)
  - Inspect server audit logs (`audit_logs`)

---

## 4. Database Architecture & Supabase Configuration

### Schema Files
- [schema.sql](file:///C:/Users/DELL/Desktop/DigiMala/backend/supabase/schema.sql): Core PostgreSQL tables (`profiles`, `user_settings`, `workspaces`, `workspace_members`, `workspace_join_requests`, `workspace_invitations`, `jap_definitions`, `jap_sessions`, `jap_campaigns`, `campaign_contributions`, `community_posts`, `community_comments`, `community_reactions`, `community_reports`, `workspace_events`, `event_registrations`, `spiritual_contents`, `saved_contents`, `media_assets`, `notifications`, `notification_preferences`, `sync_operations`, `audit_logs`) and starter RLS policies.
- [schema_rls_rpc_patch.sql](file:///C:/Users/DELL/Desktop/DigiMala/backend/supabase/schema_rls_rpc_patch.sql):
  - `handle_new_auth_user()` trigger for automatic `public.profiles` creation (always defaulting `platform_role` to `'USER'`).
  - `auth_email_for_mobile()` RPC for mobile-number login resolution.
  - Co-member profile visibility (`shares_workspace_with`), moderator permissions (`can_moderate_workspace`), and complete `INSERT`/`UPDATE` RLS policies.
  - Atomic workspace RPCs: `create_workspace_with_owner`, `lookup_workspace_by_code`, `join_workspace_by_code`, `decide_join_request`.
  - Aggregated `get_world_dashboard_stats()` RPC and `is_super_admin()`-gated admin RPCs.
- [bootstrap_super_admin.sql](file:///C:/Users/DELL/Desktop/DigiMala/backend/supabase/bootstrap_super_admin.sql): One-time server SQL to promote a real Supabase Auth user UUID to `SUPER_ADMIN`.

### Supabase Auth & Custom SMTP Setup (Email Confirmation & In-App OTP)
1. **PostgreSQL GRANTs + Super Admin:** Run the latest `backend/supabase/schema_rls_rpc_patch.sql` in **Supabase Dashboard → SQL Editor**. This grants `authenticated`/`anon` table/sequence/RPC permissions, backfills `public.profiles` for existing `auth.users`, and promotes `mr.yakshu.official@gmail.com` to `SUPER_ADMIN`.
2. **Custom SMTP (Removes Supabase 2–4 emails/hr limit):**
   - Open **Supabase Dashboard → Project Settings → Authentication → SMTP Settings → Enable Custom SMTP**.
   - Recommended free option 1 (**Gmail SMTP** with 2-Step Verification enabled and a **16-digit Google App Password** from `myaccount.google.com/apppasswords` — do **not** use normal Gmail password):
     - **Host:** `smtp.gmail.com` | **Port:** `465` | **Username / Sender email:** your Gmail (e.g. `yash0808080808@gmail.com`) | **Password:** 16-digit App Password | **Minimum interval:** `60` seconds.
   - Recommended option 2 (**Brevo / Resend Free SMTP**, ~300/day on Brevo or custom domain on Resend): gives better deliverability than personal Gmail if user volume grows.
3. **In-App Email OTP or Deep Link Callback (Avoid `localhost:3000`):**
   - DigiMala supports **all three** confirmation flows out of the box:
     1. **In-App OTP (`{{ .Token }}`):** Supports both Registration (`type: 'signup'`) and Forgot Password (`type: 'recovery'`), accepting 4–8 digits with a 60s resend cooldown. Set **OTP Length = `6`** in **Authentication → Sign In / Providers → Email → OTP Settings** and put `{{ .Token }}` in *Confirm signup* & *Reset Password* templates.
     2. **In-App Email Link (`digimala://auth-callback`):** Android `MainActivity` handles `digimala://auth-callback` deep links directly into DigiMala. Add `digimala://auth-callback` to **Authentication → URL Configuration → Site URL** (and `digimala://**` to **Redirect URLs**) if keeping link-based confirmation emails instead of OTP.
     3. **Direct Instant Signup (`Confirm email = OFF`):** Keeps registration instant (including mobile-only signups) while still using SMTP for Forgot Password recovery.

### Build-Time Client Configuration (`--dart-define`)
Flutter receives **only public client values** at build time:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `DIGIMALA_BACKEND_MODE=HYBRID`

**Security Rule:** Never embed `SUPABASE_SERVICE_ROLE_KEY`, `DATABASE_URL`, SMTP passwords, or JWT secrets in Flutter code or APKs.

---

## 5. Data Synchronization Architecture

- **Offline-First Storage:** All user actions write immediately to `SharedPreferences` (`LocalCollectionStore`), keeping UI and Mala counting instant.
- **Sync Queue (`SyncController`):** Mutations enqueue deduplicated items keyed by `(operationType, entityId)` into `digimala.sync.queue.v1`.
- **UUID Determinism (`uuid_util.dart`):** Client IDs (including legacy local IDs) map deterministically to PostgreSQL `uuid` primary keys, and `jap_sessions` uses `client_id` unique conflict handling (`on_conflict=client_id`) to prevent duplicate sync records.
- **Push & Pull (`SupabaseSyncService`):**
  - **Push:** Flushes pending items in dependency order (Workspaces → Memberships → Campaigns → Sessions → Contributions → Community/Events/Library → Settings).
  - **Pull:** Runs on login, app startup (when authenticated), and Home pull-to-refresh to bring remote changes from User A to User B and across devices.
- **Token Lifecycle:** `SupabaseHttpClient` reads JWTs from `FlutterSecureStorage` and automatically refreshes expired access tokens once on HTTP `401`.

---

## 6. APK Installation & Updating via Google Drive

1. Upload the built APK (`DigiMala_v1.0.0_HYBRID_debug-signed.apk`) to Google Drive and set link sharing to **Anyone with the link (Viewer)**.
2. On the Android phone, tap the link → **Download** → tap the downloaded `.apk` file.
3. If prompted, enable **Install unknown apps** for Google Drive / Chrome / Files.
4. **Updating later:** Keep the exact same `applicationId` (`app.digimala.mobile`) and increment `version:` in `pubspec.yaml` (e.g., `1.0.1+2`). As long as future APKs use the **same signing key** (same debug keystore during testing, or same production keystore once configured), installing a newer APK updates in place and preserves local user data.

---

## 7. Privacy & Security Overview

- **Server-Side Authorization:** Workspace memberships, join approvals, moderation, Super Admin status, and profile roles are enforced by PostgreSQL RLS policies and `SECURITY DEFINER` RPCs—never trusted from client flags.
- **Token Security:** Access and refresh tokens are stored in Android Keystore-backed `FlutterSecureStorage`.
- **Accessibility Privacy:** `FingerprintMalaAccessibilityService` declares `canRetrieveWindowContent="false"` and does not read screen text, notifications, or other apps.
- **APK Safety:** No `service_role` key, database password, or admin secret is bundled in the APK.

---

## 8. Working vs External Configuration Dependencies

### Verified & Working
- Flutter static analysis (`flutter analyze`: 0 issues) and automated tests (`flutter test`: 48/48 passing).
- NestJS backend build (`npm run build`) and Prisma schema validation (`prisma validate`).
- Live Supabase Auth, PostgreSQL `GRANT`s, RLS, `admin_platform_overview`, and `get_world_dashboard_stats` RPCs verified live (`yppcjtudjhnmwtvnqbfu.supabase.co`) with `mr.yakshu.official@gmail.com` confirmed as `SUPER_ADMIN`.
- Real-device install & launch on Vivo `V2205` (Android 14): Morphing Logo, adaptive launcher icon, live Supabase Email login (`mr.yakshu.official@gmail.com`), Profile live stats, `Platform Admin` live screen (`Overview`, `Supabase PostgreSQL + RLS Active`), Mala bead counting, 5 bottom tabs, Gujarati localization, Settings, and zero runtime crashes.

### Dependent on External Configuration
1. **Confirm Email Toggle & OTP Template Check:** Custom SMTP is configured via `yash0808080808@gmail.com`, and `mailer_autoconfirm` is currently `false` (users must verify their email link unless you turn **OFF** *Confirm email* in *Authentication → Providers → Email* for instant signup). Also verify `{{ .Token }}` is included in the *Reset Password* email template for 6-digit OTP recovery.
2. **Production Release Keystore:** `android/app/build.gradle.kts` currently signs `release` builds with the debug key. Configure `android/key.properties` + a permanent release `.jks` keystore before long-term public distribution or Play Store publishing.
3. **SMS OTP Provider & Object Storage:** Needed only if you later enable SMS phone OTP or cloud upload of workspace/library images & audio files (currently local device storage is used for picked images/audio).
4. **Fingerprint Mala Hardware Support:** On Vivo `V2205` (side power-button sensor), Android 13/14 blocks Accessibility for sideloaded APKs under *Restricted Settings* until manually allowed in *App Info → ⋮ → Allow restricted settings*. Actual swipe detection further depends on the device OEM HAL exposing `FingerprintGestureController.isGestureDetectionAvailable`.

---

## 9. Future Feature Suggestions

1. **Supabase Storage Integration:** Upload workspace logos, event banners, and shared audio tracks to Supabase Storage buckets instead of local-only file paths.
2. **Push Notifications (FCM + Edge Functions):** Real-time push alerts for join approvals, announcements, and campaign milestones.
3. **Live QR Scanner:** Camera-based QR scanning on `JoinWorkspaceScreen` using `mobile_scanner` to auto-fill 16-digit workspace codes.
4. **Biometric / PIN App Lock Gate:** Wire `local_auth` to the existing `App Lock` and `Biometric-ready` toggles in Settings.
5. **Global Official Granthalaya Catalog:** Seed curated public-domain Mantras, Aartis, and Chalisas into `public.spiritual_contents` (`is_official = true`).
