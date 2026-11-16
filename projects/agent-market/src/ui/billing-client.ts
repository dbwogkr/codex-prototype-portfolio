export type Checkout = {
  orderId: string;
  mode: string;
  kind: string;
  amount: number;
  status: string;
  orderName: string;
  clientKey: string;
  customerKey: string;
};
type TossInstance = {
  payment: (input: { customerKey: string }) => {
    requestBillingAuth: (input: {
      method: "CARD";
      successUrl: string;
      failUrl: string;
    }) => Promise<void>;
    requestPayment: (input: {
      method: "CARD";
      amount: { currency: "KRW"; value: number };
      orderId: string;
      orderName: string;
      successUrl: string;
      failUrl: string;
    }) => Promise<void>;
  };
};
declare global {
  interface Window {
    TossPayments?: (key: string) => TossInstance;
  }
}
let sdk: Promise<void> | undefined;
async function loadToss() {
  if (window.TossPayments) return;
  sdk ||= new Promise<void>((resolve, reject) => {
    const script = document.createElement("script");
    const timer = setTimeout(() => {
      script.remove();
      sdk = undefined;
      reject(
        new Error("결제창을 불러오지 못했습니다. 잠시 후 다시 시도해 주세요."),
      );
    }, 15000);
    script.src = "https://js.tosspayments.com/v2/standard";
    script.onload = () => {
      clearTimeout(timer);
      resolve();
    };
    script.onerror = () => {
      clearTimeout(timer);
      script.remove();
      sdk = undefined;
      reject(new Error("결제창에 연결할 수 없습니다."));
    };
    document.head.appendChild(script);
  });
  await sdk;
}
export async function openTossCheckout(order: Checkout) {
  await loadToss();
  if (!window.TossPayments) throw new Error("결제창을 불러오지 못했습니다.");
  const payment = window
    .TossPayments(order.clientKey)
    .payment({ customerKey: order.customerKey });
  const successUrl = `${location.origin}/billing/return?orderId=${encodeURIComponent(order.orderId)}`;
  const failUrl = `${location.origin}/billing/return?failed=1`;
  if (order.kind === "SUBSCRIPTION")
    await payment.requestBillingAuth({ method: "CARD", successUrl, failUrl });
  else
    await payment.requestPayment({
      method: "CARD",
      amount: { currency: "KRW", value: order.amount },
      orderId: order.orderId,
      orderName: order.orderName,
      successUrl,
      failUrl,
    });
}
