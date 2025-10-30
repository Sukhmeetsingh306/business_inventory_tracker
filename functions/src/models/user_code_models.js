import mongoose from "mongoose";

const userCodesSchema = new mongoose.Schema(
  {
    userEmail: { type: String, required: true, unique: true },
    productTypes: [{ type: String }],
    productCodes: [{ type: String }],
    shelfCodes: [{ type: String }],
    companyNames: [{ type: String }],
  },
  { timestamps: true }
);

const UserCodes = mongoose.model("UserCodes", userCodesSchema);
export { UserCodes };
