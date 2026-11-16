// Versioned negotiation heuristics, not observed market prices or repair quotes.
export const valuationVersion = "condition-v1";
export const factOptions = {
  functionality: {
    UNKNOWN: "작동 여부 미확인",
    WORKING: "정상 작동 확인",
    FAULTY: "기능 이상 있음",
  },
  repairHistory: {
    UNKNOWN: "수리 이력 미확인",
    NONE: "수리 이력 없음",
    REPAIRED: "수리 이력 있음",
  },
  components: {
    UNKNOWN: "구성품 미확인",
    FULL: "기본 구성품 모두 있음",
    PARTIAL: "구성품 일부 누락",
    NONE: "본체만 있음",
  },
} as const;
export type ConditionFacts = {
  askingPrice: number;
  condition: string;
  battery: number | null;
  functionality?: string;
  repairHistory?: string;
  components?: string;
};
export function assessCondition(f: ConditionFacts) {
  if (
    !Number.isSafeInteger(f.askingPrice) ||
    f.askingPrice < 1000 ||
    f.askingPrice > 100000000
  )
    throw new Error("Invalid reference price");
  const warnings: string[] = [];
  const factors: { label: string; bps: number }[] = [];
  const grades: Record<string, [string, number]> = {
    LIKE_NEW: ["거의 새 상품", 0],
    GOOD: ["양호한 사용감", 400],
    FAIR: ["사용감 많음", 1200],
  };
  const grade = grades[f.condition];
  if (!grade) throw new Error("Invalid condition");
  factors.push({ label: grade[0], bps: grade[1] });
  if (f.battery === null)
    warnings.push(
      "배터리 미입력·해당 없음: 배터리 감가를 산정하지 않았습니다.",
    );
  else {
    if (!Number.isInteger(f.battery) || f.battery < 0 || f.battery > 100)
      throw new Error("Invalid battery");
    factors.push({
      label: `배터리 ${f.battery}%`,
      bps:
        f.battery >= 95
          ? 0
          : f.battery >= 90
            ? 100
            : f.battery >= 85
              ? 300
              : f.battery >= 80
                ? 500
                : 900,
    });
  }
  for (const key of ["functionality", "repairHistory", "components"] as const) {
    const value = f[key] || "UNKNOWN";
    const label = (factOptions[key] as Record<string, string>)[value];
    if (!label) throw new Error("Invalid condition fact");
    if (value === "UNKNOWN")
      warnings.push(
        `${label}: 확인되지 않은 항목은 감가를 산정하지 않았습니다.`,
      );
    else
      factors.push({
        label,
        bps:
          value === "FAULTY"
            ? 2000
            : value === "REPAIRED"
              ? 300
              : value === "PARTIAL"
                ? 200
                : value === "NONE" && key === "components"
                  ? 400
                  : 0,
      });
  }
  if (f.functionality === "FAULTY")
    warnings.push("기능 이상: 수리 가능 여부와 비용은 별도로 확인해야 합니다.");
  if (f.repairHistory === "REPAIRED")
    warnings.push(
      "수리 부위·부품·보증을 확인하세요. 수리로 인한 성능 개선은 자동 가산하지 않습니다.",
    );
  const adjustmentBps = Math.min(
    4500,
    factors.reduce((sum, item) => sum + item.bps, 0),
  );
  const upper = Math.max(
    1000,
    Math.floor((f.askingPrice * (10000 - adjustmentBps)) / 10000 / 1000) * 1000,
  );
  const lower = Math.max(1000, Math.floor((upper * 0.94) / 1000) * 1000);
  return {
    version: valuationVersion,
    basis: "ASKING_PRICE" as const,
    referencePrice: f.askingPrice,
    lower,
    upper,
    adjustmentBps,
    factors,
    warnings,
  };
}
export type ConditionAssessment = ReturnType<typeof assessCondition>;
export function readAssessment(snapshot: string): ConditionAssessment | null {
  if (!snapshot) return null;
  try {
    const value = JSON.parse(snapshot) as ConditionAssessment;
    return value.version === valuationVersion &&
      Array.isArray(value.factors) &&
      Array.isArray(value.warnings)
      ? value
      : null;
  } catch {
    return null;
  }
}
