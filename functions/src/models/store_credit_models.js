// models/store_credit_model.js

import mongoose from "mongoose";

const creditUsageSchema = new mongoose.Schema(
{
  saleId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Sale"
  },
  invoiceNo: {
    type: String
  },
  amountUsed: {
    type: Number,
    required: true
  },
  usedAt: {
    type: Date,
    default: Date.now
  }
},
{ _id: false }
);

const storeCreditSchema = new mongoose.Schema(
    {
    customerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Customer",
    index: true
    },
  customerName: {
    type: String,
    required: true,
    index: true
  },
  customerPhone: {
    type: String,
    index: true
  },
  customerEmail: {
    type: String
  },
  // reference to original sale
  originalSale: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Sale",
    required: true
  },
  originalInvoiceNo: {
    type: String
  },
  // reference to return
  returnId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "SaleReturn"
  },
  returnInvoiceNo: {
    type: String
  },
  creditAmount: {
    type: Number,
    required: true
  },
  remainingAmount: {
    type: Number,
    required: true
  },
  usedAmount: {
    type: Number,
    default: 0
  },
  creditUsage: [creditUsageSchema],
  status: {
    type: String,
    enum: ["active", "partially_used", "used", "expired"],
    default: "active"
  },
  expiryDate: {
    type: Date
  },
  notes: {
    type: String
  },
  createdBy: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "UserRegistration",
    required: true
  }
},
{ timestamps: true }
);

// useful indexes
storeCreditSchema.index({ customerName: 1, createdBy: 1 });
storeCreditSchema.index({ createdBy: 1 });
storeCreditSchema.index({ status: 1 });

export const StoreCredit = mongoose.model(
  "StoreCredit",
  storeCreditSchema
);