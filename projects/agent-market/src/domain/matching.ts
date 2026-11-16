const aliases: [RegExp, string][] = [
  [/iphone/gi, "아이폰"],
  [/galaxy/gi, "갤럭시"],
  [/macbook/gi, "맥북"],
  [/ipad/gi, "아이패드"],
  [/airpods/gi, "에어팟"],
  [/playstation|플스/gi, "플레이스테이션"],
];
export function normalize(text: string) {
  return aliases
    .reduce(
      (t, [pattern, word]) => t.replace(pattern, word),
      text.toLowerCase(),
    )
    .replace(/[,]/g, "");
}
export function parseIntent(prompt: string) {
  const text = normalize(prompt);
  const money = text.match(/(\d+(?:\.\d+)?)\s*(만원|만\s*원|만(?=\s|$)|원)/);
  const battery = text.match(/배터리\s*(\d{2,3})\s*%?/);
  const known = [
    "아이폰",
    "갤럭시",
    "맥북",
    "아이패드",
    "에어팟",
    "소니",
    "닌텐도",
    "플레이스테이션",
    "카메라",
    "키보드",
    "모니터",
    "헤드폰",
    "자전거",
  ];
  const product = known.find((p) => text.includes(p));
  const model = product
    ? text.match(
        new RegExp(product + "\\s*([a-z]?\\d{1,3})(?!\\d|\\s*만원)"),
      )?.[1]
    : null;
  let keywords = product
    ? [product, ...(model ? [model] : [])]
    : text
        .split(/\s+/)
        .filter(
          (w) =>
            /^[가-힣a-z0-9-]{2,20}$/.test(w) &&
            !/찾아|구매|원해|싶어|좋은|정도|이하|이상|제품|상품|만원|예산/.test(
              w,
            ),
        )
        .slice(0, 4);
  if (!keywords.length) keywords = [text.trim().slice(0, 50)];
  return {
    keywords,
    suggestedBudget: money
      ? Math.round(Number(money[1]) * (money[2].includes("만") ? 10000 : 1))
      : null,
    minBattery: battery
      ? Math.min(100, Number(battery[1]))
      : /배터리.*좋/.test(text)
        ? 90
        : 0,
    minCondition: /흠집.*없|깨끗|상태.*좋/.test(text) ? "GOOD" : "ANY",
    delivery: /택배|배송/.test(text)
      ? "SHIPPING"
      : /직거래/.test(text)
        ? "MEETUP"
        : "ANY",
  };
}
type MatchRequest = {
  keywords: string;
  maxBudget: number;
  minBattery: number;
  minCondition: string;
  delivery: string;
  region: string;
};
type MatchListing = {
  title: string;
  description: string;
  askingPrice: number;
  condition: string;
  battery: number | null;
  shipping: boolean;
  shippingCost: number;
  region: string;
};
const quality: Record<string, number> = {
  ANY: 0,
  FAIR: 1,
  GOOD: 2,
  LIKE_NEW: 3,
};
export function deliveryFor(
  req: Pick<MatchRequest, "delivery" | "region">,
  listing: Pick<MatchListing, "shipping" | "region">,
) {
  if (req.delivery === "SHIPPING") return listing.shipping ? "SHIPPING" : null;
  if (req.delivery === "MEETUP")
    return !req.region || listing.region.includes(req.region) ? "MEETUP" : null;
  if (req.region && listing.region.includes(req.region)) return "MEETUP";
  return listing.shipping
    ? "SHIPPING"
    : !req.region || listing.region.includes(req.region)
      ? "MEETUP"
      : null;
}
export function rankListing(req: MatchRequest, listing: MatchListing) {
  const title = normalize(listing.title);
  const words = req.keywords.split("|").filter(Boolean);
  if (
    !words.every((w) =>
      /^\d+$/.test(w)
        ? new RegExp("(?:^|[^0-9])" + w + "(?![0-9])").test(title)
        : title.includes(normalize(w)),
    )
  )
    return null;
  if (
    req.minBattery > 0 &&
    (listing.battery === null || listing.battery < req.minBattery)
  )
    return null;
  if (quality[listing.condition] < quality[req.minCondition]) return null;
  const delivery = deliveryFor(req, listing);
  if (!delivery) return null;
  const total =
    listing.askingPrice + (delivery === "SHIPPING" ? listing.shippingCost : 0);
  const priceScore = Math.max(
    0,
    35 - Math.round((Math.max(0, total - req.maxBudget) / req.maxBudget) * 80),
  );
  const score = Math.min(
    99,
    40 +
      priceScore +
      quality[listing.condition] * 5 +
      (listing.battery && listing.battery >= 90 ? 5 : 0),
  );
  return {
    score,
    reason: `${words.join(" ")} 일치 · ${total <= req.maxBudget ? "표시 가격이 예산 이내" : "가격 협상 필요"} · ${delivery === "SHIPPING" ? "배송 가능" : "직거래 가능"}`,
  };
}
