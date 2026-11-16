import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "버블 아레나 · 온라인 물풍선 대전",
  description: "친구와 함께 즐기는 물풍선 대전. PC 키보드와 모바일 터치로 같은 방에서 플레이하세요.",
  other: {
    "codex-preview": "development",
  },
  icons: {
    icon: "/favicon.svg",
    shortcut: "/favicon.svg",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="ko">
      <body className="antialiased">{children}</body>
    </html>
  );
}
