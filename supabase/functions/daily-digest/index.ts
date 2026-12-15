import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import webpush from "npm:web-push@3.6.7";

// Public VAPID key. The private key is a Supabase Edge Function secret
// (VAPID_PRIVATE_KEY, base64url scalar) — never ship it to the client.
const VAPID_PUBLIC_KEY =
  "BIij6eq0bU5E9F5lYd7p7p0GPTdxMoJ2kQmaHhTlooV7j3AoK9DfEaRUr039F2hBD83jhLi31laZRgCdrjWbMe4";
const VAPID_SUBJECT = "mailto:admin@sada.app";
const FCM_CHANNEL = "sada-notifications";
const MAX_PUSH_ATTEMPTS = 5;
const DRAIN_BATCH = 100;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers":
    "Content-Type, Authorization, X-Client-Info, Apikey, X-Sada-Cron-Secret",
};

const DEFAULT_TYPES = [
  "tip", "reminder", "streak_lost", "mission_assigned", "mission_completed",
  "achievement", "new_episode", "app_update", "admin",
];

type WebSubscription = {
  endpoint: string;
  keys: { p256dh: string; auth: string };
};

type Delivery = {
  success: boolean;
  reason?: string;
  notificationId?: string;
  pushSubscription?: WebSubscription | null;
  pushPlatform?: string | null;
  deviceToken?: string | null;
};

// delivered: reached at least one device right now.
// fatal: no point retrying (expired token, opted out, missing credentials).
type PushResult = {
  delivered: boolean;
  fatal: boolean;
  reason?: string;
};

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function zonedParts(date: Date, timeZone: string) {
  const safeZone = timeZone || "UTC";
  try {
    const parts = Object.fromEntries(
      new Intl.DateTimeFormat("en-GB", {
        timeZone: safeZone,
        year: "numeric", month: "2-digit", day: "2-digit",
        hour: "2-digit", minute: "2-digit", hour12: false,
      })
        .formatToParts(date)
        .map((p) => [p.type, p.value]),
    );
    const localDate = `${parts.year}-${parts.month}-${parts.day}`;
    const minutes = ((Number(parts.hour) % 24) * 60) + Number(parts.minute);
    return { localDate, minutes };
  } catch {
    return {
      localDate: date.toISOString().split("T")[0],
      minutes: date.getUTCHours() * 60 + date.getUTCMinutes(),
    };
  }
}

function previousLocalDate(localDate: string): string {
  const ms = Date.parse(`${localDate}T00:00:00Z`);
  if (!Number.isFinite(ms)) return localDate;
  return new Date(ms - 86400000).toISOString().split("T")[0];
}

function reminderMinutes(value: string | null | undefined): number {
  const match = /^(\d{1,2}):(\d{2})$/.exec(value || "");
  if (!match) return 8 * 60;
  const hours = Math.min(23, Number(match[1]));
  const minutes = Math.min(59, Number(match[2]));
  return hours * 60 + minutes;
}

function isEnabled(setting: { types_enabled?: string[] | null }, type: string): boolean {
  const types: string[] = Array.isArray(setting.types_enabled)
    ? setting.types_enabled
    : DEFAULT_TYPES;
  return types.includes(type);
}

function isSmartReminderPaused(
  setting: { paused_until?: string | null; snooze_until?: string | null },
  now: Date,
): boolean {
  return [setting.paused_until, setting.snooze_until].some((value) => {
    if (!value) return false;
    const deadline = Date.parse(value);
    return Number.isFinite(deadline) && deadline > now.getTime();
  });
}

function isSmartReminderDue(
  setting: {
    reminder_time?: string | null;
    flexible_reminders?: boolean | null;
    flexible_window_minutes?: number | null;
  },
  localMinutes: number,
  now: Date,
): boolean {
  if (isSmartReminderPaused(setting as { paused_until?: string | null; snooze_until?: string | null }, now)) {
    return false;
  }
  const base = reminderMinutes(setting.reminder_time);
  if (setting.flexible_reminders === false) {
    return localMinutes >= base && localMinutes < base + 15;
  }
  const window = Math.min(
    240,
    Math.max(15, Number(setting.flexible_window_minutes) || 60),
  );
  return localMinutes >= base && localMinutes <= base + window;
}

