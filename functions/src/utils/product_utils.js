export const isLowStock = (product) => {
  if (!product.stock) return true;

  switch (product.unit) {
    case "pieces":
      return product.stock <= 5;
    case "kg":
    case "g":
    case "mg":
      return product.stock <= 1;
    default:
      return product.stock <= 5;
  }
};
