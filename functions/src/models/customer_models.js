import mongoose from "mongoose";

const customerSchema = new mongoose.Schema(
{
  name: {
    type: String,
    required: true,
    trim: true,
    index: true
  },
  phone: {
    type: String,
    required: true,
    trim: true,
    index: true
  },
  email: {
    type: String,
    trim: true,
    lowercase: true
  },
  address: {
    type: String
  },
  gstin: {
    type: String,
    uppercase: true
  },
  notes: {
    type: String
  },
  createdBy: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "UserRegistration",
    required: true,
    index: true
  }
},
{ timestamps: true }
);
// Prevent duplicate customers for same user
customerSchema.index({ phone: 1, createdBy: 1 }, { unique: true });

export const Customer = mongoose.model("Customer", customerSchema);