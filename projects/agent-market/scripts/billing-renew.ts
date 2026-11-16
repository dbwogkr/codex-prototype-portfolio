// Private scheduler entry point. Run hourly with the same environment as the app.
// No public endpoint and no browser-driven renewal. Test-only until launch work is complete.
import { runRenewals } from "../src/server/billing-payments";
import { db } from "../src/server/db";
runRenewals()
  .then((results) => {
    console.log(
      JSON.stringify({
        processed: results.length,
        succeeded: results.filter((r) => r.ok).length,
        needsReview: results.filter((r) => !r.ok).length,
      }),
    );
    if (results.some((r) => !r.ok)) process.exitCode = 1;
  })
  .catch(() => {
    console.error("갱신 실행 실패. 결제 설정과 청구 내역을 확인하세요.");
    process.exitCode = 1;
  })
  .finally(() => db.$disconnect());
