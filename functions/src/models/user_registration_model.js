// models/user_registration_model.js
import mongoose from "mongoose";

const UserRegistrationSchema = new mongoose.Schema(
  {
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
    },

    // 🔐 Email verification fields (NEW)
    emailVerified: {
      type: Boolean,
      default: false,
    },
    emailOtp: {
      type: String,
      default: null,
    },
    emailOtpExpiry: {
      type: Date,
      default: null,
    },

    password: {
      type: String,
      required: true,
    },

    companyName: {
      type: String,
      required: true,
      trim: true,
      set: (value) => value?.toUpperCase(),
    },

    companyDescription: {
      type: String,
      trim: true,
    },

    companyNumber: {
      type: [String],
      required: true,
      trim: true,
    },

    bankName: {
      type: String,
      required: true,
      set: (value) => value?.toUpperCase(),
    },

    bankAccountNumber: {
      type: String,
      required: true,
      trim: true,
    },

    bankBranch: {
      type: String,
      default: null,
      set: (value) => value?.toUpperCase(),
    },

    ifsCode: {
      type: String,
      required: true,
      trim: true,
      set: (value) => value?.toUpperCase(),
    },

    companyType: {
      type: String,
      enum: ["Proprietorship", "Partnership"],
      required: true,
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
      required: true,
      trim: true,
    },

    roles: {
      type: [String],
      default: ["employer"],
      enum: ["employer", "employee", "admin"],
    },
  },
  { timestamps: true }
);

const UserRegistration = mongoose.model(
  "UserRegistration",
  UserRegistrationSchema
);

export { UserRegistration };
