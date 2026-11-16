"use client";
import { useEffect, useRef, useState } from "react";
import "../../../ui/billing.css";
export default function BillingReturn() {
  const started = useRef(false);
  const [status, setStatus] = useState(
    "결제 결과를 확인하고 있습니다. 창을 닫지 말아 주세요.",
  );
  const [error, setError] = useState(false);
  useEffect(() => {
    if (started.current) return;
    started.current = true;
    const query = new URLSearchParams(location.search);
    const body = Object.fromEntries(
      ["orderId", "authKey", "customerKey", "paymentKey"].flatMap((key) =>
        query.has(key) ? [[key, query.get(key)]] : [],
      ),
    );
    const failed = query.has("failed");
    // Remove one-time auth values before rendering links or issuing any requests.
    history.replaceState(null, "", location.pathname);
    if (failed || !body.orderId) {
      setStatus(
        "결제창이 닫혔거나 인증을 완료하지 못했습니다. 청구 내역을 확인한 뒤 다시 시도해 주세요.",
      );
      setError(true);
      return;
    }
    const amount = query.get("amount");
    void fetch("/api/billing/pay", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        ...body,
        ...(amount ? { amount: Number(amount) } : {}),
      }),
      signal: AbortSignal.timeout(75000),
    })
      .then(async (response) => {
        const result = await response.json();
        if (!response.ok)
          throw new Error(result.error || "결제 결과를 확인하지 못했습니다.");
        setStatus(
          "테스트 결제가 완료되었습니다. 실제 금액은 청구되지 않았습니다.",
        );
      })
      .catch((e) => {
        setError(true);
        setStatus(
          (e as Error).name === "TimeoutError"
            ? "결제 확인이 지연되고 있습니다. 다시 결제하지 말고 청구 내역의 ‘결과 다시 확인’을 눌러 주세요."
            : (e as Error).message,
        );
      });
  }, []);
  return (
    <main className="billing-return">
      <h1>결제 확인</h1>
      <p role={error ? "alert" : "status"}>{status}</p>
      <a href="/#settings">설정으로 돌아가기</a>
      <p>
        설정의 구독·수수료 탭에서 이용 기간과 결제 결과를 확인할 수 있습니다.
      </p>
    </main>
  );
}