// Arabic plural shapes keep factual counts natural: 1 مهمة، مهمتان، 3 مهام، 11 مهمة.
function arabicCount(count: number, single: string, dual: string, plural: string): string {
  const n = Math.max(0, Math.floor(count));
  if (n === 1) return `1 ${single}`;
  if (n === 2) return `2 ${dual}`;
  if (n >= 3 && n <= 10) return `${n} ${plural}`;
  return `${n} ${single}`;
}

const TIP_TITLES: Record<string, string> = {
  verse: 'آية للتفكّر اليوم',
  hadith: 'حديث اليوم',
  quote: 'اقتباس اليوم',
  fact: 'معلومة علمية اليوم',
  advice: 'نصيحة اليوم',
};

function tipCopy(tip: { type?: string | null; text_ar?: string | null; author_or_source?: string | null }) {
  const title = TIP_TITLES[tip.type || 'advice'] || TIP_TITLES.advice;
  const text = (tip.text_ar || '').trim();
  const source = (tip.author_or_source || '').trim();
  const attribution = !source ? "" : tip.type === "fact" ? ` — المصدر: ${source}` : ` — ${source}`;
  return {
    title,
    body: `${text}${attribution}`,
    link: '/', // The daily tip card lives on the home screen.
  };
}

function reminderCopy(count: number) {
  return {
    title: 'تذكير: مهامك اليومية',
    body: `لديك ${arabicCount(count, 'مهمة غير مكتملة', 'مهمتان غير مكتملتان', 'مهام غير مكتملة')} اليوم. ابدأ من صفحة المهام لتحافظ على سلسلتك.`,
    link: '/missions',
  };
}

function streakCopy(gapDays: number, lastDay: string) {
  return {
    title: 'تذكير لطيف للعودة',
    body: `آخر إنجاز لك كان في ${lastDay}. مضى ${arabicCount(gapDays, 'يوم', 'يومان', 'أيام')} من غير نشاط؛ ابدأ بخطوة صغيرة متى تجهز، من غير ضغط على السلسلة.`,
    link: '/missions',
  };
}

function base64UrlEncode(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToBytes(pem: string): Uint8Array {
  const base64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s/g, "");
  const binary = atob(base64);
  return Uint8Array.from(binary, (char) => char.charCodeAt(0));
}

function parseServiceAccount(): ServiceAccount | null {
  const raw = Deno.env.get("FCM_SERVICE_ACCOUNT");
  if (!raw) return null;
  try {
    const account = JSON.parse(raw) as ServiceAccount;
    return account.project_id && account.client_email && account.private_key
      ? account
      : null;
  } catch {
    try {
      const account = JSON.parse(atob(raw)) as ServiceAccount;
      return account.project_id && account.client_email && account.private_key
        ? account
        : null;
    } catch {
      console.error("FCM_SERVICE_ACCOUNT is not valid JSON");
      return null;
    }
  }
}

let cachedToken: { value: string; expiresAt: number } | null = null;

