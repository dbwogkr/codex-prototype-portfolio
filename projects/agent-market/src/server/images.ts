import { db } from "./db";
import { ensure } from "./errors";

export async function readListingImage(userId: string, id: string) {
  const item = await db.listing.findFirst({
    where: {
      id,
      OR: [
        { status: "AVAILABLE" },
        { sellerId: userId },
        {
          sessions: {
            some: { OR: [{ buyerId: userId }, { sellerId: userId }] },
          },
        },
      ],
    },
    select: { image: true },
  });
  ensure(item?.image, 404, "이미지를 찾을 수 없습니다.");
  const match =
    /^data:(image\/(?:png|jpeg|webp));base64,([A-Za-z0-9+/=]+)$/.exec(
      item.image,
    );
  ensure(match, 404, "이미지를 찾을 수 없습니다.");
  return {
    type: match[1],
    bytes: new Uint8Array(Buffer.from(match[2], "base64")),
  };
}
