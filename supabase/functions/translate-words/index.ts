import {
  type Card,
  modelInput,
  nextQuotaReset,
  readCards,
  readRequest,
  type TranslationRequest,
} from "./cards.ts";

const model = "@cf/google/gemma-4-26b-a4b-it";
const quotaUsed = 3036;
const attempts = 2;
const attemptTimeout = 40_000;

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

class QuotaUsed extends Error {}

function reply(status: number, body: unknown): Response {
  return Response.json(body, { status, headers: cors });
}

async function isSignedIn(request: Request): Promise<boolean> {
  const authorization = request.headers.get("Authorization");
  const apikey = request.headers.get("apikey");
  if (!authorization || !apikey) return false;
  const user = await fetch(`${Deno.env.get("SUPABASE_URL")}/auth/v1/user`, {
    headers: { Authorization: authorization, apikey },
  });
  await user.body?.cancel();
  return user.ok;
}

async function askModel(request: TranslationRequest): Promise<Card[]> {
  const account = Deno.env.get("CLOUDFLARE_ACCOUNT_ID");
  const response = await fetch(
    `https://api.cloudflare.com/client/v4/accounts/${account}/ai/run/${model}`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${Deno.env.get("CLOUDFLARE_API_TOKEN")}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(modelInput(request)),
      signal: AbortSignal.timeout(attemptTimeout),
    },
  );
  const body = await response.json();
  if (!response.ok) {
    const codes = (body.errors ?? []).map((error: { code: number }) =>
      error.code
    );
    if (codes.includes(quotaUsed)) throw new QuotaUsed();
    throw new Error(`Workers AI ${response.status}: ${codes.join(", ")}`);
  }
  return readCards(body.result?.choices?.[0]?.message?.content, request);
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: cors });
  }
  if (request.method !== "POST") return reply(405, { code: "method" });
  if (!await isSignedIn(request)) return reply(401, { code: "unauthorized" });
  const asked = readRequest(await request.json().catch(() => null));
  if (!asked) return reply(400, { code: "invalid_request" });
  for (let attempt = 1; attempt <= attempts; attempt++) {
    try {
      return reply(200, { cards: await askModel(asked) });
    } catch (error) {
      if (error instanceof QuotaUsed) {
        return reply(429, {
          code: "quota_used",
          retryAt: nextQuotaReset(new Date()),
        });
      }
      console.error(error instanceof Error ? error.message : "Unknown error");
    }
  }
  return reply(503, { code: "unavailable" });
});
