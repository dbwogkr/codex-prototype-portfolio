-- Unknown stays unknown; preserve all previous negotiations and approvals.
ALTER TABLE "Listing" ADD COLUMN "functionality" TEXT NOT NULL DEFAULT 'UNKNOWN';
ALTER TABLE "Listing" ADD COLUMN "repairHistory" TEXT NOT NULL DEFAULT 'UNKNOWN';
ALTER TABLE "Listing" ADD COLUMN "components" TEXT NOT NULL DEFAULT 'UNKNOWN';
ALTER TABLE "NegotiationSession" ADD COLUMN "valuationSnapshot" TEXT NOT NULL DEFAULT '';
ALTER TABLE "NegotiationAgentState" ADD COLUMN "targetAmount" INTEGER;
