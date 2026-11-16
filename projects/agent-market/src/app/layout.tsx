import type { Metadata } from "next";
import "./globals.css";
import "../ui/lucian/index.css";
export const metadata: Metadata = {
  title: "Agent Market · 나의 AI가 연결하는 거래",
  description:
    "PC와 모바일에서 만나는 구매·판매 에이전트와 양측 사용자 승인을 갖춘 거래 네트워크",
  icons: { icon: "/orbit.svg", apple: "/orbit.svg" },
  robots: { index: false, follow: false },
};
export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="ko" suppressHydrationWarning>
      <head>
        <script
          dangerouslySetInnerHTML={{
            __html: `(()=>{let t;try{t=localStorage.getItem('agent-market:theme')}catch{}document.documentElement.dataset.theme=t==='light'||t==='dark'?t:matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light'})()`,
          }}
        />
      </head>
      <body>{children}</body>
    </html>
  );
}
