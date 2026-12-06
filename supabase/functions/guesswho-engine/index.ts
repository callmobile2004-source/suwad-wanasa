import { createClient } from "npm:@supabase/supabase-js@2.118.0";
import { deriveGuessWhoIntentKey } from "./intent.ts";

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const IDENTITY_PATTERN = /^[a-z0-9][a-z0-9:_-]{2,95}$/;
const MAX_BODY_CHARS = 4096;
const ALLOWED_ORIGINS = new Set([
  "https://callmobile2004-source.github.io",
  "https://suwad-wanasa.pages.dev",
  "http://localhost:5173",
  "http://127.0.0.1:5173",
]);

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Max-Age": "86400",
  "Cache-Control": "no-store",
  "Vary": "Origin",
};

function respond(body: Record<string, unknown>, status = 200): Response {
  return Response.json(body, { status, headers: CORS_HEADERS });
}

function responseError(message: string, status: number, code?: string): Response {
  return respond({ error: message, ...(code ? { code } : {}) }, status);
}

function readDefaultKey(value: string | undefined): string | null {
  if (!value) return null;
  try {
    const parsed: unknown = JSON.parse(value);
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      const key = (parsed as Record<string, unknown>).default;
      return typeof key === "string" && key.length > 0 ? key : null;
    }
  } catch {
    return null;
  }
  return null;
}

function randomIndex(length: number): number {
  if (!Number.isInteger(length) || length < 1) throw new Error("empty-pool");
  const limit = Math.floor(0x100000000 / length) * length;
  const sample = new Uint32Array(1);
  do {
    crypto.getRandomValues(sample);
  } while (sample[0] >= limit);
  return sample[0] % length;
}

function mapDatabaseError(code?: string): { status: number; message: string } {
  switch (code) {
    case "40001":
      return { status: 409, message: "تغيّرت حالة الغرفة؛ حدّث اللعبة وحاول مرة أخرى." };
    case "42501":
      return { status: 403, message: "ما عندك صلاحية لتنفيذ هذه الحركة." };
    case "22023":
      return { status: 400, message: "بيانات الحركة غير صالحة." };
    case "23505":
      return { status: 409, message: "تم إرسال هذه الحركة مسبقاً." };
    case "55000":
      return { status: 409, message: "حالة اللعبة لا تسمح بهذه الحركة حالياً." };
    default:
      return { status: 500, message: "تعذّر تنفيذ الحركة على محرك خمن من أنا. حاول مرة أخرى." };
  }
}

