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
    password: {
      type: String,
      required: true,
    },
    companyName: {
      type: String,
      required: true,
      trim: true,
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
    },
    bankAccountNumber: {
      type: String,
      required: true,
      trim: true,
    },
    bankBranch: {
      type: String,
      default: null,
    },
    ifsCode: {
      type: String,
      required: true,
      trim: true,
    },
    companyType: {
      type: String,
      enum: ["Proprietorship", "Partnership"],
      required: true,
    },
    panNumber: {
      type: String,
      required: true,
    },
    gstNumber: {
      type: String,
      default: null,
      trim: true,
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
