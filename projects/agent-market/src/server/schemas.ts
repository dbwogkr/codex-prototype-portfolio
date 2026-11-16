import { z } from "zod";
export const money = z.number().int().min(1000).max(100000000);
export const strategy = z.enum(["BALANCED", "FIRM", "FLEXIBLE"]);
export const condition = z.enum(["LIKE_NEW", "GOOD", "FAIR"]);
export const listingSchema = z
  .object({
    title: z.string().trim().min(2).max(100),
    description: z.string().trim().min(5).max(2000),
    category: z.enum(["DIGITAL", "AUDIO", "GAMING", "LIFESTYLE"]),
    image: z
      .string()
      .max(700000)
      .refine(
        (s) =>
          !s ||
          /^data:image\/(?:png|jpeg|webp);base64,[A-Za-z0-9+/=]+$/.test(s),
        "PNG/JPEG/WebP 이미지만 허용됩니다.",
      )
      .optional(),
    condition,
    functionality: z.enum(["UNKNOWN", "WORKING", "FAULTY"]).optional(),
    repairHistory: z.enum(["UNKNOWN", "NONE", "REPAIRED"]).optional(),
    components: z.enum(["UNKNOWN", "FULL", "PARTIAL", "NONE"]).optional(),
    battery: z.number().int().min(0).max(100).nullable().default(null),
    askingPrice: money,
    minimumPrice: money,
    negotiable: z.boolean(),
    region: z.string().trim().min(2).max(60),
    shipping: z.boolean(),
    shippingCost: z.number().int().min(0).max(100000),
    strategy,
    platforms: z
      .array(z.enum(["INTERNAL", "SIMULATED"]))
      .min(1)
      .max(2),
  })
  .refine(
    (v) => v.minimumPrice <= v.askingPrice,
    "최저가는 희망 가격 이하여야 합니다.",
  );
export const requestSchema = z.object({
  prompt: z.string().trim().min(2).max(1000),
  keywords: z.array(z.string().trim().min(1).max(30)).min(1).max(6),
  maxBudget: money,
  openingPercent: z.number().int().min(50).max(100),
  minBattery: z.number().int().min(0).max(100),
  minCondition: z.enum(["ANY", "LIKE_NEW", "GOOD", "FAIR"]),
  region: z.string().trim().max(60),
  delivery: z.enum(["ANY", "SHIPPING", "MEETUP"]),
  strategy,
});
export const termsSchema = z.object({
  version: z.number().int().positive(),
  price: money,
  shippingCost: z.number().int().min(0).max(100000),
  delivery: z.enum(["SHIPPING", "MEETUP"]),
  region: z.string().trim().min(2).max(60),
});
export const settingsSchema = z.object({
  name: z.string().trim().min(2).max(30),
  strategy,
  defaultBudget: money,
  openingPercent: z.number().int().min(50).max(100),
  region: z.string().trim().min(2).max(60),
  maxTurns: z.number().int().min(4).max(12),
});
