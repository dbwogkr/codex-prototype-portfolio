ALTER TABLE "Transaction" ADD COLUMN "activeRequestId" TEXT;
CREATE UNIQUE INDEX "Transaction_activeRequestId_key" ON "Transaction"("activeRequestId");
CREATE TABLE "RateLimit" ("key" TEXT NOT NULL PRIMARY KEY, "count" INTEGER NOT NULL, "expiresAt" DATETIME NOT NULL);
CREATE INDEX "RateLimit_expiresAt_idx" ON "RateLimit"("expiresAt");
CREATE INDEX "Listing_sellerId_createdAt_idx" ON "Listing"("sellerId", "createdAt");
CREATE INDEX "LoginSession_userId_idx" ON "LoginSession"("userId");