function objectValue(value: unknown): Record<string, unknown> {
  return value !== null && typeof value === "object" && !Array.isArray(value)
    ? value as Record<string, unknown>
    : {};
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin");
  if (origin && !ALLOWED_ORIGINS.has(origin)) {
    return responseError("مصدر الطلب غير مسموح.", 403);
  }
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (req.method !== "POST") {
    return responseError("طريقة الطلب غير مدعومة.", 405);
  }

  const bearer = /^Bearer\s+(.+)$/i.exec(req.headers.get("authorization") ?? "");
  const accessToken = bearer?.[1]?.trim();
  if (!accessToken || accessToken.length > 8192) {
    return responseError("جلسة اللاعب غير موجودة. سجّل الدخول من جديد.", 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const publishableKey = readDefaultKey(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS")) ?? Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !publishableKey || !serviceRoleKey) {
    console.error("[guesswho-engine] required Supabase environment is unavailable");
    return responseError("إعداد محرك اللعبة غير مكتمل على الخادم.", 503);
  }

  const contentLength = Number(req.headers.get("content-length") ?? "0");
  if (Number.isFinite(contentLength) && contentLength > MAX_BODY_CHARS) {
    return responseError("حجم الطلب أكبر من المسموح.", 413);
  }

  let payload: Record<string, unknown>;
  try {
    const raw = await req.text();
    if (!raw || raw.length > MAX_BODY_CHARS) return responseError("حجم الطلب غير صالح.", 413);
    const parsed: unknown = JSON.parse(raw);
    if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) {
      return responseError("صيغة الطلب غير صالحة.", 400);
    }
    payload = parsed as Record<string, unknown>;
  } catch {
    return responseError("تعذّر قراءة بيانات الطلب.", 400);
  }

  // Verify the player's real Supabase session. Never accept a user id from the body.
  const userClient = createClient(supabaseUrl, publishableKey, {
    auth: { autoRefreshToken: false, persistSession: false, detectSessionInUrl: false },
  });
  const { data: authData, error: authError } = await userClient.auth.getUser(accessToken);
  if (authError || !authData.user || !UUID_PATTERN.test(authData.user.id)) {
    return responseError("جلسة اللاعب غير صالحة أو انتهت. سجّل الدخول من جديد.", 401);
  }
  const actorId = authData.user.id;

  // Admin credentials remain inside this server function and are never returned.
  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false, detectSessionInUrl: false },
  });

  const action = typeof payload.action === "string" ? payload.action : "";
  if (action === "catalog") {
    const category = typeof payload.category === "string" && payload.category.trim()
      ? payload.category.trim()
      : null;
    let query = admin.from("guesswho_identity_catalog")
      .select("identity_id,category,display_name,aliases")
      .eq("is_active", true)
      .order("category", { ascending: true })
      .order("display_name", { ascending: true });
    if (category) query = query.eq("category", category);
    const { data, error } = await query;
    if (error) {
      console.error("[guesswho-engine] catalog read failed", { code: error.code ?? "unknown" });
      return responseError("تعذّر تحميل فئات الشخصيات.", 500);
    }
    const identities = data ?? [];
    const categories = [...new Set(identities.map((item) => item.category))];
    return respond({ categories, identities }, 200);
  }

  if (!["snapshot", "start", "ask", "answer", "guess"].includes(action)) {
    return responseError("الأمر المطلوب غير معروف.", 400);
  }

  const roomId = payload.roomId;
  const expectedUpdatedAt = payload.expectedUpdatedAt;
  if (typeof roomId !== "string" || !UUID_PATTERN.test(roomId)) {
    return responseError("معرّف الغرفة غير صالح.", 400);
  }
  if (action !== "snapshot" &&
      (typeof expectedUpdatedAt !== "string" || !Number.isFinite(Date.parse(expectedUpdatedAt)))) {
    return responseError("إصدار حالة الغرفة غير صالح.", 400);
  }

  if (action === "snapshot") {
    const { data, error } = await admin.rpc("guesswho_get_snapshot", {
      p_room_id: roomId,
      p_actor_id: actorId,
    });
    if (error) {
      const mapped = mapDatabaseError(error.code);
      console.error("[guesswho-engine] snapshot rejected", { code: error.code ?? "unknown" });
      return responseError(mapped.message, mapped.status, error.code);
    }
    const snapshot = objectValue(data);
    if (!objectValue(snapshot.room).id) {
      return responseError("تعذّر استرجاع لقطة خمن من أنا.", 502);
    }
    return respond({
      room: snapshot.room,
      privateState: snapshot.privateState ?? {},
    }, 200);
  }

  if (action === "start") {
    const { data: room, error: roomError } = await admin.from("game_rooms")
      .select("id,room_code,game_key,host_id,max_players,status,updated_at,engine_version,game_state")
      .eq("id", roomId)
      .single();
    if (roomError || !room) return responseError("الغرفة غير موجودة أو لا يمكن قراءتها.", 404);
    if (room.game_key !== "who") return responseError("هذه الغرفة ليست للعبة خمن من أنا.", 409);
    if (room.host_id !== actorId) return responseError("بدء الجولة من صلاحية المضيف فقط.", 403);
    if (room.updated_at !== expectedUpdatedAt) {
      return responseError("تغيّرت حالة الغرفة؛ حدّث اللعبة وحاول مرة أخرى.", 409, "40001");
    }

    const { data: players, error: playersError } = await admin.from("game_room_players")
      .select("user_id,seat")
      .eq("room_id", roomId)
      .order("seat", { ascending: true });
    if (playersError || !players) return responseError("تعذّر قراءة لاعبي الغرفة.", 502);
    if (players.length !== 2) {
      return responseError("اللعب الجماعي الجديد يحتاج لاعبين اثنين بالضبط.", 409, "55000");
    }

    const { data: identities, error: identitiesError } = await admin.from("guesswho_identity_catalog")
      .select("identity_id,category,display_name,aliases")
      .eq("is_active", true)
      .order("identity_id", { ascending: true });
    if (identitiesError || !identities) {
      return responseError("تعذّر تحميل فهرس الشخصيات.", 500);
    }

    const requestedCategory = typeof payload.category === "string" && payload.category.trim()
      ? payload.category.trim()
      : null;
    const grouped = new Map<string, typeof identities>();
    for (const identity of identities) {
      if (!grouped.has(identity.category)) grouped.set(identity.category, []);
      grouped.get(identity.category)!.push(identity);
    }
    const eligibleCategories = [...grouped.entries()]
      .filter(([, entries]) => entries.length >= 2)
      .map(([name]) => name);
    const selectedCategory = requestedCategory ??
      (eligibleCategories.length ? eligibleCategories[randomIndex(eligibleCategories.length)] : null);
    if (!selectedCategory) {
      return responseError("لا توجد فئة تحتوي على شخصيتين متاحتين.", 503);
    }
    const candidates = grouped.get(selectedCategory) ?? [];
    if (candidates.length < 2) {
      return responseError("الفئة المختارة تحتاج شخصيتين متاحتين على الأقل.", 400);
    }

    const firstIndex = randomIndex(candidates.length);
    let secondIndex = randomIndex(candidates.length - 1);
    if (secondIndex >= firstIndex) secondIndex += 1;
    const selected = [candidates[firstIndex], candidates[secondIndex]];

    const assignments = players.map((player, index) => ({
      user_id: player.user_id,
      identity_id: selected[index].identity_id,
    }));
    const { error: startError } = await admin.rpc("guesswho_start_round", {
      p_room_id: roomId,
      p_actor_id: actorId,
      p_expected_updated_at: expectedUpdatedAt,
      p_category: selectedCategory,
      p_assignments: assignments,
    });
    if (startError) {
      const mapped = mapDatabaseError(startError.code);
      console.error("[guesswho-engine] start rejected", { code: startError.code ?? "unknown" });
      return responseError(mapped.message, mapped.status, startError.code);
    }

    const { data: snapshotData, error: snapshotError } = await admin.rpc("guesswho_get_snapshot", {
      p_room_id: roomId,
      p_actor_id: actorId,
    });
    if (snapshotError) {
      console.error("[guesswho-engine] start snapshot failed", { code: snapshotError.code ?? "unknown" });
      return responseError("بدأت الجولة؛ حدّث الغرفة لاسترجاع بطاقتك السرية.", 502);
    }
    const snapshot = objectValue(snapshotData);
    return respond({ room: snapshot.room, privateState: snapshot.privateState ?? {} }, 200);
  }

  let rpcPayload: Record<string, unknown> = {};
  if (action === "ask") {
    const question = typeof payload.question === "string" ? payload.question.trim() : "";
    if (question.length < 5 || question.length > 180) {
      return responseError("اكتب سؤالاً بين ٥ و١٨٠ حرفاً.", 400);
    }
    const intentKey = await deriveGuessWhoIntentKey(question);
    rpcPayload = { question, intent_key: intentKey };
  } else if (action === "answer") {
    const answer = payload.answer;
    if (answer !== "yes" && answer !== "no" && answer !== "unknown") {
      return responseError("اختر نعم أو لا أو غير متأكد.", 400);
    }
    rpcPayload = { answer };
  } else if (action === "guess") {
    const identityId = typeof payload.identityId === "string" ? payload.identityId : "";
    if (!IDENTITY_PATTERN.test(identityId)) {
      return responseError("اختيار الشخصية غير صالح.", 400);
    }
    rpcPayload = { identity_id: identityId };
  }

  const { data, error } = await admin.rpc("guesswho_apply_action", {
    p_room_id: roomId,
    p_actor_id: actorId,
    p_action: action,
    p_payload: rpcPayload,
    p_expected_updated_at: expectedUpdatedAt,
  });
  if (error) {
    const mapped = mapDatabaseError(error.code);
    console.error("[guesswho-engine] action rejected", { action, code: error.code ?? "unknown" });
    return responseError(mapped.message, mapped.status, error.code);
  }

  const mutation = objectValue(data);
  const { data: snapshotData, error: snapshotError } = await admin.rpc("guesswho_get_snapshot", {
    p_room_id: roomId,
    p_actor_id: actorId,
  });
  if (snapshotError) {
    console.error("[guesswho-engine] post-action snapshot failed", { code: snapshotError.code ?? "unknown" });
    return responseError("تم تسجيل الحركة؛ حدّث الغرفة لاسترجاع حالتها.", 502);
  }

  const snapshot = objectValue(snapshotData);
  return respond({
    room: snapshot.room,
    privateState: snapshot.privateState ?? {},
    duplicate: mutation.duplicate === true,
    correct: mutation.correct === true,
    message: typeof mutation.message === "string" ? mutation.message : null,
  }, 200);
});
