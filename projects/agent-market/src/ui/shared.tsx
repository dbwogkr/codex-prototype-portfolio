"use client";
import { assessCondition } from "../domain/valuation";
import { ConditionValue } from "./ConditionValue";
import {
  Bot,
  ArrowRight,
  Check,
  CircleHelp,
  Smartphone,
  Laptop,
  Headphones,
  Gamepad2,
  Package,
  Search,
  MessagesSquare,
  ShieldCheck,
  ReceiptText,
  ImageOff,
  Camera,
  Bike,
  Keyboard,
  Armchair,
  Speaker,
  Tablet,
} from "lucide-react";
import type { Product } from "./types";
import { conditions, statusNames, won } from "./types";

export function Badge({
  status,
  children,
}: {
  status?: string;
  children?: React.ReactNode;
}) {
  return (
    <span className={`badge badge-${status?.toLowerCase() || "neutral"}`}>
      {children || statusNames[status || ""] || status}
    </span>
  );
}
export function AgentAvatar({
  seller = false,
  small = false,
}: {
  seller?: boolean;
  small?: boolean;
}) {
  return (
    <span
      className={`agent-avatar ${seller ? "seller" : ""} ${small ? "small" : ""}`}
    >
      <Bot size={small ? 18 : 26} />
    </span>
  );
}
export function Empty({
  kind = "search",
  title,
  children,
  action,
}: {
  kind?: "search" | "conversation" | "approval" | "receipt" | "listing";
  title: string;
  children?: React.ReactNode;
  action?: React.ReactNode;
}) {
  const Icon = {
    search: Search,
    conversation: MessagesSquare,
    approval: ShieldCheck,
    receipt: ReceiptText,
    listing: Package,
  }[kind];
  return (
    <div className={`context-empty context-empty-${kind}`}>
      <span className="context-empty-icon" aria-hidden="true">
        <Icon size={26} strokeWidth={1.6} />
      </span>
      <div>
        <h3>{title}</h3>
        <div className="context-empty-copy">{children}</div>
        {action && <div className="context-empty-action">{action}</div>}
      </div>
    </div>
  );
}
export function ProductArt({
  product,
  compact = false,
}: {
  product: Pick<Product, "title" | "image" | "category" | "demo">;
  compact?: boolean;
}) {
  if (product.image)
    return (
      <div className={`product-art photo ${compact ? "compact" : ""}`}>
        <img src={product.image} alt={product.title} />
      </div>
    );
  if (!product.demo)
    return (
      <div
        className={`product-art missing-art ${compact ? "compact" : ""}`}
        role="img"
        aria-label={`${product.title} 이미지 없음`}
      >
        <ImageOff size={compact ? 22 : 32} strokeWidth={1.25} />
        {!compact && <small>등록된 사진이 없어요</small>}
      </div>
    );
  const phone = /아이폰|갤럭시|검증폰|테스트/.test(product.title),
    laptop = /맥북|모니터|아이패드/.test(product.title);
  const Icon = /카메라/.test(product.title)
    ? Camera
    : /자전거/.test(product.title)
      ? Bike
      : /키보드/.test(product.title)
        ? Keyboard
        : /의자/.test(product.title)
          ? Armchair
          : /스피커/.test(product.title)
            ? Speaker
            : /아이패드/.test(product.title)
              ? Tablet
              : phone
                ? Smartphone
                : laptop
                  ? Laptop
                  : product.category === "AUDIO"
                    ? Headphones
                    : product.category === "GAMING"
                      ? Gamepad2
                      : Package;
  return (
    <div
      className={`product-art ${phone ? "phone-art" : laptop ? "laptop-art" : product.category.toLowerCase()} ${compact ? "compact" : ""}`}
      role="img"
      aria-label={`${product.title} ${product.demo ? "예시 일러스트" : "이미지 없음"}`}
    >
      {phone ? (
        <div className="phone-object">
          <span className="camera">
            <i />
            <i />
          </span>
        </div>
      ) : (
        <Icon className="product-icon" strokeWidth={1.15} />
      )}
      {!compact && (
        <small>{product.demo ? "예시 이미지" : "이미지 없음"}</small>
      )}
    </div>
  );
}
export function ProductCard({
  product,
  score,
  reason,
  action,
  onClick,
}: {
  product: Product;
  score?: number;
  reason?: string;
  action?: string;
  onClick?: () => void;
}) {
  return (
    <article className="product-card">
      <div className="product-visual">
        <ProductArt product={product} />
        {score !== undefined && (
          <span className="match-pill">
            <Check size={13} /> 적합도 {score}%
          </span>
        )}
      </div>
      <div className="product-body">
        <div className="product-meta">
          <span>{conditions[product.condition]}</span>
          <span>{product.region}</span>
        </div>
        <h3>{product.title}</h3>
        <strong className="product-price">{won(product.askingPrice)}</strong>
        <div className="product-specs">
          {product.battery !== null && <span>배터리 {product.battery}%</span>}
          <span>
            {product.shipping
              ? `배송 ${won(product.shippingCost)}`
              : "직거래 전용"}
          </span>
        </div>
        {reason && <p className="match-reason">{reason}</p>}
        <ConditionValue assessment={assessCondition(product)} />
        <div className="product-footer">
          <span className="seller-label">
            {product.sellerName || "판매자"}{" "}
            {product.demo && <small>가상</small>}
          </span>
          {onClick && (
            <button className="text-button" onClick={onClick}>
              {action || "상세 보기"}
              <ArrowRight size={15} />
            </button>
          )}
        </div>
      </div>
    </article>
  );
}
export function Info({ children }: { children: React.ReactNode }) {
  return (
    <div className="info">
      <CircleHelp size={16} />
      <span>{children}</span>
    </div>
  );
}
export function Stat({
  label,
  value,
  detail,
  icon,
}: {
  label: string;
  value: React.ReactNode;
  detail: string;
  icon?: React.ReactNode;
}) {
  return (
    <div className="stat">
      <div className="stat-top">
        <span>{label}</span>
        {icon}
      </div>
      <strong>{value}</strong>
      <small>{detail}</small>
    </div>
  );
}
