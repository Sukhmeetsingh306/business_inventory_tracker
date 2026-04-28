// src/models/Sale.js
import mongoose from "mongoose";

const saleItemSchema = new mongoose.Schema({
  srNo: { type: Number, required: true },
  description: { type: String, required: true },
  hsnSacCode: { type: String },
  size: { type: String },
  quantity: { type: Number, required: true },

  returnedQuantity: {
    type: Number,
    default: 0,
    min: 0
  },

  unit: {
    type: String,
    required: true,
    enum: [
      "pieces",
      "kg",
      "g",
      "mg",
      "gram",
      "kilogram",
      "litre",
      "liter",
      "l",
      "ml",
      "millilitre",
      "milliliter",
    ],
    default: "pieces",
  },

  costRate: { type: Number, required: true },
  costAmount: { type: Number, required: true },
  sgstRate: { type: Number, default: 0 },
  sgstAmount: { type: Number, required: true },
  cgstRate: { type: Number, default: 0 },
  cgstAmount: { type: Number, required: true },
  totalGst: { type: Number, required: true },
  amount: { type: Number, required: true },
  productId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Product",
    required: true,
  },
});

// src/models/Sale.js

const saleSchema = new mongoose.Schema(
  {
    invoiceNo: { type: String },
    invoiceDate: { type: Date, default: Date.now },
    businessName: {
      type: String,
      required: true,
      set: (value) => value?.toUpperCase(),
    },
    businessAddress: { type: String },
    businessState: { type: String },
    businessDescription: { type: String },
    gstin: { type: String, set: (value) => value?.toUpperCase() },
    billedTo: { type: String, required: true },
    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Customer",
      index: true
    },
    customerName: { type: String },
    customerPhone: { type: String },
    customerEmail: { type: String },
    customerGSTIN: { type: String, set: (value) => value?.toUpperCase() },
    customerAddress: { type: String },
    shippedTo: { type: String },
    shippingAddress: { type: String },
    partyPAN: { type: String, set: (value) => value?.toUpperCase() },
    partyMobileNo: { type: String },
    placeOfSupply: { type: String, default: "" }, // Will be auto-filled from businessState
    reverseCharge: { type: String, enum: ["Y", "N"], default: "N" },
    items: [saleItemSchema],
    subtotal: { type: Number, required: true },
    totalCGST: { type: Number, required: true },
    totalSGST: { type: Number, required: true },
    totalGST: { type: Number, required: true },
    grandTotal: { type: Number, required: true },
    totalQuantity: { type: Number, required: true, default: 0 },
    taxSummary: {
      hsnSac: { type: String },
      taxRate: { type: Number },
      taxableAmount: { type: Number },
      cgstAmount: { type: Number },
      sgstAmount: { type: Number },
      totalTax: { type: Number },
    },
    amountInWords: { type: String, required: true },
    bankDetails: {
      bankName: { type: String, set: (value) => value?.toUpperCase() },
      bankBranch: { type: String, set: (value) => value?.toUpperCase() },
      accountNumber: { type: String },
      ifscCode: { type: String, set: (value) => value?.toUpperCase() },
    },
    termsAndConditions: [{ type: String }],
    paymentStatus: {
      type: String,
      enum: ["Paid", "Unpaid", "Partial", "Pending"],
      default: "Unpaid",
    },
    paidAmount: { type: Number, default: 0, min: 0 },
    dueAmount: { type: Number, default: 0 },
    paymentMethod: { type: String, set: (value) => value?.toUpperCase() },
    paymentDate: { type: Date },
    receiverSignature: { type: String },
    authorizedSignatory: { type: String, default: "" },
    status: {
      type: String,
      enum: ["Draft", "Confirmed", "Cancelled", "Returned"],
      default: "Confirmed",
    },
    cancelledAt: {
      type: Date,
    },
    cancelledBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
    },
    cancelReason: {
      type: String,
    },
    isPartiallyReturned: {
      type: Boolean,
      default: false
    },

    totalReturnedAmount: {
      type: Number,
      default: 0
    },

    returnedAt: {
      type: Date
    },

    returnedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration"
    },

    returnReason: {
      type: String
    },
    storeCreditUsed: {
      type: Number,
      default: 0,
      min: 0
    },
    storeCreditReferences: [
      {
        creditId: {
          type: mongoose.Schema.Types.ObjectId,
          ref: "StoreCredit"
        },
        amountUsed: {
          type: Number
        }
      }
    ],
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
    },
    updatedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
    },
    notes: { type: String },
  },
  { timestamps: true }
);

saleSchema.pre("save", async function (next) {
  if (!this.invoiceNo) {
    const lastSale = await this.constructor
      .findOne({ createdBy: this.createdBy })
      .sort({ createdAt: -1 })
      .select("invoiceNo");

    let lastNumber = lastSale ? parseInt(lastSale.invoiceNo) : 0;
    if (isNaN(lastNumber)) lastNumber = 0;

    this.invoiceNo = String(lastNumber + 1).padStart(3, "0");
  }
  next();
});


saleSchema.pre("save", function (next) {
  const returned = this.totalReturnedAmount || 0;
  const creditUsed = this.storeCreditUsed || 0;
  const netSale = this.grandTotal - returned;
  const payable = netSale - creditUsed;
  this.dueAmount = Math.max(payable - this.paidAmount, 0);
  next();
});

// Add indexes
saleSchema.index({ createdBy: 1, invoiceNo: 1 }, { unique: true });
saleSchema.index({ createdBy: 1 });
saleSchema.index({ invoiceDate: -1 });
saleSchema.index({ paymentStatus: 1 });

const Sale = mongoose.model("Sale", saleSchema);
export { Sale };
