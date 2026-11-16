import test from "node:test";
import assert from "node:assert/strict";
import { matchesProduct } from "../src/ui/productFilters";

const products = [
  { title: "Galaxy Phone", category: "DIGITAL", askingPrice: 50000 },
  { title: "Galaxy Headset", category: "AUDIO", askingPrice: 30000 },
  { title: "다른 상품", category: "DIGITAL", askingPrice: 10000 },
];
test("filter removal predicts precisely the products actually displayed", () => {
  const filters = { query: "galaxy", category: "DIGITAL", max: "30000" };
  const find = (f: typeof filters) =>
    products.filter((p) => matchesProduct(p, f));
  assert.deepEqual(find(filters), []);
  assert.deepEqual(find({ ...filters, max: "" }), [products[0]]);
  assert.deepEqual(find({ ...filters, category: "" }), [products[1]]);
  assert.deepEqual(find({ ...filters, query: "" }), [products[2]]);
  assert.deepEqual(find({ query: "", category: "", max: "" }), products);
});
test("maximum price is inclusive and malformed prices do not invent results", () => {
  assert.equal(
    matchesProduct(products[0], { query: "", category: "", max: "50000" }),
    true,
  );
  assert.equal(
    matchesProduct(products[0], { query: "", category: "", max: "49999" }),
    false,
  );
  assert.equal(
    matchesProduct(products[0], { query: "", category: "", max: "invalid" }),
    false,
  );
});
