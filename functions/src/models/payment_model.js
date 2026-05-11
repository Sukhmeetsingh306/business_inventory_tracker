import mongoose from "mongoose";

const paymentAllocationSchema = new mongoose.Schema(
{
  saleId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Sale"
  },

  invoiceNo: String,

  amountAllocated: Number

},
{ _id: false }
);

const paymentSchema = new mongoose.Schema(
{

  customerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Customer"
  },

  customerName: String,

  customerPhone: String,

  totalAmount: {
    type: Number,
    required: true
  },

  transactionType: {
    type: String,
    enum: ["payment", "refund", "store_credit"],
    default: "payment"
  },

  paymentMethod: {
    type: String,
    enum: ["Cash", "Card", "UPI", "Bank", "STORE_CREDIT"],
    required: true
  },

  referenceType: {
    type: String,
    enum: [
      "Sale",
      "SaleReturn",
      "Manual",

      "credit_added",
      "credit_used",
    ],
  },

  referenceId: {
    type: mongoose.Schema.Types.ObjectId
  },
  
  remainingDueAfter: {
    type: Number,
    default: 0
  },
  remainingCreditAfter: {
    type: Number,
    default: 0
  },

  allocations: [paymentAllocationSchema],

  notes: String,

  createdBy: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "UserRegistration",
    required: true
  }

},
{ timestamps: true }
);

// indexes
paymentSchema.index({ createdBy: 1 });
paymentSchema.index({ customerId: 1 });
paymentSchema.index({ createdAt: -1 });

export const Payment = mongoose.model("Payment", paymentSchema);