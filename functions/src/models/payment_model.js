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
    enum: [
      "payment",
      "refund",
      "store_credit",
      "due"
    ],
    default: "payment"
  },

  paymentMethod: {
    type: String,
    enum: [
      "Cash",
      "Card",
      "UPI",
      "Bank",
      "STORE_CREDIT",

      // UPPERCASE SUPPORT
      "CASH",
      "CARD",
      "BANK",
    ],
    required: true
  },

  referenceType: {
  type: String,

    enum: [
      // OLD TYPES
      "payment",
      "refund",
      "credit_added",
      "credit_used",
      "due_added",
      // NEW SALE EDIT TYPES
      "sale_edit_due",
      "sale_edit_payment",
      "sale_edit_refund",
      "sale_edit_credit",
      // OPTIONAL FUTURE TYPES
      "sale_created",
      "sale_deleted",
      "sale_return",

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