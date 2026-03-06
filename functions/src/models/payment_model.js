import mongoose from "mongoose";

const paymentAllocationSchema = new mongoose.Schema(
{
  saleId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Sale",
    required: true
  },

  invoiceNo: {
    type: String
  },

  amountAllocated: {
    type: Number,
    required: true
  }

},
{ _id: false }
);

const paymentSchema = new mongoose.Schema(
{
    customerId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Customer",
    index: true
    },
    customerName: {
    type: String,
    required: true
  },

  customerPhone: {
    type: String
  },

  totalAmount: {
    type: Number,
    required: true
  },

  paymentMethod: {
    type: String,
    enum: ["Cash", "Card", "UPI", "Bank"],
    required: true
  },

  allocations: [paymentAllocationSchema],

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
paymentSchema.index({ createdBy: 1 });
paymentSchema.index({ customerName: 1 });
paymentSchema.index({ createdAt: -1 });

export const Payment = mongoose.model(
  "Payment",
  paymentSchema
);