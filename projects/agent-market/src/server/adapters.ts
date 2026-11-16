export interface PlatformAdapter {
  id: string;
  mode: "INTERNAL" | "SIMULATION" | "OFFICIAL";
  publish(listing: {
    id: string;
    title: string;
  }): Promise<{ status: string; reference: string; message: string }>;
}
export const simulatedPlatform: PlatformAdapter = {
  id: "SIMULATED",
  mode: "SIMULATION",
  async publish(listing) {
    return {
      status: "SIMULATED",
      reference: `simulation:${listing.id}`,
      message:
        "외부 플랫폼 게시 시뮬레이션입니다. 실제 게시나 외부 전송은 이루어지지 않았습니다.",
    };
  },
};
// Official integrations must implement this contract with approved credentials,
// explicit per-user authorization, idempotency, and truthful delivery receipts.
