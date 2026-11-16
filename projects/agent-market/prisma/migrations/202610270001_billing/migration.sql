-- Additive migration: existing approvals retain their legacy hash and zero fee.
ALTER TABLE "NegotiationSession" ADD COLUMN "feeMode" TEXT NOT NULL DEFAULT 'OFF';
ALTER TABLE "NegotiationSession" ADD COLUMN "feeBps" INTEGER NOT NULL DEFAULT 0;
ALTER TABLE "NegotiationSession" ADD COLUMN "feePolicy" TEXT NOT NULL DEFAULT '';
ALTER TABLE "Transaction" ADD COLUMN "feeMode" TEXT NOT NULL DEFAULT 'OFF';
ALTER TABLE "Transaction" ADD COLUMN "feeBps" INTEGER NOT NULL DEFAULT 0;
ALTER TABLE "Transaction" ADD COLUMN "feeAmount" INTEGER NOT NULL DEFAULT 0;
ALTER TABLE "Transaction" ADD COLUMN "feePolicy" TEXT NOT NULL DEFAULT '';
CREATE TABLE "Subscription" (
 "id" TEXT NOT NULL PRIMARY KEY, "userId" TEXT NOT NULL, "mode" TEXT NOT NULL,
 "status" TEXT NOT NULL DEFAULT 'PENDING', "monthlyAmount" INTEGER NOT NULL,
 "policyVersion" TEXT NOT NULL, "customerKey" TEXT NOT NULL,
 "billingKeyCipher" TEXT, "periodStart" DATETIME, "periodEnd" DATETIME,
 "anchorDay" INTEGER NOT NULL DEFAULT 1, "cancelAtPeriodEnd" BOOLEAN NOT NULL DEFAULT false,
 "consentAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, "updatedAt" DATETIME NOT NULL,
 CONSTRAINT "Subscription_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);
CREATE UNIQUE INDEX "Subscription_customerKey_key" ON "Subscription"("customerKey");
CREATE UNIQUE INDEX "Subscription_userId_mode_key" ON "Subscription"("userId", "mode");
CREATE INDEX "Subscription_mode_status_periodEnd_idx" ON "Subscription"("mode", "status", "periodEnd");
CREATE TABLE "BillingOrder" (
 "id" TEXT NOT NULL PRIMARY KEY, "userId" TEXT NOT NULL, "subscriptionId" TEXT, "transactionId" TEXT,
 "dedupeKey" TEXT NOT NULL, "kind" TEXT NOT NULL, "mode" TEXT NOT NULL, "amount" INTEGER NOT NULL,
 "status" TEXT NOT NULL DEFAULT 'READY', "paymentKey" TEXT, "receiptUrl" TEXT,
 "periodStart" DATETIME, "periodEnd" DATETIME, "attemptedAt" DATETIME, "paidAt" DATETIME,
 "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, "updatedAt" DATETIME NOT NULL,
 CONSTRAINT "BillingOrder_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
 CONSTRAINT "BillingOrder_subscriptionId_fkey" FOREIGN KEY ("subscriptionId") REFERENCES "Subscription"("id") ON DELETE SET NULL ON UPDATE CASCADE,
 CONSTRAINT "BillingOrder_transactionId_fkey" FOREIGN KEY ("transactionId") REFERENCES "Transaction"("id") ON DELETE SET NULL ON UPDATE CASCADE
);
CREATE UNIQUE INDEX "BillingOrder_transactionId_key" ON "BillingOrder"("transactionId");
CREATE UNIQUE INDEX "BillingOrder_dedupeKey_key" ON "BillingOrder"("dedupeKey");
CREATE UNIQUE INDEX "BillingOrder_paymentKey_key" ON "BillingOrder"("paymentKey");
CREATE INDEX "BillingOrder_userId_createdAt_idx" ON "BillingOrder"("userId", "createdAt");
