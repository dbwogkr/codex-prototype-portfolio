import test from "node:test";
import assert from "node:assert/strict";
import {
  initialPractice,
  practiceProducts,
  searchPractice,
  practiceStep,
  transitionPractice,
  conversationFor,
  restorePractice,
} from "../src/ui/tutorial/model";

test("new tutorials use condition pricing while saved earlier tutorials keep their offers", () => {
  const base = {
    ...initialPractice(),
    selectedId: "practice-iphone-black",
    query: "아이폰16",
    searched: true,
    turns: 12,
  };
  const legacy = { ...base, pricingVersion: undefined };
  const previous = conversationFor(legacy);
  const current = conversationFor(base);
  assert.notEqual(current.at(-1)!.price, previous.at(-1)!.price);
  assert.equal(
    conversationFor(restorePractice(JSON.stringify(legacy))).at(-1)!.price,
    previous.at(-1)!.price,
  );
  assert.equal(current.at(-1)!.kind, "ACCEPT");
});

test("search filters actual example products and selection cannot skip the search", () => {
  assert.equal(practiceProducts.length, 5);
  assert.equal(searchPractice("iPhone16").length, 2);
  assert.equal(searchPractice("아이폰 16").length, 2);
  assert.equal(searchPractice("없는 상품").length, 0);
  assert.equal(
    practiceStep(
      transitionPractice(initialPractice(), {
        type: "select",
        id: "practice-iphone-blue",
      }),
    ),
    0,
  );
  const searched = transitionPractice(initialPractice(), {
    type: "search",
    query: "아이폰 16",
  });
  assert.equal(practiceStep(searched), 1);
  assert.equal(
    practiceStep(
      transitionPractice(searched, { type: "select", id: "practice-galaxy" }),
    ),
    1,
  );
  assert.equal(
    practiceStep(
      transitionPractice(searched, {
        type: "select",
        id: "practice-iphone-blue",
      }),
    ),
    2,
  );
});

test("tutorial ends only after negotiation, approval, payment and receipt; pause does not complete", () => {
  let state = initialPractice();
  for (const type of ["approve", "pay", "receive"] as const)
    state = transitionPractice(state, { type });
  assert.equal(state.status, "active");
  state = transitionPractice(state, { type: "search", query: "아이폰16" });
  state = transitionPractice(state, {
    type: "select",
    id: "practice-iphone-blue",
  });
  state = transitionPractice(state, { type: "approve" });
  assert.equal(state.approved, false);
  state = transitionPractice(state, { type: "pause" });
  assert.equal(state.status, "paused");
  assert.equal(practiceStep(state), 2);
  state = transitionPractice(state, { type: "resume" });
  for (let i = 0; i < 12; i++)
    state = transitionPractice(state, { type: "turn" });
  const offers = conversationFor(state);
  assert.equal(offers.at(-1)?.kind, "ACCEPT");
  assert.ok(offers.at(-1)!.price <= 620000);
  state = transitionPractice(state, { type: "approve" });
  assert.equal(practiceStep(state), 4);
  assert.equal(state.status, "active");
  state = transitionPractice(state, { type: "receive" });
  assert.equal(state.received, false);
  state = transitionPractice(state, { type: "pay" });
  assert.equal(state.status, "active");
  state = transitionPractice(state, { type: "receive" });
  assert.equal(state.status, "done");
  assert.deepEqual(transitionPractice(state, { type: "receive" }), state);
  assert.deepEqual(restorePractice(JSON.stringify(state)), state);
});

test("restore rejects broken or inconsistent progress, and reselection clears old negotiation", () => {
  assert.deepEqual(restorePractice("{bad"), initialPractice());
  assert.deepEqual(
    restorePractice(JSON.stringify({ ...initialPractice(), status: "done" })),
    initialPractice(),
  );
  let state = transitionPractice(initialPractice(), {
    type: "search",
    query: "아이폰 16",
  });
  state = transitionPractice(state, {
    type: "select",
    id: "practice-iphone-blue",
  });
  state = transitionPractice(state, { type: "turn" });
  assert.deepEqual(restorePractice(JSON.stringify(state)), state);
  state = transitionPractice(state, { type: "search", query: "아이폰 16" });
  assert.equal(state.selectedId, null);
  assert.equal(state.turns, 0);
  const actualDone = transitionPractice(initialPractice(), {
    type: "real-complete",
  });
  assert.equal(actualDone.status, "done");
  assert.deepEqual(restorePractice(JSON.stringify(actualDone)), actualDone);
});
