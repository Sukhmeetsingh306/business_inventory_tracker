import mongoose from "mongoose";

const returnItemSchema = new mongoose.Schema({
  productId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Product",
    required: true,
  },
  description: String,
  quantity: {
    type: Number,
    required: true,
  },
  unit: String,
  rate: Number,
  returnAmount: Number,
});

const saleReturnSchema = new mongoose.Schema(
  {
    returnInvoiceNo: {
      type: String,
    },
    originalSale: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Sale",
      required: true,
    },
    originalInvoiceNo: {
      type: String,
      required: true,
    },
    customerId: {
  type: mongoose.Schema.Types.ObjectId,
  ref: "Customer",
  required: true,
  index: true
},
    customerName: String,
    totalReturnAmount: {
      type: Number,
      required: true,
    },
    reason: String,
    items: [returnItemSchema],
    // 🔹 NEW FIELDS
    refundType: {
      type: String,
      enum: ["refund", "store_credit"],
      required: true,
    },
    refundMethod: {
      type: String,
      enum: ["Cash", "Card", "UPI", "Bank", null],
      default: null,
    },
    refundStatus: {
      type: String,
      enum: ["Pending", "Processed"],
      default: "Processed",
    },
    adjustedAgainstDue: {
      type: Number,
      default: 0,
    },
    refundAmount: {
      type: Number,
      default: 0
    },
    storeCreditCreated: {
      type: Boolean,
      default: false,
    },

    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
      required: true,
    },
  },
  { timestamps: true }
);

saleReturnSchema.pre("save", async function (next) {
  if (!this.returnInvoiceNo) {
    const lastReturn = await this.constructor
      .findOne({ createdBy: this.createdBy })
      .sort({ createdAt: -1 })
      .select("returnInvoiceNo");

    let lastNumber = lastReturn
      ? parseInt(lastReturn.returnInvoiceNo.replace("CR-", ""))
      : 0;

    if (isNaN(lastNumber)) lastNumber = 0;

    this.returnInvoiceNo = `CR-${String(lastNumber + 1).padStart(3, "0")}`;
  }

  next();
});

export const SaleReturn = mongoose.model(
  "SaleReturn",
  saleReturnSchema
);
