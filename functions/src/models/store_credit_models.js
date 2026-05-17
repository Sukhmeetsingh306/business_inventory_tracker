import mongoose from "mongoose";

const creditUsageSchema = new mongoose.Schema(
{
  saleId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Sale"
  },
  invoiceNo: String,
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
    required: true,
    index: true
  },
  // snapshot info
  customerName: String,
  customerPhone: String,
  customerEmail: String,
  originalSale: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Sale",
    required: false,   
    default: null
  },
  returnId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "SaleReturn"
  },
  creditAmount: {
    type: Number,
    required: true,
    min: 0
  },
  remainingAmount: {
    type: Number,
    required: true,
    min: 0
  },
  creditUsage: [creditUsageSchema],
  status: {
    type: String,
    enum: ["active", "partially_used", "used", "expired"],
    default: "active"
  },
  expiryDate: {
    type: Date,
    default: () => new Date(Date.now() + 365 * 24 * 60 * 60 * 1000)
  },
  notes: String,
  createdBy: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "UserRegistration",
    required: true
  }
},
{ timestamps: true }
);

storeCreditSchema.index({ customerId: 1, createdBy: 1 });
storeCreditSchema.index({ createdBy: 1 });
storeCreditSchema.index({ status: 1 });

export const StoreCredit = mongoose.model("StoreCredit", storeCreditSchema);