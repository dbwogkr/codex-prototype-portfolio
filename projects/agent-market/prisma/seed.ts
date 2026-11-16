import { db } from "../src/server/db";
import { hashPassword } from "../src/server/auth";
import { randomBytes } from "node:crypto";
import { createRequest } from "../src/server/catalog";
import {
  startNegotiation,
  stepNegotiation,
  runNegotiation,
} from "../src/server/negotiation";
export async function seedDemo(withActivity = true) {
  const people = [
    ["demo-buyer-1", "김민준", "buyer1"],
    ["demo-buyer-2", "이서연", "buyer2"],
    ["demo-seller-1", "박지우", "seller1"],
    ["demo-seller-2", "정도윤", "seller2"],
    ["demo-seller-3", "최하린", "seller3"],
  ];
  for (const [id, name, email] of people) {
    await db.user.upsert({
      where: { id },
      update: {},
      create: {
        id,
        name,
        email: `${email}@demo.agent.market`,
        passwordHash: await hashPassword(randomBytes(32).toString("hex")),
        demo: true,
        agents: {
          create: [
            {
              id: `${id}-buy`,
              name: `${name.slice(1)}의 구매 AI`,
              role: "BUYER",
            },
            {
              id: `${id}-sell`,
              name: `${name.slice(1)}의 판매 AI`,
              role: "SELLER",
            },
          ],
        },
      },
    });
  }
  const products: [string, string, number, number, string, number | null][] = [
    ["아이폰 16 128GB · 울트라마린", "DIGITAL", 650000, 580000, "LIKE_NEW", 96],
    ["아이폰 16 256GB · 블랙", "DIGITAL", 680000, 610000, "GOOD", 93],
    ["아이폰 16 128GB · 핑크", "DIGITAL", 630000, 600000, "GOOD", 91],
    ["아이폰 16 128GB · 화이트", "DIGITAL", 590000, 570000, "FAIR", 84],
    ["아이폰 15 Pro 256GB", "DIGITAL", 720000, 660000, "GOOD", 90],
    ["갤럭시 S25 256GB · 실버", "DIGITAL", 640000, 580000, "LIKE_NEW", 98],
    ["갤럭시 S24 256GB · 바이올렛", "DIGITAL", 470000, 420000, "GOOD", 92],
    ["맥북 에어 M3 13인치", "DIGITAL", 950000, 870000, "LIKE_NEW", 97],
    ["맥북 프로 M2 14인치", "DIGITAL", 1180000, 1080000, "GOOD", 91],
    ["아이패드 에어 M2 11인치", "DIGITAL", 580000, 520000, "LIKE_NEW", 95],
    ["아이패드 미니 6 Wi-Fi", "DIGITAL", 360000, 320000, "GOOD", 90],
    ["에어팟 Pro 2 USB-C", "AUDIO", 180000, 155000, "LIKE_NEW", null],
    ["소니 WH-1000XM5 헤드폰", "AUDIO", 250000, 220000, "GOOD", null],
    ["보스 QC 울트라 헤드폰", "AUDIO", 290000, 260000, "LIKE_NEW", null],
    ["마샬 액톤 III 블루투스 스피커", "AUDIO", 210000, 180000, "GOOD", null],
    ["닌텐도 스위치 OLED 화이트", "GAMING", 240000, 210000, "GOOD", null],
    ["플레이스테이션 5 슬림", "GAMING", 410000, 380000, "LIKE_NEW", null],
    ["스팀덱 OLED 512GB", "GAMING", 570000, 510000, "GOOD", null],
    ["로지텍 MX Keys 키보드", "DIGITAL", 85000, 70000, "GOOD", null],
    ["LG 27인치 4K 모니터", "DIGITAL", 260000, 230000, "LIKE_NEW", null],
    ["소니 A6400 카메라 렌즈 키트", "DIGITAL", 690000, 630000, "GOOD", null],
    ["브롬톤 접이식 자전거", "LIFESTYLE", 1250000, 1150000, "GOOD", null],
    ["발뮤다 더 토스터 화이트", "LIFESTYLE", 170000, 150000, "FAIR", null],
    ["헬리녹스 체어원 캠핑 의자", "LIFESTYLE", 85000, 75000, "GOOD", null],
  ];
  for (const [index, p] of products.entries()) {
    await db.listing.upsert({
      where: { id: `demo-item-${String(index + 1).padStart(2, "0")}` },
      update: {},
      create: {
        id: `demo-item-${String(index + 1).padStart(2, "0")}`,
        sellerId: `demo-seller-${(index % 3) + 1}`,
        title: p[0],
        category: p[1],
        askingPrice: p[2],
        minimumPrice: p[3],
        condition: p[4],
        battery: p[5],
        description: `[시뮬레이션 상품] ${p[0]}입니다. ${p[4] === "LIKE_NEW" ? "외관이 깨끗하고 구성품이 있습니다." : p[4] === "GOOD" ? "작은 생활 흔적이 있으며 정상 작동합니다." : "사용 흔적이 있습니다. 상태를 확인해 주세요."} 실제 판매 중인 상품이 아닙니다.`,
        region: ["서울 성동구", "서울 마포구", "경기 성남시"][index % 3],
        shipping: index !== 21,
        shippingCost: 3000,
        negotiable: index !== 16,
        strategy: ["BALANCED", "FIRM", "FLEXIBLE"][index % 3],
        demo: true,
      },
    });
  }
  if (
    withActivity &&
    !(await db.buyerRequest.count({ where: { buyerId: "demo-buyer-1" } }))
  ) {
    const request = await createRequest("demo-buyer-1", {
      prompt:
        "아이폰 16을 62만원 이내로 사고 싶어요. 배터리 90% 이상, 깨끗한 상품을 찾아줘.",
      keywords: ["아이폰", "16"],
      maxBudget: 620000,
      openingPercent: 85,
      minBattery: 90,
      minCondition: "GOOD",
      region: "서울 성동구",
      delivery: "ANY",
      strategy: "BALANCED",
    });
    const first = await startNegotiation(
      "demo-buyer-1",
      request.id,
      "demo-item-01",
    );
    for (let i = 0; i < 4; i++) await stepNegotiation("demo-buyer-1", first.id);
    const second = await startNegotiation(
      "demo-buyer-1",
      request.id,
      "demo-item-02",
    );
    await runNegotiation("demo-buyer-1", second.id);
  }
  return {
    users: await db.user.count({ where: { demo: true } }),
    listings: await db.listing.count({ where: { demo: true } }),
  };
}
if (process.argv[1]?.replaceAll("\\", "/").endsWith("/prisma/seed.ts")) {
  seedDemo()
    .then((result) => console.log("시뮬레이션 데이터 준비 완료:", result))
    .finally(() => db.$disconnect());
}
