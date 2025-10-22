import express from "express";
import { Product } from "../models/product_models.js";
import authMiddleware from "../middleware/auth_middleware.js";

const productRouter = express.Router();

// Protect route with authMiddleware
productRouter.post("/product/add-product", authMiddleware, async (req, res) => {
  try {
    const { name, description, type, code, price, shelfCode, stock } = req.body;

    // The user id available from middleware
    const userId = req.user.id;

    if (!userId) return res.status(401).json({ message: "Unauthorized" });

    // Simple validation omitted for brevity (add as per your frontend requirements)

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

    return res
      .status(201)
      .json({ message: "Product added successfully", product: saved });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: "Internal server error" });
  }
});

// Fetch all products for logged in user
productRouter.get("/product", authMiddleware, async (req, res) => {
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
