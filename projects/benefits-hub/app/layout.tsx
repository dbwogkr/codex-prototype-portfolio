import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "혜택모아 — 일상에 더하는 작은 이득",
  description: "경품있는 설문부터 공모주, 앱테크, 앱이벤트, 핫딜까지. 오늘의 혜택을 한곳에서 모아보세요.",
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
