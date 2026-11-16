import { and, eq, desc } from 'drizzle-orm';
import { getDb } from '@/db';
import { posts, bookmarks } from '@/db/schema';
import { getChatGPTUser } from '@/app/chatgpt-auth';
import { benefitSchema, normalizeUrl } from '@/app/lib/benefits';
export const dynamic = 'force-dynamic';
const response = (body: unknown, status = 200) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
export async function GET() {
  const user = await getChatGPTUser();
  if (!user) return response({ error: '로그인 후 이용해 주세요.' }, 401);
  try {
    const db = getDb();
    const [items, saved] = await Promise.all([
      db.select().from(posts).where(eq(posts.ownerId, user.userId)).orderBy(desc(posts.createdAt)),
      db.select({ id: bookmarks.postId }).from(bookmarks).where(eq(bookmarks.ownerId, user.userId)),
    ]);
    return response({ items: items.map(({ ownerId: _owner, urlKey: _key, ...item }) => item), saved: saved.map(s => s.id) });
  } catch { return response({ error: '혜택을 불러오지 못했습니다. 잠시 후 다시 시도해 주세요.' }, 500); }
}
export async function POST(request: Request) {
  const user = await getChatGPTUser();
  if (!user) return response({ error: '로그인 후 이용해 주세요.' }, 401);
  if (request.headers.get('sec-fetch-site') === 'cross-site') return response({ error: '허용되지 않은 요청입니다.' }, 403);
  if (!request.headers.get('content-type')?.startsWith('application/json')) return response({ error: 'JSON 형식으로 전송해 주세요.' }, 415);
  const raw = await request.text();
  if (raw.length > 20000) return response({ error: '입력 내용이 너무 깁니다.' }, 413);
  let body;
  try { body = JSON.parse(raw); } catch { return response({ error: '입력 형식을 확인해 주세요.' }, 400); }
  const action = body?.action;
  const id = typeof body?.id === 'string' && body.id.length <= 100 ? body.id : '';
  try {
    const db = getDb();
    if (action === 'bookmark') {
      if (!id || typeof body.saved !== 'boolean') return response({ error: '저장할 항목을 확인해 주세요.' }, 400);
      if (!/^demo-[1-9]$/.test(id)) {
        const existing = await db.select({ id: posts.id }).from(posts).where(and(eq(posts.id, id), eq(posts.ownerId, user.userId))).get();
        if (!existing) return response({ error: '항목을 찾을 수 없습니다.' }, 404);
      }
      if (body.saved) await db.insert(bookmarks).values({ ownerId: user.userId, postId: id }).onConflictDoNothing();
      else await db.delete(bookmarks).where(and(eq(bookmarks.ownerId, user.userId), eq(bookmarks.postId, id)));
      return response({ ok: true });
    }
    if (action === 'delete') {
      if (!id) return response({ error: '항목을 확인해 주세요.' }, 400);
      await db.batch([
        db.delete(posts).where(and(eq(posts.id, id), eq(posts.ownerId, user.userId))),
        db.delete(bookmarks).where(and(eq(bookmarks.postId, id), eq(bookmarks.ownerId, user.userId))),
      ]);
      return response({ ok: true });
    }
    if (!['create', 'update'].includes(action)) return response({ error: '지원하지 않는 요청입니다.' }, 400);
    const parsed = benefitSchema.safeParse(body.item);
    if (!parsed.success) return response({ error: parsed.error.issues[0]?.message || '입력 내용을 확인해 주세요.' }, 400);
    const values = { ...parsed.data, urlKey: parsed.data.url ? normalizeUrl(parsed.data.url) : null };
    if (values.url) {
      const existing = await db.select({ id: posts.id, url: posts.url }).from(posts).where(eq(posts.ownerId, user.userId));
      if (existing.some(p => (action !== 'update' || p.id !== id) && normalizeUrl(p.url) === values.urlKey)) return response({ error: '같은 링크의 혜택이 이미 등록되어 있습니다.' }, 409);
    }
    if (action === 'update') {
      if (!id) return response({ error: '항목을 확인해 주세요.' }, 400);
      const changed = await db.update(posts).set({ ...values, updatedAt: Date.now() }).where(and(eq(posts.id, id), eq(posts.ownerId, user.userId))).returning({ id: posts.id });
      if (!changed.length) return response({ error: '항목을 찾을 수 없습니다.' }, 404);
    } else {
      await db.insert(posts).values({ ...values, id: crypto.randomUUID(), ownerId: user.userId, createdAt: Date.now(), updatedAt: Date.now() });
    }
    return response({ ok: true });
  } catch (error) {
    if (String(error).includes('UNIQUE constraint')) return response({ error: '같은 링크의 혜택이 이미 등록되어 있습니다.' }, 409);
    return response({ error: '저장하지 못했습니다. 잠시 후 다시 시도해 주세요.' }, 500);
  }
}
