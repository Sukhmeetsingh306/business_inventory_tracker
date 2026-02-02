// models/Product.js
import mongoose from "mongoose";
// models/Product.js
const productSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    description: { type: String, required: true, trim: true },
    type: { type: String, required: true },
    code: { type: String, required: true },
    companyName: { type: String, required: true },

    price: { type: Number, required: true, min: 0 },           // base price
    priceWithGst: { type: Number, required: true, min: 0 },    // final price
    isPriceIncludingGst: { type: Boolean, required: true },    
    purchaseCost: { type: Number, required: true, min: 0 },
    cgst: { type: Number, default: 0, min: 0 },
    sgst: { type: Number, default: 0, min: 0 },
    totalGst: { type: Number, default: 0, min: 0 },
    shelfCode: { type: String },
    stock: { type: Number, required: true, min: 0, default: 0 },
    lowStockThreshold: {
      type: Number,
      default: null
    },
    unit: {
      type: String,
      required: true,
      enum: ["pieces", "kg", "g", "mg"],
      default: "pieces",
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
      required: true,
    },
  },
  { timestamps: true }
);

const Product = mongoose.model("Product", productSchema);
export { Product };
