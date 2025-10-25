// routes/product_routes.js
import express from "express";
import { Product } from "../models/product_models.js";
import authMiddleware from "../middleware/auth_middleware.js";

const productRouter = express.Router();

productRouter.post("/add-product", authMiddleware, async (req, res) => {
  try {
    const {
      name,
      description,
      type,
      code,
      price,
      cgst,
      sgst,
      totalGst,
      priceWithGst,
      shelfCode,
      stock,
      unit,
    } = req.body;

    const userId = req.user.id;
    if (!userId) return res.status(401).json({ message: "Unauthorized" });

    const newProduct = new Product({
      name,
      description,
      type,
      code,
      price,
      cgst: cgst || 0,
      sgst: sgst || 0,
      totalGst: totalGst || 0,
      priceWithGst: priceWithGst || price,
      shelfCode,
      stock,
      unit: unit || "pieces",
      createdBy: userId,
    });

    const saved = await newProduct.save();
    res
      .status(201)
      .json({ message: "Product added successfully", product: saved });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Internal server error" });
  }
});

productRouter.get("/", authMiddleware, async (req, res) => {
  try {
    console.log("📦 Fetching products for user:", req.user.id);

    const userId = req.user.id;
    const products = await Product.find({ createdBy: userId }).sort({
      createdAt: -1,
    });

    console.log(`✅ Found ${products.length} products`);
    console.log("Products:", JSON.stringify(products, null, 2));

    res.json(products);
  } catch (err) {
    console.error("❌ Error fetching products:", err);
    res.status(500).json({ message: "Internal server error" });
  }
});

productRouter.put("/:id", authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    console.log(`📝 Updating product ${id} for user ${userId}`);

    // Find product and verify ownership
    const product = await Product.findOne({ _id: id, createdBy: userId });

    if (!product) {
      return res.status(404).json({ message: "Product not found" });
    }

    // Update fields
    const {
      name,
      description,
      type,
      code,
      price,
      cgst,
      sgst,
      totalGst,
      priceWithGst,
      shelfCode,
      stock,
      unit,
    } = req.body;

    if (name) product.name = name;
    if (description) product.description = description;
    if (type) product.type = type;
    if (code) product.code = code;
    if (price !== undefined) product.price = price;
    if (cgst !== undefined) product.cgst = cgst;
    if (sgst !== undefined) product.sgst = sgst;
    if (totalGst !== undefined) product.totalGst = totalGst;
    if (priceWithGst !== undefined) product.priceWithGst = priceWithGst;
    if (shelfCode !== undefined) product.shelfCode = shelfCode;
    if (stock !== undefined) product.stock = stock;
    if (unit) product.unit = unit;

    const updatedProduct = await product.save();

    console.log(`✅ Product updated successfully:`, updatedProduct);

    res.json({
      message: "Product updated successfully",
      product: updatedProduct,
    });
  } catch (err) {
    console.error("❌ Error updating product:", err);
    res.status(500).json({ message: "Internal server error" });
  }
});

export { productRouter };
