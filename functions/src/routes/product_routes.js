import express from "express";
import { Product } from "../models/product_models.js";
import authMiddleware from "../middleware/auth_middleware.js";

const productRouter = express.Router();

productRouter.post("/add-product", authMiddleware, async (req, res) => {
  try {
    const { name, description, type, code, price, shelfCode, stock } = req.body;
    const userId = req.user.id;
    if (!userId) return res.status(401).json({ message: "Unauthorized" });

    const newProduct = new Product({
      name,
      description,
      type,
      code,
      price,
      shelfCode,
      stock,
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
    const userId = req.user.id;
    const products = await Product.find({ createdBy: userId }).sort({
      createdAt: -1,
    });
    res.json(products);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Internal server error" });
  }
});

export { productRouter };
