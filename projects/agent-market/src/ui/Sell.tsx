"use client";
import { useState } from "react";
import { Plus, ShieldCheck, ImagePlus, Pencil, X, Store } from "lucide-react";
import {
  MarketState,
  Mutation,
  categories,
  conditions,
  strategies,
  won,
} from "./types";
import { Badge, Empty, ProductArt, Info } from "./shared";
import {
  assessCondition,
  factOptions,
  type ConditionAssessment,
} from "../domain/valuation";
import { ConditionValue } from "./ConditionValue";
type OwnListing = MarketState["ownListings"][number];
export function Sell({
  data,
  mutate,
  busy,
}: {
  data: MarketState;
  mutate: Mutation;
  busy: boolean;
}) {
  const [editing, setEditing] = useState<OwnListing | null | undefined>(
      undefined,
    ),
    [image, setImage] = useState(""),
    [error, setError] = useState("");
  const agent = data.me.agents.find((a) => a.role === "SELLER")!;
  const [assessment, setAssessment] = useState<ConditionAssessment | null>(
    null,
  );
  async function readImage(file?: File) {
    setError("");
    if (!file) {
      setImage("");
      return;
    }
    if (file.size > 500000) {
      setError("이미지는 500KB 이하로 선택해 주세요.");
      return;
    }
    if (!["image/png", "image/jpeg", "image/webp"].includes(file.type)) {
      setError("PNG, JPEG, WebP만 사용할 수 있습니다.");
      return;
    }
    const reader = new FileReader();
    reader.onload = () => setImage(reader.result as string);
    reader.readAsDataURL(file);
  }
  return (
    <>
      <div className="page-heading">
        <div>
          <p className="eyebrow">판매 에이전트</p>
          <h1>판매 관리</h1>
          <p>판매 조건을 정하면, 내 판매 AI가 구매자의 제안을 검토합니다.</p>
        </div>
        <button
          className="button primary"
          onClick={() => {
            setEditing(null);
            setImage("");
            setAssessment(
              assessCondition({
                askingPrice: 650000,
                condition: "GOOD",
                battery: null,
              }),
            );
          }}
        >
          <Plus size={17} /> 상품 등록
        </button>
      </div>
      {editing !== undefined && (
        <section className="panel listing-form">
          <div className="section-heading">
            <h2>{editing ? "상품 수정" : "새 상품 등록"}</h2>
            <button
              className="icon-button"
              aria-label="상품 등록 닫기"
              onClick={() => setEditing(undefined)}
            >
              <X size={20} />
            </button>
          </div>
          <form
            key={editing?.id || "new"}
            onChange={(event) => {
              const form = new FormData(event.currentTarget);
              try {
                setAssessment(
                  assessCondition({
                    askingPrice: Number(form.get("askingPrice")),
                    condition: String(form.get("condition")),
                    battery:
                      form.get("battery") === ""
                        ? null
                        : Number(form.get("battery")),
                    functionality: String(form.get("functionality")),
                    repairHistory: String(form.get("repairHistory")),
                    components: String(form.get("components")),
                  }),
                );
              } catch {
                setAssessment(null);
              }
            }}
            onSubmit={async (e) => {
              e.preventDefault();
              const f = new FormData(e.currentTarget);
              const body = {
                title: f.get("title"),
                description: f.get("description"),
                category: f.get("category"),
                image: image.startsWith("/api/images/") ? undefined : image,
                condition: f.get("condition"),
                functionality: f.get("functionality"),
                repairHistory: f.get("repairHistory"),
                components: f.get("components"),
                battery: f.get("battery") ? Number(f.get("battery")) : null,
                askingPrice: Number(f.get("askingPrice")),
                minimumPrice: Number(f.get("minimumPrice")),
                negotiable: f.get("negotiable") === "on",
                region: f.get("region"),
                shipping: f.get("shipping") === "on",
                shippingCost: Number(f.get("shippingCost")),
                strategy: f.get("strategy"),
                platforms: [
                  "INTERNAL",
                  ...(f.get("simulated") === "on" ? ["SIMULATED"] : []),
                ],
              };
              const result = await mutate(
                editing ? `listings/${editing.id}` : "listings",
                body,
                editing ? "PATCH" : "POST",
                "판매 AI가 상품 등록을 완료했습니다.",
              );
              if (result) {
                setEditing(undefined);
                setImage("");
              }
            }}
          >
            <div className="sell-form-grid">
              <div className="image-upload">
                <label>
                  <ImagePlus size={30} />
                  <strong>상품 이미지 선택</strong>
                  <small>PNG · JPG · WebP / 500KB 이하</small>
                  <input
                    aria-label="상품 이미지"
                    type="file"
                    accept="image/png,image/jpeg,image/webp"
                    onChange={(e) => readImage(e.target.files?.[0])}
                  />
                </label>
                {image && <img src={image} alt="등록할 상품 미리보기" />}
                {image && (
                  <button
                    type="button"
                    className="text-button"
                    onClick={() => setImage("")}
                  >
                    이미지 제거
                  </button>
                )}
                {error && <p role="alert">{error}</p>}
              </div>
              <div className="form-grid">
                <label className="span-two">
                  상품명
                  <input
                    name="title"
                    required
                    minLength={2}
                    maxLength={100}
                    defaultValue={editing?.title}
                    placeholder="예: 아이폰 16 128GB 블루"
                  />
                </label>
                <label>
                  카테고리
                  <select
                    name="category"
                    defaultValue={editing?.category || "DIGITAL"}
                  >
                    {Object.entries(categories).map(([k, v]) => (
                      <option key={k} value={k}>
                        {v}
                      </option>
                    ))}
                  </select>
                </label>
                <label>
                  상품 상태
                  <select
                    name="condition"
                    defaultValue={editing?.condition || "GOOD"}
                  >
                    {Object.entries(conditions)
                      .filter(([k]) => k !== "ANY")
                      .map(([k, v]) => (
                        <option key={k} value={k}>
                          {v}
                        </option>
                      ))}
                  </select>
                </label>
                {(
                  [
                    ["functionality", "작동 상태"],
                    ["repairHistory", "수리 이력"],
                    ["components", "구성품"],
                  ] as const
                ).map(([key, label]) => (
                  <label key={key}>
                    {label}
                    <select
                      name={key}
                      defaultValue={editing?.[key] || "UNKNOWN"}
                    >
                      {Object.entries(factOptions[key]).map(([value, text]) => (
                        <option key={value} value={value}>
                          {text}
                        </option>
                      ))}
                    </select>
                  </label>
                ))}
                <label className="span-two">
                  <span id="listing-description-label">상품 설명</span>
                  <textarea
                    aria-labelledby="listing-description-label"
                    name="description"
                    required
                    minLength={5}
                    maxLength={2000}
                    rows={3}
                    defaultValue={editing?.description}
                    placeholder="사용 기간, 외관과 구성품을 알려주세요."
                  />
                </label>
                <label>
                  판매 희망 가격 (원)
                  <input
                    name="askingPrice"
                    type="number"
                    min={1000}
                    max={100000000}
                    required
                    defaultValue={editing?.askingPrice || 650000}
                  />
                </label>
                <label className="private-field">
                  <span>
                    <ShieldCheck size={14} /> 최소 허용 가격 (비공개)
                  </span>
                  <input
                    name="minimumPrice"
                    type="number"
                    min={1000}
                    max={100000000}
                    required
                    defaultValue={editing?.minimumPrice || 580000}
                  />
                  <small>
                    수수료 전 상품 금액입니다. 최종 승인에서 수수료와 차감 후
                    금액을 확인하세요.
                  </small>
                </label>
                <label>
                  배터리 상태 (%)
                  <input
                    name="battery"
                    type="number"
                    min={0}
                    max={100}
                    defaultValue={editing?.battery ?? ""}
                    placeholder="해당하는 경우만 입력"
                  />
                </label>
                <label>
                  거래 지역
                  <input
                    name="region"
                    required
                    minLength={2}
                    maxLength={60}
                    defaultValue={editing?.region || agent.region}
                  />
                </label>
                <label>
                  배송비 (원)
                  <input
                    name="shippingCost"
                    type="number"
                    min={0}
                    max={100000}
                    required
                    defaultValue={editing?.shippingCost ?? 3000}
                  />
                </label>
                <label>
                  판매 AI 협상 성향
                  <select
                    name="strategy"
                    defaultValue={editing?.strategy || agent.strategy}
                  >
                    {Object.entries(strategies).map(([k, v]) => (
                      <option key={k} value={k}>
                        {v}
                      </option>
                    ))}
                  </select>
                </label>
              </div>
            </div>
            <ConditionValue assessment={assessment} />
            <div className="checkbox-row">
              <label>
                <input
                  name="negotiable"
                  type="checkbox"
                  defaultChecked={editing?.negotiable ?? true}
                />{" "}
                가격 협상 허용
              </label>
              <label>
                <input
                  name="shipping"
                  type="checkbox"
                  defaultChecked={editing?.shipping ?? true}
                />{" "}
                배송 가능
              </label>
              <label>
                <input
                  name="simulated"
                  type="checkbox"
                  defaultChecked={editing?.platforms.includes("SIMULATED")}
                />{" "}
                가상 외부 플랫폼 게시 체험
              </label>
            </div>
            <Info>
              자체 거래소에 실제로 저장됩니다. 가상 외부 플랫폼을 선택해도 외부
              사이트에는 게시되지 않습니다. 협상 미허용 시 판매 희망 가격을
              고정가로 사용합니다.
            </Info>
            <div className="form-actions">
              <span>
                <ShieldCheck size={16} /> 최저가는 구매자와 구매 AI에 공개되지
                않습니다.
              </span>
              <button className="button primary" disabled={busy}>
                <Store size={17} />
                {editing ? "변경 저장" : "판매 AI에 상품 등록"}
              </button>
            </div>
          </form>
        </section>
      )}
      <section className="panel">
        <div className="section-heading">
          <h2>
            내 상품 <span className="count">{data.ownListings.length}</span>
          </h2>
          <span className="muted">설정한 최저가는 나에게만 표시됩니다</span>
        </div>
        {data.ownListings.length === 0 ? (
          <Empty kind="listing" title="첫 상품을 등록해 보세요">
            상품 정보와 판매 조건만 입력하면 준비가 끝나요.
          </Empty>
        ) : (
          <div className="listing-table">
            {data.ownListings.map((l) => (
              <div className="own-listing" key={l.id}>
                <ProductArt product={l} compact />
                <div className="own-listing-title">
                  <strong>{l.title}</strong>
                  <small>
                    {conditions[l.condition]} · {l.region}{" "}
                    {l.demo && "· 시뮬레이션"}
                  </small>
                </div>
                <div className="own-price">
                  <strong>{won(l.askingPrice)}</strong>
                  <small>
                    <ShieldCheck size={12} /> 최저 {won(l.minimumPrice)}
                  </small>
                </div>
                <Badge status={l.status} />
                <div className="row-actions">
                  <button
                    className="icon-button"
                    disabled={
                      l.status !== "AVAILABLE" ||
                      data.sessions.some((s) => s.listing.id === l.id)
                    }
                    aria-label={`${l.title} 수정`}
                    onClick={() => {
                      setEditing(l);
                      setImage(l.image);
                      setAssessment(assessCondition(l));
                    }}
                  >
                    <Pencil size={16} />
                  </button>
                  <button
                    className="text-button danger-text"
                    disabled={l.status !== "AVAILABLE" || busy}
                    onClick={() => {
                      if (
                        confirm(
                          "판매를 중지하면 진행 중인 협상도 취소됩니다. 계속할까요?",
                        )
                      )
                        void mutate(
                          `listings/${l.id}/withdraw`,
                          {},
                          "POST",
                          "상품 판매를 중지했습니다.",
                        );
                    }}
                  >
                    판매 중지
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </>
  );
}