async function getFcmAccessToken(account: ServiceAccount): Promise<string> {
  if (cachedToken && cachedToken.expiresAt > Date.now() + 60_000) {
    return cachedToken.value;
  }

  const issuedAt = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(new TextEncoder().encode(JSON.stringify({
    alg: "RS256",
    typ: "JWT",
  })));
  const payload = base64UrlEncode(new TextEncoder().encode(JSON.stringify({
    iss: account.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: issuedAt,
    exp: issuedAt + 3600,
  })));
  const unsigned = `${header}.${payload}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToBytes(account.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  const assertion = `${unsigned}.${base64UrlEncode(new Uint8Array(signature))}`;

  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!response.ok) {
    throw new Error(`FCM token request failed: ${response.status}`);
  }
  const data = await response.json();
  cachedToken = {
    value: data.access_token,
    // Google returns seconds; Date.now() is milliseconds.
    expiresAt: Date.now() + Number(data.expires_in || 3600) * 1000,
  };
  return cachedToken.value;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 200, headers: corsHeaders });
  }
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    const vapidPrivateKey = Deno.env.get("VAPID_PRIVATE_KEY");
    if (vapidPrivateKey) {
      webpush.setVapidDetails(VAPID_SUBJECT, VAPID_PUBLIC_KEY, vapidPrivateKey);
    }
    const serviceAccount = parseServiceAccount();

    const mark = async (
      notificationId: string | undefined, result: PushResult,
    ): Promise<void> => {
      if (!notificationId) return;
      const { error } = await supabase.rpc("mark_notification_push_result", {
        p_id: notificationId,
        p_delivered: result.delivered,
        p_error: result.reason || null,
        p_permanent: result.fatal,
      });
      if (error) console.error("mark_notification_push_result failed", error.message);
    };

    const enqueue = async (
      userId: string, type: string, title: string, body: string,
      link: string | null, day: string,
    ): Promise<Delivery> => {
      const { data, error } = await supabase.rpc("enqueue_notification", {
        p_user_id: userId,
        p_type: type,
        p_title: title,
        p_body: body,
        p_link: link,
        p_day: day,
      });
      if (error) {
        console.error("enqueue_notification failed", error.message);
        return { success: false, reason: error.message };
      }
      return (data as Delivery) || { success: false, reason: "no result" };
    };

    const deliverWebPush = async (
      subscription: WebSubscription, title: string, body: string,
      link: string | null, userId: string, type: string,
    ): Promise<PushResult> => {
      if (!vapidPrivateKey) {
        return { delivered: false, fatal: false, reason: "vapid-private-key-missing" };
      }
      try {
        await webpush.sendNotification(
          subscription,
          JSON.stringify({
            title,
            body,
            url: link || "/notifications",
            icon: "/icon-192.png",
            badge: "/icon-192.png",
            tag: `sada-${type}`,
            type,
          }),
          { TTL: 60 * 60 * 24, Urgency: "high" },
        );
        return { delivered: true, fatal: false };
      } catch (err) {
        const status = (err as { statusCode?: number })?.statusCode;
        if (status === 404 || status === 410) {
          await supabase.from("notification_settings").update({
            push_enabled: false, push_subscription: null, updated_at: new Date().toISOString(),
          }).eq("user_id", userId);
          return { delivered: false, fatal: true, reason: `web-push-expired-${status}` };
        }
        console.error("Web Push failed", status || String(err));
        return { delivered: false, fatal: false, reason: `web-push-${status || "error"}` };
      }
    };

    const deliverFcmPush = async (
      deviceToken: string | null | undefined, title: string, body: string,
      link: string | null, userId: string, type: string,
    ): Promise<PushResult> => {
      if (!deviceToken || !serviceAccount) {
        return { delivered: false, fatal: false, reason: "fcm-not-configured" };
      }
      try {
        const accessToken = await getFcmAccessToken(serviceAccount);
        const response = await fetch(
          `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`,
          {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              Authorization: `Bearer ${accessToken}`,
            },
            body: JSON.stringify({
              message: {
                token: deviceToken,
                notification: { title, body },
                data: {
                  url: link || "/notifications",
                  title,
                  body,
                  type,
                  tag: `sada-${type}`,
                },
                android: {
                  ttl: "86400s",
                  notification: {
                    channelId: FCM_CHANNEL,
                    notificationPriority: "PRIORITY_HIGH",
                    visibility: "PUBLIC",
                  },
                },
              },
            }),
          },
        );
        if (response.ok) return { delivered: true, fatal: false };
        const detail = await response.text();
        console.error("FCM send failed", response.status, detail.slice(0, 300));
        if ([400, 401, 403, 404].includes(response.status)) {
          cachedToken = null;
          await supabase.from("notification_settings").update({
            device_token: null, updated_at: new Date().toISOString(),
          }).eq("user_id", userId);
          return { delivered: false, fatal: true, reason: `fcm-invalid-${response.status}` };
        }
        return { delivered: false, fatal: false, reason: `fcm-${response.status}` };
      } catch (err) {
        console.error("FCM send error", String(err));
        return { delivered: false, fatal: false, reason: "fcm-error" };
      }
    };

    const sendPush = async (
      delivery: Delivery, title: string, body: string, link: string | null,
      userId: string, type: string,
    ): Promise<PushResult> => {
      const attempts: Promise<PushResult>[] = [];
      if (delivery.pushSubscription) {
        attempts.push(deliverWebPush(delivery.pushSubscription, title, body, link, userId, type));
      }
      if (delivery.deviceToken) {
        attempts.push(deliverFcmPush(delivery.deviceToken, title, body, link, userId, type));
      }
      if (attempts.length === 0) {
        return { delivered: false, fatal: true, reason: "no-device" };
      }
      const results = await Promise.all(attempts);
      return {
        delivered: results.some((r) => r.delivered),
        fatal: results.every((r) => r.fatal),
        reason: results.filter((r) => !r.delivered).map((r) => r.reason).join("; "),
      };
    };

    // Scheduled digest. verify_jwt = false in config.toml, so the shared
    // secret is the ONLY gate. Fail closed when it is not configured.
    const expectedSecret = Deno.env.get("CRON_SECRET");
    if (!expectedSecret) {
      console.error("CRON_SECRET is not configured — refusing scheduled digest");
      return json({ error: "CRON_SECRET not configured" }, 503);
    }
    if (req.headers.get("x-sada-cron-secret") !== expectedSecret) {
      return json({ error: "Unauthorized" }, 401);
    }

    const now = new Date();

    const { data: settings, error: settingsError } = await supabase
      .from("notification_settings")
      .select("*");
    if (settingsError) return json({ error: settingsError.message }, 500);
    if (!settings || settings.length === 0) return json({ sent: 0, message: "No settings found" });

    let sentCount = 0;
    let pushCount = 0;

    for (const setting of settings) {
      const local = zonedParts(now, setting.timezone);
      // The ledger in enqueue_notification makes this idempotent, so a late or
      // retried cron run still delivers instead of silently skipping the day.
      const atReminder = isSmartReminderDue(setting, local.minutes, now);

      // Daily tip — one per user per local day.
      if (atReminder && isEnabled(setting, "tip")) {
        const interestNames: Record<string, string> = {
          spiritual: "روحاني / ديني", science: "العلوم", culture: "ثقافة وأدب",
          health: "الصحة واللياقة", career: "المسيرة المهنية", finance: "المال والاستثمار",
          relationships: "العلاقات والأسرة", mental: "الصحة النفسية",
          leadership: "القيادة", technology: "التقنية",
        };
        const names = (setting.categories || []).map((c: string) => interestNames[c]).filter(Boolean);
        let tips: Array<{
          type?: string | null;
          text_ar?: string | null;
          author_or_source?: string | null;
        }> = [];
        if (names.length > 0) {
          const { data: cats } = await supabase.from("categories").select("id").in("name_ar", names);
          const catIds = (cats || []).map((c) => c.id);
          if (catIds.length) {
            const { data } = await supabase.from("tips").select("*").in("category_id", catIds);
            tips = data || [];
          }
        }
        if (!tips.length) {
          const { data } = await supabase.from("tips").select("*");
          tips = data || [];
        }
        if (tips.length) {
          const idx = local.localDate.split("-").reduce((a, p) => a + Number(p), 0) % tips.length;
          const tip = tips[idx];
          const { title, body, link } = tipCopy(tip);
          const result = await enqueue(setting.user_id, "tip", title, body, link, local.localDate);
          if (result.success) {
            sentCount++;
            const pushed = await sendPush(result, title, body, link, setting.user_id, "tip");
            await mark(result.notificationId, pushed);
            if (pushed.delivered) pushCount++;
          }
        }
      }

      // Pending mission reminder — one per user per local day.
      if (atReminder && isEnabled(setting, "reminder")) {
        const { data: pending } = await supabase
          .from("user_missions")
          .select("id")
          .eq("user_id", setting.user_id)
          .eq("assigned_date", local.localDate)
          .in("status", ["pending", "in_progress"]);
        if (pending && pending.length) {
          const { title, body, link } = reminderCopy(pending.length);
          const result = await enqueue(setting.user_id, "reminder", title, body, link, local.localDate);
          if (result.success) {
            sentCount++;
            const pushed = await sendPush(result, title, body, link, setting.user_id, "reminder");
            await mark(result.notificationId, pushed);
            if (pushed.delivered) pushCount++;
          }
        }
      }

      // Streak encouragement — one per user per local day.
      if (atReminder && isEnabled(setting, "streak_lost")) {
        const { data: recent } = await supabase
          .from("user_missions")
          .select("completed_at")
          .eq("user_id", setting.user_id)
          .eq("status", "completed")
          .order("completed_at", { ascending: false })
          .limit(1);
        const completedAt = recent?.[0]?.completed_at;
        const lastDay = completedAt ? zonedParts(new Date(completedAt), setting.timezone).localDate : null;
        const yesterday = previousLocalDate(local.localDate);
        if (lastDay && lastDay < yesterday) {
          const gapDays = Math.max(1, Math.round(
            (Date.parse(`${local.localDate}T00:00:00Z`) - Date.parse(`${lastDay}T00:00:00Z`)) / 86400000,
          ));
          const { title, body, link } = streakCopy(gapDays, lastDay);
          const result = await enqueue(setting.user_id, "streak_lost", title, body, link, local.localDate);
          if (result.success) {
            sentCount++;
            const pushed = await sendPush(result, title, body, link, setting.user_id, "streak_lost");
            await mark(result.notificationId, pushed);
            if (pushed.delivered) pushCount++;
          }
        }
      }
    }

    // Drain pending push deliveries (missions, achievements, admin, updates...).
    // Per-type switches apply here too: a user who turned a type off still sees
    // the in-app row, but it must not reach their device.
    const { data: pendingPush, error: pendingError } = await supabase
      .from("notifications")
      .select("id, user_id, type, title, body, link")
      .eq("push_sent", false)
      .lt("push_attempts", MAX_PUSH_ATTEMPTS)
      .order("created_at", { ascending: true })
      .limit(DRAIN_BATCH);
    const { data: allSettings, error: allSettingsError } = await supabase
      .from("notification_settings")
      .select("user_id, push_subscription, push_enabled, device_token, types_enabled");
    if (allSettingsError) console.error("Loading push settings failed", allSettingsError.message);
    const settingsByUser = new Map((allSettings || []).map((s) => [s.user_id, s]));

    if (!pendingError && pendingPush) {
      for (const item of pendingPush) {
        const subs = settingsByUser.get(item.user_id);
        const typeAllowed = isEnabled({ types_enabled: subs?.types_enabled }, item.type);
        if (!typeAllowed || !subs?.push_enabled || (!subs.push_subscription && !subs.device_token)) {
          await supabase.rpc("mark_notification_push_result", {
            p_id: item.id,
            p_delivered: false,
            p_error: !typeAllowed ? "disabled" : !subs?.push_enabled ? "push-disabled" : "no-device",
            p_permanent: true,
          });
          continue;
        }
        const pushed = await sendPush(
          {
            success: true,
            pushSubscription: subs.push_subscription as WebSubscription | null,
            deviceToken: subs.device_token,
          },
          item.title, item.body || "", item.link || "/notifications", item.user_id, item.type,
        );
        await mark(item.id, pushed);
        if (pushed.delivered) pushCount++;
      }
    } else if (pendingError) {
      console.error("Loading pending pushes failed", pendingError.message);
    }

    console.log("digest complete", { sent: sentCount, push: pushCount });
    return json({
      message: "Digest processed",
      sent: sentCount,
      push: pushCount,
      webPush: !!vapidPrivateKey,
      fcm: !!serviceAccount,
    });
  } catch (err) {
    console.error("digest failed", err);
    return json({ error: String(err) }, 500);
  }
});
