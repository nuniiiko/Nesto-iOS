// Nesto: yeni kullanıcı kaydı.
//
// Kayıt ekranı oturum açılmadan çalışır, bu yüzden JWT istenmez. Şifre kuralları uygulamadakiyle aynıdır
// ve burada yeniden denetlenir. Rol istemciden alınmaz: profil ve rol veritabanındaki tetikleyicide oluşur.
import { createClient } from "npm:@supabase/supabase-js@2";

const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

const text = (value: unknown, max: number) => typeof value === "string" ? value.trim().slice(0, max) : "";

function isStrong(password: string): boolean {
  return password.length >= 8 && password.length <= 72 && /\p{Lu}/u.test(password) && /\p{Ll}/u.test(password) &&
    /\d/.test(password) && /[^\p{L}\p{N}\s]/u.test(password) && !/\s/.test(password);
}

Deno.serve(async (request) => {
  if (request.method !== "POST") return reply(405, { message: "method_not_allowed" });
  let input: Record<string, unknown>;
  try {
    input = await request.json();
  } catch {
    return reply(400, { message: "invalid_form" });
  }
  const email = text(input.email, 254).toLowerCase();
  const password = typeof input.password === "string" ? input.password : "";
  const firstName = text(input.first_name, 60);
  const lastName = text(input.last_name, 60);
  const privacyVersion = text(input.privacy_version, 20);
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email) || !isStrong(password) || !firstName || !lastName || !privacyVersion) {
    return reply(400, { message: "invalid_form" });
  }

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data, error } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { first_name: firstName, last_name: lastName, privacy_version: privacyVersion },
  });
  if (error) {
    if (error.code === "email_exists" || error.status === 422) return reply(409, { message: "email_in_use" });
    console.error("register failed", error.code, error.status);
    return reply(500, { message: "storage_failed" });
  }
  return reply(200, { id: data.user.id });
});
