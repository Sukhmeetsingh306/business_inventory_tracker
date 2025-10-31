// models/Product.js
import mongoose from "mongoose";

const productSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    description: {
      type: String,
      required: true,
      trim: true,
      minlength: 10,
      maxlength: 100,
    },
    type: { type: String, required: true },
    code: { type: String, required: true },
    companyName: { type: String, required: true },
    price: { type: Number, required: true, min: 0 },
    purchaseCost: { type: Number, required: true, min: 0 }, // NEW FIELD
    cgst: { type: Number, default: 0, min: 0 },
    sgst: { type: Number, default: 0, min: 0 },
    totalGst: { type: Number, default: 0, min: 0 },
    priceWithGst: { type: Number, required: true, min: 0 },
    shelfCode: { type: String },
    stock: { type: Number, required: true, min: 0, default: 0 },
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
