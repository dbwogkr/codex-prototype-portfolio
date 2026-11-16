import { PrismaClient, Prisma } from "@prisma/client";
process.env.DATABASE_URL ||= "file:./market.db";
const globalDb = globalThis as unknown as {
  marketDb?: PrismaClient;
  marketQueue?: Promise<unknown>;
};
export const db = (globalDb.marketDb ||= new PrismaClient());
// Serialize local SQLite writes; database CAS and unique constraints are the final guards.
export async function atomic<T>(
  fn: (tx: Prisma.TransactionClient) => Promise<T>,
): Promise<T> {
  const run = (globalDb.marketQueue || Promise.resolve())
    .catch(() => undefined)
    .then(async () => {
      for (let attempt = 0; ; attempt++) {
        try {
          return await db.$transaction(fn, { maxWait: 10000, timeout: 15000 });
        } catch (e) {
          const code =
            e instanceof Prisma.PrismaClientKnownRequestError ? e.code : "";
          if (!["P2034", "P1008", "P2028"].includes(code) || attempt >= 3)
            throw e;
          await new Promise((r) => setTimeout(r, 40 * (attempt + 1)));
        }
      }
    });
  globalDb.marketQueue = run;
  return run;
}
