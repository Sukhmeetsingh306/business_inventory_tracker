// routes/product_routes.js
import express from "express";
import { Product } from "../models/product_models.js";
import authMiddleware from "../middleware/auth_middleware.js";
import { isLowStock } from "../utils/product_utils.js";

const productRouter = express.Router();

productRouter.use((req, res, next) => {
  //console.log("📌 productRouter HIT:", req.originalUrl);
  next();
});


productRouter.post("/add-product", authMiddleware, async (req, res) => {
  try {
    const {
      name,
      productName,
      description,
      productDescription,
      type,
      productType,
      code,
      productCode,
      price,
      productPrice,
      companyName,
      purchaseCost,
      productSelfCode,
      productStock,
      cgst,
      sgst,
      totalGst,
      priceWithGst,
      unit,
      isPriceIncludingGst,
    } = req.body;


    const userId = req.user.id;
    if (!userId) return res.status(401).json({ message: "Unauthorized" });

    const finalName = (name || productName || "").trim();

    if (!finalName) {
      return res.status(400).json({ message: "Product name is required" });
    }

    // 🔒 Check if product with same name already exists for this user
    const existing = await Product.findOne({
      createdBy: userId,
      name: new RegExp(`^${finalName}$`, "i"), // case-insensitive match
    });

    if (existing) {
      return res.status(409).json({
        message: "A product with this name already exists",
      });
    }

    const normalizedProduct = {
      name: finalName,
      description: description || productDescription,
      type: type || productType,
      code: code || productCode,

      price: price ?? productPrice ?? 0,
      priceWithGst: priceWithGst ?? price ?? productPrice ?? 0,
      isPriceIncludingGst: Boolean(isPriceIncludingGst),

      companyName,
      purchaseCost: purchaseCost ?? 0,

      cgst: cgst ?? 0,
      sgst: sgst ?? 0,
      totalGst: totalGst ?? 0,

      shelfCode: req.body.shelfCode || productSelfCode,

      stock: req.body.stock ?? productStock ?? 0,

      unit: unit ?? "pieces",
      createdBy: userId,
    };


    const newProduct = new Product(normalizedProduct);
    const saved = await newProduct.save();

    res.status(201).json({
      message: "Product added successfully",
      product: saved,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Internal server error" });
  }
});

productRouter.get(
  "/alerts/low-stock",
  authMiddleware,
  async (req, res) => {
    try {
      const products = await Product.find({
        createdBy: req.user.id,
      });

      const lowStockProducts = products.filter(isLowStock);

      return res.json({
        count: lowStockProducts.length,
        products: lowStockProducts.map((p) => ({
          id: p._id,
          name: p.name,
          stock: p.stock,
          unit: p.unit,
        })),
      });
    } catch (err) {
      console.error("Low stock error:", err);
      res.status(500).json({ message: "Server error" });
    }
  }
);

productRouter.get("/", authMiddleware, async (req, res) => {
  try { 
    // console.log(
    //   "📦 Fetching paginated products for user:",
    //   req.user.id,
    // );
    const userId = req.user.id;
    const page =
      parseInt(req.query.page) || 1;
    const limit =
      parseInt(req.query.limit) || 15;
    const search =
      (req.query.search || "").trim();
    const skip =
      (page - 1) * limit;

    /// SEARCH FILTER
    const searchFilter = search
      ? {
          $or: [
            {
              name: {
                $regex: search,
                $options: "i",
              },
            },
            {
              code: {
                $regex: search,
                $options: "i",
              },
            },
            {
              type: {
                $regex: search,
                $options: "i",
              },
            },
          ],
        }
      : {};

    const query = {
      createdBy: userId,
      ...searchFilter,
    };

    /// FETCH PRODUCTS
    const products =
      await Product.find(query)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit);

    /// TOTAL COUNT
    const total =
      await Product.countDocuments(query);

    res.json({
      products,
      total,
      currentPage: page,
      totalPages:
        Math.ceil(total / limit),
      hasMore:
        skip + products.length < total,
    });
  } catch (err) {
    console.error(
      "❌ Error fetching products:",
      err,
    );

    res.status(500).json({
      message:
        "Internal server error",
    });
  }
});

productRouter.get("/all", authMiddleware, async (req, res) => {
  try {

    const products = await Product.find({
      createdBy: req.user.id,
    }).sort({ createdAt: -1 });

    res.json(products);

  } catch (err) {

    console.error(err);

    res.status(500).json({
      message: "Internal server error",
    });
  }
});

productRouter.get("/:id", authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    console.log(`🔍 Fetching product ${id} for user ${userId}`);

    const product = await Product.findOne({ _id: id, createdBy: userId });

    if (!product) {
      return res.status(404).json({ message: "Product not found" });
    }

    res.json(product);
  } catch (err) {
    console.error("❌ Error fetching product:", err);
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
      companyName,
      purchaseCost,
      productName,
      productDescription,
      productType,
      productCode,
      productPrice,
      productSelfCode,
      productStock,
    } = req.body;

    // Normalize the fields
    product.name = name ?? productName ?? product.name;
    product.description =
      description ?? productDescription ?? product.description;
    product.type = type ?? productType ?? product.type;
    product.code = code ?? productCode ?? product.code;

    product.price =
      price !== undefined ? price : productPrice !== undefined ? productPrice : product.price;

    product.cgst = cgst ?? product.cgst;
    product.sgst = sgst ?? product.sgst;
    product.totalGst = totalGst ?? product.totalGst;
    product.priceWithGst = priceWithGst ?? product.priceWithGst;

    product.shelfCode = shelfCode ?? productSelfCode ?? product.shelfCode;

    product.stock = stock ?? productStock ?? product.stock;

    product.unit = unit ?? product.unit;
    product.companyName = companyName ?? product.companyName;
    product.purchaseCost = purchaseCost ?? product.purchaseCost;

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

productRouter.delete("/:id", authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    const product = await Product.findOneAndDelete({
      _id: id,
      createdBy: userId,
    });

    if (!product) {
      return res.status(404).json({ message: "Product not found" });
    }

    res.json({ message: "Product deleted successfully" });
  } catch (err) {
    console.error("❌ Error deleting product:", err);
    res.status(500).json({ message: "Internal server error" });
  }
});



export { productRouter };
