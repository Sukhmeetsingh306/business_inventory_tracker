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
    panNumber: {
    type: String,
    default: null,
    trim: true,
    set: (value) => value?.toUpperCase(),
  },

  addressComponents: {
    street: { type: String, trim: true },
    city: { type: String, trim: true },
    state: { type: String, trim: true },
    postalCode: { type: String, trim: true },
    country: { type: String, trim: true, default: "India" },
  },

  gstNumber: {
    type: String,
    default: null,
    trim: true,
    set: (value) => value?.toUpperCase(),
  },
  address: {
    type: String,
    required: false,
    trim: true,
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