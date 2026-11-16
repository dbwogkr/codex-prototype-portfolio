-- CreateTable
CREATE TABLE "User" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "email" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "passwordHash" TEXT NOT NULL,
    "demo" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- CreateTable
CREATE TABLE "LoginSession" (
    "tokenHash" TEXT NOT NULL PRIMARY KEY,
    "userId" TEXT NOT NULL,
    "expiresAt" DATETIME NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "LoginSession_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Agent" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "userId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "role" TEXT NOT NULL,
    "strategy" TEXT NOT NULL DEFAULT 'BALANCED',
    "defaultBudget" INTEGER NOT NULL DEFAULT 650000,
    "openingPercent" INTEGER NOT NULL DEFAULT 85,
    "region" TEXT NOT NULL DEFAULT '서울 성동구',
    "maxTurns" INTEGER NOT NULL DEFAULT 12,
    CONSTRAINT "Agent_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Listing" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "sellerId" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "category" TEXT NOT NULL,
    "image" TEXT NOT NULL DEFAULT '',
    "condition" TEXT NOT NULL,
    "battery" INTEGER,
    "askingPrice" INTEGER NOT NULL,
    "minimumPrice" INTEGER NOT NULL,
    "negotiable" BOOLEAN NOT NULL DEFAULT true,
    "region" TEXT NOT NULL,
    "shipping" BOOLEAN NOT NULL DEFAULT true,
    "shippingCost" INTEGER NOT NULL DEFAULT 3000,
    "strategy" TEXT NOT NULL DEFAULT 'BALANCED',
    "platforms" TEXT NOT NULL DEFAULT 'INTERNAL',
    "status" TEXT NOT NULL DEFAULT 'AVAILABLE',
    "demo" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,
    CONSTRAINT "Listing_sellerId_fkey" FOREIGN KEY ("sellerId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "BuyerRequest" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "buyerId" TEXT NOT NULL,
    "prompt" TEXT NOT NULL,
    "keywords" TEXT NOT NULL,
    "maxBudget" INTEGER NOT NULL,
    "openingPercent" INTEGER NOT NULL,
    "minBattery" INTEGER NOT NULL DEFAULT 0,
    "minCondition" TEXT NOT NULL DEFAULT 'ANY',
    "region" TEXT NOT NULL DEFAULT '',
    "delivery" TEXT NOT NULL DEFAULT 'ANY',
    "strategy" TEXT NOT NULL DEFAULT 'BALANCED',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "BuyerRequest_buyerId_fkey" FOREIGN KEY ("buyerId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "MatchCandidate" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "requestId" TEXT NOT NULL,
    "listingId" TEXT NOT NULL,
    "score" INTEGER NOT NULL,
    "reason" TEXT NOT NULL,
    CONSTRAINT "MatchCandidate_requestId_fkey" FOREIGN KEY ("requestId") REFERENCES "BuyerRequest" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "MatchCandidate_listingId_fkey" FOREIGN KEY ("listingId") REFERENCES "Listing" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "NegotiationSession" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "requestId" TEXT NOT NULL,
    "listingId" TEXT NOT NULL,
    "buyerId" TEXT NOT NULL,
    "sellerId" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'NEGOTIATING',
    "turnCount" INTEGER NOT NULL DEFAULT 0,
    "maxTurns" INTEGER NOT NULL DEFAULT 12,
    "apiCalls" INTEGER NOT NULL DEFAULT 0,
    "maxApiCalls" INTEGER NOT NULL DEFAULT 0,
    "agreedPrice" INTEGER,
    "originalPrice" INTEGER NOT NULL,
    "shippingCost" INTEGER NOT NULL,
    "delivery" TEXT NOT NULL,
    "region" TEXT NOT NULL,
    "termsVersion" INTEGER NOT NULL DEFAULT 1,
    "termsHash" TEXT NOT NULL DEFAULT '',
    "reason" TEXT NOT NULL DEFAULT '',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,
    CONSTRAINT "NegotiationSession_requestId_fkey" FOREIGN KEY ("requestId") REFERENCES "BuyerRequest" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "NegotiationSession_listingId_fkey" FOREIGN KEY ("listingId") REFERENCES "Listing" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "NegotiationAgentState" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "sessionId" TEXT NOT NULL,
    "agentId" TEXT NOT NULL,
    "role" TEXT NOT NULL,
    "limitAmount" INTEGER NOT NULL,
    "openingAmount" INTEGER NOT NULL,
    "strategy" TEXT NOT NULL,
    "negotiable" BOOLEAN NOT NULL DEFAULT true,
    "lastOffer" INTEGER,
    "decisionCount" INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT "NegotiationAgentState_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "NegotiationSession" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "NegotiationAgentState_agentId_fkey" FOREIGN KEY ("agentId") REFERENCES "Agent" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Offer" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "sessionId" TEXT NOT NULL,
    "sequence" INTEGER NOT NULL,
    "fromAgentId" TEXT NOT NULL,
    "toAgentId" TEXT NOT NULL,
    "role" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "price" INTEGER NOT NULL,
    "text" TEXT NOT NULL,
    "protocol" TEXT NOT NULL DEFAULT 'agent-market/1.0',
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "Offer_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "NegotiationSession" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Approval" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "sessionId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "version" INTEGER NOT NULL,
    "termsHash" TEXT NOT NULL,
    "decision" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "Approval_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "NegotiationSession" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Approval_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Transaction" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "sessionId" TEXT NOT NULL,
    "listingId" TEXT NOT NULL,
    "activeListingId" TEXT,
    "buyerId" TEXT NOT NULL,
    "sellerId" TEXT NOT NULL,
    "price" INTEGER NOT NULL,
    "shippingCost" INTEGER NOT NULL,
    "delivery" TEXT NOT NULL,
    "region" TEXT NOT NULL,
    "termsHash" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'CONFIRMED',
    "buyerPaid" BOOLEAN NOT NULL DEFAULT false,
    "sellerPaid" BOOLEAN NOT NULL DEFAULT false,
    "sellerHanded" BOOLEAN NOT NULL DEFAULT false,
    "buyerReceived" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "completedAt" DATETIME,
    CONSTRAINT "Transaction_sessionId_fkey" FOREIGN KEY ("sessionId") REFERENCES "NegotiationSession" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Transaction_listingId_fkey" FOREIGN KEY ("listingId") REFERENCES "Listing" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "AuditLog" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "userId" TEXT NOT NULL,
    "action" TEXT NOT NULL,
    "entityId" TEXT NOT NULL,
    "detail" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "AuditLog_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateIndex
CREATE UNIQUE INDEX "User_email_key" ON "User"("email");

-- CreateIndex
CREATE INDEX "LoginSession_expiresAt_idx" ON "LoginSession"("expiresAt");

-- CreateIndex
CREATE UNIQUE INDEX "Agent_userId_role_key" ON "Agent"("userId", "role");

-- CreateIndex
CREATE INDEX "Listing_status_createdAt_idx" ON "Listing"("status", "createdAt");

-- CreateIndex
CREATE INDEX "BuyerRequest_buyerId_createdAt_idx" ON "BuyerRequest"("buyerId", "createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "MatchCandidate_requestId_listingId_key" ON "MatchCandidate"("requestId", "listingId");

-- CreateIndex
CREATE INDEX "NegotiationSession_buyerId_status_idx" ON "NegotiationSession"("buyerId", "status");

-- CreateIndex
CREATE INDEX "NegotiationSession_sellerId_status_idx" ON "NegotiationSession"("sellerId", "status");

-- CreateIndex
CREATE UNIQUE INDEX "NegotiationSession_requestId_listingId_key" ON "NegotiationSession"("requestId", "listingId");

-- CreateIndex
CREATE UNIQUE INDEX "NegotiationAgentState_sessionId_role_key" ON "NegotiationAgentState"("sessionId", "role");

-- CreateIndex
CREATE UNIQUE INDEX "Offer_sessionId_sequence_key" ON "Offer"("sessionId", "sequence");

-- CreateIndex
CREATE UNIQUE INDEX "Approval_sessionId_userId_version_key" ON "Approval"("sessionId", "userId", "version");

-- CreateIndex
CREATE UNIQUE INDEX "Transaction_sessionId_key" ON "Transaction"("sessionId");

-- CreateIndex
CREATE UNIQUE INDEX "Transaction_activeListingId_key" ON "Transaction"("activeListingId");

-- CreateIndex
CREATE INDEX "Transaction_buyerId_idx" ON "Transaction"("buyerId");

-- CreateIndex
CREATE INDEX "Transaction_sellerId_idx" ON "Transaction"("sellerId");

-- CreateIndex
CREATE INDEX "AuditLog_userId_createdAt_idx" ON "AuditLog"("userId", "createdAt");
