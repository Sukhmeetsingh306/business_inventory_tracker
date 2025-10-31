// models/Sale.js
import mongoose from "mongoose";

const saleItemSchema = new mongoose.Schema({
  srNo: { type: Number, required: true },
  description: { type: String, required: true },
  hsnSacCode: { type: String },
  size: { type: String },
  quantity: { type: Number, required: true, min: 1 },
  unit: {
    type: String,
    required: true,
    enum: ["pieces", "kg", "g", "mg"],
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

const saleSchema = new mongoose.Schema(
  {
    // Invoice Details
    invoiceNo: { type: String, unique: true }, // ✅ REMOVED required, auto-generated
    invoiceDate: { type: Date, default: Date.now },

    // Business/Company Details
    businessName: { type: String, required: true },
    businessAddress: { type: String },
    gstin: { type: String },

    // Customer Details
    billedTo: { type: String, required: true },
    customerName: { type: String },
    customerPhone: { type: String },
    customerEmail: { type: String },
    customerGSTIN: { type: String },
    customerAddress: { type: String },

    // Shipping Details
    shippedTo: { type: String },
    shippingAddress: { type: String },

    // Party Details
    partyPAN: { type: String },
    partyMobileNo: { type: String },

    // Supply Details
    placeOfSupply: { type: String, default: "Punjab (03)" },
    reverseCharge: { type: String, enum: ["Y", "N"], default: "N" },

    // Invoice Items
    items: [saleItemSchema],

    // Totals
    subtotal: { type: Number, required: true },
    totalCGST: { type: Number, required: true },
    totalSGST: { type: Number, required: true },
    totalGST: { type: Number, required: true },
    grandTotal: { type: Number, required: true },
    totalQuantity: { type: Number, required: true },

    // Tax Summary
    taxSummary: {
      hsnSac: { type: String },
      taxRate: { type: Number },
      taxableAmount: { type: Number },
      cgstAmount: { type: Number },
      sgstAmount: { type: Number },
      totalTax: { type: Number },
    },

    // Amount in Words
    amountInWords: { type: String, required: true },

    // Bank Details
    bankDetails: {
      bankName: { type: String },
      branch: { type: String },
      accountNumber: { type: String },
      ifscCode: { type: String },
    },

    // Terms & Conditions
    termsAndConditions: [{ type: String }],

    // Payment Details
    paymentStatus: {
      type: String,
      enum: ["Paid", "Unpaid", "Partial", "Pending"],
      default: "Unpaid",
    },
    paidAmount: { type: Number, default: 0, min: 0 },
    dueAmount: { type: Number, default: 0 },
    paymentMethod: { type: String },
    paymentDate: { type: Date },

    // Signature
    receiverSignature: { type: String },
    authorizedSignatory: { type: String, default: "Narinder Singh" },

    // Status
    status: {
      type: String,
      enum: ["Draft", "Confirmed", "Cancelled", "Returned"],
      default: "Confirmed",
    },

    // Metadata
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
      required: true,
    },
    updatedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "UserRegistration",
    },
    notes: { type: String },
  },
  { timestamps: true }
);

// Auto-generate invoice number
saleSchema.pre("save", async function (next) {
  if (!this.invoiceNo) {
    try {
      const lastSale = await this.constructor
        .findOne({}, {}, { sort: { createdAt: -1 } })
        .select("invoiceNo");

      const lastNumber =
        lastSale && lastSale.invoiceNo ? parseInt(lastSale.invoiceNo) : 0;
      this.invoiceNo = String(lastNumber + 1).padStart(3, "0");
    } catch (error) {
      this.invoiceNo = "001"; // Fallback for first sale
    }
  }
  next();
});

// Calculate due amount before saving
saleSchema.pre("save", function (next) {
  this.dueAmount = this.grandTotal - this.paidAmount;
  next();
});

// Add indexes
saleSchema.index({ invoiceNo: 1 });
saleSchema.index({ createdBy: 1 });
saleSchema.index({ invoiceDate: -1 });
saleSchema.index({ paymentStatus: 1 });

const Sale = mongoose.model("Sale", saleSchema);
export { Sale };
