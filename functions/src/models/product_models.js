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
    price: { type: Number, required: true, min: 0 },
    shelfCode: { type: String },
    stock: { type: Number, required: true, min: 0, default: 0 },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
      required: true,
    }, // Reference to user
  },
  { timestamps: true }
);

const Product = mongoose.model("Product", productSchema);
export { Product };
