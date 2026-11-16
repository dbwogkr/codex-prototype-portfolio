type SearchableProduct = {
  title: string;
  category: string;
  askingPrice: number;
};
export type ProductFilters = { query: string; category: string; max: string };

/** Uses the same predicate for displayed products and removal suggestions. */
export function matchesProduct(
  product: SearchableProduct,
  filters: ProductFilters,
) {
  return (
    (!filters.category || product.category === filters.category) &&
    product.title.toLowerCase().includes(filters.query.toLowerCase()) &&
    (!filters.max || product.askingPrice <= Number(filters.max))
  );
}
