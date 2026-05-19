// src/controllers/saleController.js
import mongoose from "mongoose";
import { Sale } from "../models/sales_model.js";
import { Product } from "../models/product_models.js";
import { UserRegistration } from "../models/user_registration_model.js";
import { SaleReturn } from "../models/sale_return_models.js";
import { Parser } from "json2csv";
import { getNextInvoiceNumber } from "../utils/invoice_counter.js";
import { StoreCredit } from "../models/store_credit_models.js";
import { Customer } from "../models/customer_models.js";
import { Payment } from "../models/payment_model.js";

// Helper function to convert number to words (Indian format)
const numberToWords = (num) => {
  const ones = [
    "",
    "One",
    "Two",
    "Three",
    "Four",
    "Five",
    "Six",
    "Seven",
    "Eight",
    "Nine",
  ];
  const teens = [
    "Ten",
    "Eleven",
    "Twelve",
    "Thirteen",
    "Fourteen",
    "Fifteen",
    "Sixteen",
    "Seventeen",
    "Eighteen",
    "Nineteen",
  ];
  const tens = [
    "",
    "",
    "Twenty",
    "Thirty",
    "Forty",
    "Fifty",
    "Sixty",
    "Seventy",
    "Eighty",
    "Ninety",
  ];

  const convertLessThanThousand = (n) => {
    if (n === 0) return "";
    if (n < 10) return ones[n];
    if (n < 20) return teens[n - 10];
    if (n < 100)
      return (
        tens[Math.floor(n / 10)] + (n % 10 !== 0 ? " " + ones[n % 10] : "")
      );
    return (
      ones[Math.floor(n / 100)] +
      " Hundred" +
      (n % 100 !== 0 ? " " + convertLessThanThousand(n % 100) : "")
    );
  };

  if (num === 0) return "Zero";

  let crore = Math.floor(num / 10000000);
  let lakh = Math.floor((num % 10000000) / 100000);
  let thousand = Math.floor((num % 100000) / 1000);
  let remainder = num % 1000;

  let result = "";
  if (crore > 0) result += convertLessThanThousand(crore) + " Crore ";
  if (lakh > 0) result += convertLessThanThousand(lakh) + " Lakh ";
  if (thousand > 0) result += convertLessThanThousand(thousand) + " Thousand ";
  if (remainder > 0) result += convertLessThanThousand(remainder);

  return result.trim() + " Only";
};
// Create Sale
export const createSale = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const {
      billedTo,
      items,
      customerDetails,
      customerId,
      shippingDetails,
      bankDetails,
      paymentDetails,
      businessDetails,
      useCreditAmount = 0
    } = req.body;

    // =========================
    // BASIC VALIDATION
    // =========================
    if (!items || items.length === 0) {
      throw new Error("At least one product is required");
    }

    if (Number(useCreditAmount) < 0) {
      throw new Error("Invalid credit amount");
    }

    let totalQuantity = 0;
    let subtotal = 0;
    let totalCGST = 0;
    let totalSGST = 0;
    let totalGST = 0;
    let processedItems = [];

    let customer = null;

    if (customerId) {
      customer = await Customer.findById(customerId).session(session);
      if (!customer) throw new Error("Customer not found");
    }

    // =========================
    // PRODUCT PROCESSING
    // =========================
    for (let i = 0; i < items.length; i++) {
      const item = items[i];
      const product = await Product.findById(item.productId).session(session);

      if (!product) {
        throw new Error(`Product with ID ${item.productId} not found`);
      }

      const quantity = Number(item.quantity);

      if (!quantity || quantity <= 0) {
        throw new Error(`Invalid quantity for ${product.name}`);
      }

      const availableStock = Number(product.stock);

      if (availableStock < quantity) {
        throw new Error(
          `Insufficient stock for ${product.name}. Available: ${availableStock}, Required: ${quantity}`
        );
      }

      const sellingPrice =
        Number(item.sellingPrice) || Number(product.price);

      const costAmount = quantity * sellingPrice;
      const cgstAmount = (costAmount * product.cgst) / 100;
      const sgstAmount = (costAmount * product.sgst) / 100;
      const totalGstForItem = cgstAmount + sgstAmount;
      const itemTotal = costAmount + totalGstForItem;

      processedItems.push({
        srNo: i + 1,
        description: item.description || product.name,
        hsnSacCode: product.code,
        size: item.size || "",
        quantity: Number(quantity.toFixed(2)),
        unit: product.unit,
        costRate: Number(sellingPrice.toFixed(2)),
        costAmount: Number(costAmount.toFixed(2)),
        sgstRate: product.sgst,
        sgstAmount: Number(sgstAmount.toFixed(2)),
        cgstRate: product.cgst,
        cgstAmount: Number(cgstAmount.toFixed(2)),
        totalGst: Number(totalGstForItem.toFixed(2)),
        amount: Number(itemTotal.toFixed(2)),
        productId: product._id,
      });

      totalQuantity += quantity;
      subtotal += costAmount;
      totalCGST += cgstAmount;
      totalSGST += sgstAmount;
      totalGST += totalGstForItem;

      product.stock = Number((product.stock - quantity).toFixed(2));
      await product.save({ session });
    }

    const grandTotal = subtotal + totalGST;

    // =========================
    // STORE CREDIT LOGIC
    // =========================
    let availableCredit = 0;
    let credits = [];

    if (customerId) {
      credits = await StoreCredit.find({
        customerId,
        remainingAmount: { $gt: 0 }
      }).session(session);

      availableCredit = credits.reduce(
        (sum, c) => sum + Number(c.remainingAmount),
        0
      );
    }

    const safeRequestedCredit = Number(useCreditAmount) || 0;

    const creditToUse = Math.min(
      safeRequestedCredit,
      availableCredit,
      grandTotal
    );

    const remainingAfterCredit = grandTotal - creditToUse;

    // =========================
    // PAYMENT CALCULATION
    // =========================
    const paid = Number(paymentDetails?.paidAmount) || 0;

    if (paid < 0) {
      throw new Error("Invalid paid amount");
    }

    const due = Math.max(remainingAfterCredit - paid, 0);

    // =========================
    // CREDIT DEDUCTION (FIFO)
    // =========================
    let remainingToDeduct = creditToUse;

    const creditReferences = [];

    for (const credit of credits) {
      if (remainingToDeduct <= 0) break;

      const deduction = Math.min(
        credit.remainingAmount,
        remainingToDeduct
      );

      credit.remainingAmount -= deduction;
      remainingToDeduct -= deduction;

      creditReferences.push({
        creditId: credit._id,
        amountUsed: deduction
      });

      await credit.save({ session });
    }

    // =========================
    // USER + BUSINESS INFO
    // =========================
    const taxableAmount = processedItems.reduce(
      (sum, item) => sum + item.costAmount,
      0
    );
    
    const userId = req.user?.id || null;

    let businessState = "";
    let businessDescription = "";
    let placeOfSupply = req.body.placeOfSupply || "";

    if (userId) {
      const user = await UserRegistration.findById(userId);
      if (user?.addressComponents?.state) {
        businessState = user.addressComponents.state;
        placeOfSupply = getPlaceOfSupplyFromState(businessState);
      }
      if (user?.companyDescription) {
        businessDescription = user.companyDescription;
      }
    }

    const safeBusinessName =
      businessDetails?.name?.trim() || "YOUR BUSINESS";

    // =========================
    // CREATE SALE
    // =========================
    const sale = new Sale({
      businessName: safeBusinessName,
      businessAddress: businessDetails?.address || "",
      businessState,
      businessDescription,
      gstin: businessDetails?.gstin || "",

      billedTo,
      customerId: customer ? customer._id : null,
      customerName: customer?.name || customerDetails?.name || "",
      customerPhone: customer?.phone || customerDetails?.phone || "",
      customerEmail: customer?.email || customerDetails?.email || "",
      customerGSTIN: customer?.gstNumber || customerDetails?.gstin || "",
      customerAddress: customer?.address || customerDetails?.address || "",

      shippedTo: shippingDetails?.shippedTo || "",
      shippingAddress: shippingDetails?.address || "",

      partyPAN: businessDetails?.panNumber || "",
      partyMobileNo: Array.isArray(businessDetails?.companyNumber)
        ? businessDetails.companyNumber.join(", ")
        : businessDetails?.companyNumber || "",

      placeOfSupply: placeOfSupply,
      reverseCharge: req.body.reverseCharge || "N",

      items: processedItems,

      subtotal: Number(subtotal.toFixed(2)),
      totalCGST: Number(totalCGST.toFixed(2)),
      totalSGST: Number(totalSGST.toFixed(2)),
      totalGST: Number(totalGST.toFixed(2)),
      grandTotal: Number(grandTotal.toFixed(2)),
      totalQuantity: Number(totalQuantity.toFixed(2)),

      taxSummary: {
        hsnSac: processedItems[0]?.hsnSacCode,
        taxRate:
          (processedItems[0]?.sgstRate || 0) +
          (processedItems[0]?.cgstRate || 0),
        taxableAmount: parseFloat(taxableAmount.toFixed(2)),
        cgstAmount: parseFloat(totalCGST.toFixed(2)),
        sgstAmount: parseFloat(totalSGST.toFixed(2)),
        totalTax: parseFloat(totalGST.toFixed(2)),
      },

      amountInWords: numberToWords(Math.round(grandTotal)),

      bankDetails: bankDetails || {
        bankName: "",
        bankBranch: "",
        accountNumber: "",
        ifscCode: "",
      },

      termsAndConditions: [
        "E & O.E",
        "Goods once sold will not be taken back.",
        "Interest @ 18% p.a. will be charged if the payment is not made within the stipulated time.",
        "Subject to 'India' Jurisdiction only.",
      ],

      paymentStatus:
        paid === 0 && creditToUse === 0
          ? "Unpaid"
          : paid + creditToUse >= grandTotal
          ? "Paid"
          : "Partial",

      paidAmount: paid,
      dueAmount: due,
      storeCreditUsed: creditToUse,

      paymentMethod: paymentDetails?.method || "Cash",
      paymentDate: paymentDetails?.date || null,

      authorizedSignatory:
        req.body.authorizedSignatory || "Authorized Signatory",

      createdBy: userId,
      notes: req.body.notes || "",
    });

    await sale.save({ session });

    // =========================
    // PAYMENT ENTRY
    // =========================
    if (customer && paid > 0) {
      await Payment.create(
        [
          {
            customerId: customer._id,
            customerName: customer.name,
            customerPhone: customer.phone,
            totalAmount: paid,
            paymentMethod: paymentDetails?.method || "Cash",
            referenceType: "payment",
            referenceId: sale._id,
            allocations: [
              {
                saleId: sale._id,
                invoiceNo: sale.invoiceNo,
                amountAllocated: paid,
              },
            ],
            createdBy: userId,
          },
        ],
        { session }
      );
    }
    /// 🔥 STORE CREDIT PAYMENT ENTRY
    if (customer && creditToUse > 0) {
      await Payment.create(
        [
          {
            customerId: customer._id,
            customerName: customer.name,
            customerPhone: customer.phone,
            totalAmount: creditToUse,
            transactionType: "store_credit",
            paymentMethod: "STORE_CREDIT",
            referenceType: "credit_used",
            referenceId: sale._id,
            allocations: [
              {
                saleId: sale._id,
                invoiceNo: sale.invoiceNo,
                amountAllocated: creditToUse,
              },
            ],
            notes:
                "Store credit used for sale payment",
            remainingDueAfter: due,
            remainingCreditAfter:
                availableCredit - creditToUse,
            createdBy: userId,
          },
        ],
        { session }
      );
    }

    await session.commitTransaction();
    session.endSession();

    res.status(201).json({
      success: true,
      message: "Sale created successfully with credit support",
      data: sale,
    });

  } catch (error) {
    await session.abortTransaction();
    session.endSession();

    console.error("Create sale error:", error);

    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

//   Helper function to map state to GST code
function getPlaceOfSupplyFromState(state) {
  if (!state) return " ";

  // Normalize to Title Case
  const normalizedState = state
    .toLowerCase()
    .replace(/\b\w/g, (char) => char.toUpperCase());

  const stateCodes = {
    "Jammu And Kashmir": "01",
    "Himachal Pradesh": "02",
    Punjab: "03",
    Chandigarh: "04",
    Uttarakhand: "05",
    Haryana: "06",
    Delhi: "07",
    Rajasthan: "08",
    "Uttar Pradesh": "09",
    Bihar: "10",
    Sikkim: "11",
    "Arunachal Pradesh": "12",
    Nagaland: "13",
    Manipur: "14",
    Mizoram: "15",
    Tripura: "16",
    Meghalaya: "17",
    Assam: "18",
    "West Bengal": "19",
    Jharkhand: "20",
    Odisha: "21",
    Chhattisgarh: "22",
    "Madhya Pradesh": "23",
    Gujarat: "24",
    "Daman And Diu": "25",
    "Dadra And Nagar Haveli": "26",
    Maharashtra: "27",
    "Andhra Pradesh (Before Division)": "28",
    Karnataka: "29",
    Goa: "30",
    Lakshadweep: "31",
    Kerala: "32",
    "Tamil Nadu": "33",
    Puducherry: "34",
    "Andaman And Nicobar Islands": "35",
    Telangana: "36",
    "Andhra Pradesh (New)": "37",
    Ladakh: "38",
  };

  const code = stateCodes[normalizedState] || "";
  return `${normalizedState} (${code})`;
}

// Get all sales
export const getAllSales = async (req, res) => {
  try {
    const {
      status,
      paymentStatus,
      startDate,
      endDate,
      page = 1,
      limit = 10,
      search,
    } = req.query;
    const query = { createdBy: req.user?.id || null };

    if (status) query.status = status;
    if (paymentStatus) query.paymentStatus = paymentStatus;

    if (startDate || endDate) {
      query.invoiceDate = {};
      if (startDate) query.invoiceDate.$gte = new Date(startDate);
      if (endDate) query.invoiceDate.$lte = new Date(endDate);
    }

    if (search) {
      query.$or = [
        { invoiceNo: { $regex: search, $options: "i" } },
        { billedTo: { $regex: search, $options: "i" } },
        { customerName: { $regex: search, $options: "i" } },
      ];
    }

    const sales = await Sale.find(query)
      .populate("items.productId", "name code type companyName")
      .populate("createdBy", "name email")
      .sort({ invoiceDate: -1 })
      .limit(limit * 1)
      .skip((page - 1) * limit)
      .lean();

    const count = await Sale.countDocuments(query);

    res.json({
      success: true,
      data: sales,
      pagination: {
        total: count,
        totalPages: Math.ceil(count / limit),
        currentPage: parseInt(page),
        limit: parseInt(limit),
      },
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Get single sale by ID
export const getSaleById = async (req, res) => {
  try {
    const sale = await Sale.findById(req.params.id)
      .populate("items.productId")
      .populate("createdBy", "name email");

    if (!sale) {
      return res.status(404).json({
        success: false,
        message: "Sale not found",
      });
    }

    if (sale.createdBy && sale.createdBy._id.toString() !== req.user.id) {
      return res.status(403).json({
        success: false,
        message: "Not authorized to view this sale",
      });
    }

    res.json({
      success: true,
      data: sale,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Get sale by invoice number
export const getSaleByInvoiceNo = async (req, res) => {
  try {
    const sale = await Sale.findOne({
      invoiceNo: req.params.invoiceNo,
      createdBy: req.user?.id || null,
    })
      .populate("items.productId")
      .populate("createdBy", "name email");

    if (!sale) {
      return res.status(404).json({
        success: false,
        message: "Invoice not found",
      });
    }

    res.json({
      success: true,
      data: sale,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Update payment status
export const updatePaymentStatus = async (req, res) => {
  try {
    const { paidAmount, paymentMethod, paymentDate } = req.body;
    const sale = await Sale.findOne({
      _id: req.params.id,
      createdBy: req.user?.id || null,
    });

    if (!sale) {
      return res.status(404).json({
        success: false,
        message: "Sale not found",
      });
    }

    if (sale.status === "Cancelled") {
      return res.status(400).json({
        success: false,
        message: "Cannot update payment for cancelled sale",
      });
    }

    const paid = Number(paidAmount) || 0;
    const total = Number(sale.grandTotal) || 0;

    sale.paidAmount = paid;
    sale.dueAmount = Math.max(total - paid, 0);
    sale.paymentMethod = paymentMethod;
    sale.paymentDate = paymentDate;

    // if (paidAmount === 0) {
    //   sale.paymentStatus = "Unpaid";
    // } else if (paidAmount >= sale.grandTotal) {
    //   sale.paymentStatus = "Paid";
    // } else {
    //   sale.paymentStatus = "Partial";
    // }

    sale.paymentStatus =
      paid === 0 ? "Unpaid" : paid >= total ? "Paid" : "Partial";

    if (paymentMethod) sale.paymentMethod = paymentMethod;
    if (paymentDate) sale.paymentDate = paymentDate;

    await sale.save();
    res.json({ success: true, message: "Payment updated", data: sale });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
};

// Cancel sale
export const cancelSale = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const saleId = req.params.id;
    const userId = req.user?.id;

    console.log("Cancel sale controller hit");

    const sale = await Sale.findById(saleId).session(session);

    if (!sale) {
      throw new Error("Sale not found");
    }

    if (sale.status === "Cancelled") {
      throw new Error("Sale already cancelled");
    }

    // Restore stock
    for (const item of sale.items) {
      await Product.updateOne(
        { _id: item.productId },
        {
          $inc: { stock: item.quantity },
        },
        { session }
      );
    }

    // Update sale WITHOUT triggering validation
    await Sale.updateOne(
      { _id: saleId },
      {
        $set: {
          status: "Cancelled",
          cancelledAt: new Date(),
          cancelledBy: userId,
          cancelReason: req.body.reason || "Cancelled by user",

          paidAmount: 0,
          dueAmount: 0,

          updatedAt: new Date(),
        },
      },
      { session }
    );

    await session.commitTransaction();
    session.endSession();

    console.log("Cancel sale controller hit end");

    res.json({
      success: true,
      message: "Sale cancelled, stock restored, and revenue reversed",
    });

  } catch (error) {
    await session.abortTransaction();
    session.endSession();

    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// Get sales summary
export const getSalesSummary = async (req, res) => {
  try {
    const { startDate, endDate } = req.query;
    const userId = req.user?.id;

    const baseMatch = {};

    if (userId) {
      baseMatch.createdBy = new mongoose.Types.ObjectId(userId);
    }
    if (startDate || endDate) {
      baseMatch.invoiceDate = {};
      if (startDate)
        baseMatch.invoiceDate.$gte = new Date(startDate);
      if (endDate)
        baseMatch.invoiceDate.$lte = new Date(endDate);
    }

    const confirmedSummary = await Sale.aggregate([
      {
        $match: {
          ...baseMatch,
          status: { $in: ["Confirmed", "Returned"] },
        },
      },
      {
        $group: {
          _id: null,
          totalSales: { $sum: 1 },
          totalRevenue: { $sum: { $ifNull: ["$grandTotal", 0] } },
          totalPaid: { $sum: { $ifNull: ["$paidAmount", 0] } },
          totalDue: { $sum: { $ifNull: ["$dueAmount", 0] } },
          totalQuantitySold: {
            $sum: { $ifNull: ["$totalQuantity", 0] },
          },
          totalTaxCollected: {
            $sum: { $ifNull: ["$totalGST", 0] },
          },
        },
      },
    ]);

    const cancelledSummary = await Sale.aggregate([
      {
        $match: {
          ...baseMatch,
          status: "Cancelled",
        },
      },
      {
        $group: {
          _id: null,
          cancelledSalesCount: { $sum: 1 },
          cancelledRevenue: {
            $sum: { $ifNull: ["$grandTotal", 0] },
          },
          cancelledQuantity: {
            $sum: { $ifNull: ["$totalQuantity", 0] },
          },
        },
      },
    ]);

    const confirmed = confirmedSummary[0] || {};
    const cancelled = cancelledSummary[0] || {};

    res.json({
      success: true,

      data: {
        totalSales: confirmed.totalSales || 0,
        totalRevenue: confirmed.totalRevenue || 0,
        totalPaid: confirmed.totalPaid || 0,
        totalDue: confirmed.totalDue || 0,
        totalQuantitySold:
          confirmed.totalQuantitySold || 0,
        totalTaxCollected:
          confirmed.totalTaxCollected || 0,
        cancelledSalesCount:
          cancelled.cancelledSalesCount || 0,
        cancelledRevenue:
          cancelled.cancelledRevenue || 0,
        cancelledQuantity:
          cancelled.cancelledQuantity || 0,
        netRevenue:
          (confirmed.totalRevenue || 0) -
          (cancelled.cancelledRevenue || 0),
        netQuantity:
          (confirmed.totalQuantitySold || 0) -
          (cancelled.cancelledQuantity || 0),
      },
    });

  } catch (error) {

    console.error("Sales summary error:", error);

    res.status(500).json({
      success: false,
      message: error.message,
    });

  }
};

// Get recent sales
export const getRecentSales = async (req, res) => {
  try {
    const sales = await Sale.find({
      createdBy: req.user?.id || null,
      status: { $ne: "Cancelled" },
    })
      .populate("items.productId", "name code")
      .sort({ createdAt: -1 })
      .limit(10)
      .select(
        "invoiceNo invoiceDate billedTo grandTotal paymentStatus paidAmount dueAmount"
      )
      .lean();

    res.json({
      success: true,
      data: sales,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

export const updateSale = async (
  req,
  res
) => {

  const session =
    await mongoose.startSession();

  session.startTransaction();

  try {

    const {
      items,
      customerDetails,
      paymentDetails,
      notes,

      adjustmentType,
      adjustmentPaymentMethod,
    } = req.body;

    const existingSale =
      await Sale.findOne({
        _id: req.params.id,
        createdBy: req.user.id,
      }).session(session);

    if (!existingSale) {
      await session.abortTransaction();

      return res.status(404).json({
        success: false,
        message: "Sale not found",
      });
    }

    // =====================================================
    // RESTORE OLD STOCK
    // =====================================================

    for (const item of existingSale.items) {

      await Product.findByIdAndUpdate(
        item.productId,
        {
          $inc: {
            stock:
              Number(item.quantity),
          },
        },
        { session }
      );
    }

    // =====================================================
    // PROCESS NEW ITEMS
    // =====================================================

    let subtotal = 0;
    let totalCGST = 0;
    let totalSGST = 0;
    let totalGST = 0;
    let totalQuantity = 0;

    const processedItems = [];

    for (const item of items) {

      const product =
        await Product.findById(
          item.productId
        ).session(session);

      if (!product) {
        throw new Error(
          "Product not found"
        );
      }

      const quantity =
        Number(item.quantity);

      if (
        product.stock < quantity
      ) {
        throw new Error(
          `${product.productName} stock is insufficient`
        );
      }

      // REDUCE NEW STOCK
      await Product.findByIdAndUpdate(
        item.productId,
        {
          $inc: {
            stock: -quantity,
          },
        },
        { session }
      );

      const sellingPrice =
        Number(item.sellingPrice);

      const itemSubtotal =
        sellingPrice * quantity;

      const gstRate =
        Number(product.gstRate || 0);

      const gstAmount =
        (itemSubtotal * gstRate) / 100;

      const cgst =
        gstAmount / 2;

      const sgst =
        gstAmount / 2;

      subtotal += itemSubtotal;
      totalCGST += cgst;
      totalSGST += sgst;
      totalGST += gstAmount;
      totalQuantity += quantity;

      processedItems.push({

        srNo:
          processedItems.length + 1,

        productId:
          product._id,

        productName:
          product.productName,

        hsnCode:
          product.hsnCode,

        quantity,

        // =====================================
        // SELLING
        // =====================================

        sellingPrice,

        amount:
          itemSubtotal,

        subtotal:
          itemSubtotal,

        total:
          itemSubtotal + gstAmount,

        // =====================================
        // GST
        // =====================================

        gstRate,

        totalGst:
          gstAmount,

        gstAmount,

        cgstAmount:
          cgst,

        sgstAmount:
          sgst,

        cgst,

        sgst,

        // =====================================
        // COSTING
        // =====================================

        costRate:
          Number(
            product.purchasePrice || 0
          ),

        costAmount:
          Number(
            product.purchasePrice || 0
          ) * quantity,

        purchasePrice:
          Number(
            product.purchasePrice || 0
          ),

        // =====================================
        // EXTRA
        // =====================================

        description:
          item.description || "",
      });
    }

    // =====================================================
    // TOTALS
    // =====================================================

    const grandTotal =
      subtotal + totalGST;

    const oldGrandTotal =
      Number(
        existingSale.grandTotal
      );

    const difference =
      grandTotal -
      oldGrandTotal;

    // =====================================================
    // OLD VALUES
    // =====================================================

    const oldPaidAmount =
      Number(
        existingSale.paidAmount || 0
      );

    let paidAmount =
      oldPaidAmount;

    let storeCreditUsed =
      Number(
        existingSale.storeCreditUsed || 0
      );

    let paymentStatus =
      existingSale.paymentStatus;

    // =====================================================
    // INVOICE INCREASE
    // =====================================================

    if (difference > 0) {

      // ===================================================
      // ADD TO DUE
      // ===================================================

      if (
        adjustmentType === "due"
      ) {

        let remainingDifference =
          Number(difference);

        // =========================================
        // USE AVAILABLE STORE CREDIT
        // =========================================

        const credits =
          await StoreCredit.find({
            customerId:
              existingSale.customerId,

            createdBy:
              req.user.id,

            remainingAmount: {
              $gt: 0,
            },
          })
            .sort({
              createdAt: 1,
            })
            .session(session);

        for (const credit of credits) {

          if (
            remainingDifference <= 0
          ) break;

          const usable =
            Math.min(
              credit.remainingAmount,
              remainingDifference
            );

          credit.remainingAmount -=
            usable;

          await credit.save({
            session,
          });

          remainingDifference -=
            usable;
        }

        const creditUsed =
          Number(difference) -
          Number(
            remainingDifference
          );

        // =========================================
        // UPDATE SALE
        // =========================================

        storeCreditUsed +=
          creditUsed;

        paymentStatus =
          remainingDifference > 0
            ? "Partial"
            : "Paid";

        // =========================================
        // REMAINING CREDIT
        // =========================================

        const totalCreditAfter =
          await StoreCredit.aggregate([
            {
              $match: {
                customerId:
                  existingSale.customerId,

                createdBy:
                  new mongoose.Types.ObjectId(
                    req.user.id
                  ),
              },
            },

            {
              $group: {
                _id: null,

                total: {
                  $sum:
                    "$remainingAmount",
                },
              },
            },
          ]).session(session);

        const remainingCreditAfter =
          totalCreditAfter[0]
            ?.total || 0;

        // =========================================
        // CREATE DUE ENTRY
        // =========================================

        if (
          remainingDifference > 0
        ) {

          await Payment.create(
            [
              {
                customerId:
                  existingSale.customerId,

                customerName:
                  existingSale.customerName,

                customerPhone:
                  existingSale.customerPhone,

                totalAmount:
                  remainingDifference,

                paymentMethod:
                  adjustmentPaymentMethod
                    ? adjustmentPaymentMethod
                        .charAt(0)
                        .toUpperCase() +
                      adjustmentPaymentMethod
                        .slice(1)
                        .toLowerCase()
                    : "Cash",

                transactionType:
                  "due",

                referenceType:
                  "sale_edit_due",

                referenceId:
                  existingSale._id,

                notes:
                  "Invoice increased",

                remainingDueAfter:
                  remainingDifference,

                remainingCreditAfter,

                createdBy:
                  req.user.id,
              },
            ],
            { session }
          );
        }
      }

      // ===================================================
      // RECEIVE PAYMENT
      // ===================================================

      else if (
        adjustmentType ===
        "payment"
      ) {

        let remainingPayment =
          Number(difference);

        // =========================================
        // USE STORE CREDIT FIRST
        // =========================================

        const credits =
          await StoreCredit.find({
            customerId:
              existingSale.customerId,

            createdBy:
              req.user.id,

            remainingAmount: {
              $gt: 0,
            },
          })
            .sort({
              createdAt: 1,
            })
            .session(session);

        for (const credit of credits) {

          if (
            remainingPayment <= 0
          ) break;

          const usable =
            Math.min(
              credit.remainingAmount,
              remainingPayment
            );

          credit.remainingAmount -=
            usable;

          await credit.save({
            session,
          });

          remainingPayment -=
            usable;
        }

        const creditUsed =
          Number(difference) -
          Number(
            remainingPayment
          );

        // =========================================
        // UPDATE SALE
        // =========================================

        storeCreditUsed +=
          creditUsed;

        paidAmount =
          Number(
            oldPaidAmount
          ) +
          Number(
            remainingPayment
          );

        paymentStatus = "Paid";

        // =========================================
        // REMAINING CREDIT
        // =========================================

        const totalCreditAfter =
          await StoreCredit.aggregate([
            {
              $match: {
                customerId:
                  existingSale.customerId,

                createdBy:
                  new mongoose.Types.ObjectId(
                    req.user.id
                  ),
              },
            },

            {
              $group: {
                _id: null,

                total: {
                  $sum:
                    "$remainingAmount",
                },
              },
            },
          ]).session(session);

        const remainingCreditAfter =
          totalCreditAfter[0]
            ?.total || 0;

        // =========================================
        // CREATE PAYMENT ENTRY
        // =========================================

        if (
          remainingPayment > 0
        ) {

          await Payment.create(
            [
              {
                invoiceNo:
  existingSale.invoiceNo,
                customerId:
                  existingSale.customerId,

                customerName:
                  existingSale.customerName,

                customerPhone:
                  existingSale.customerPhone,

                totalAmount:
                  remainingPayment,

                paymentMethod:
                  adjustmentPaymentMethod
                    ? adjustmentPaymentMethod
                        .charAt(0)
                        .toUpperCase() +
                      adjustmentPaymentMethod
                        .slice(1)
                        .toLowerCase()
                    : "Cash",

                transactionType:
                  "payment",

                referenceType:
                  "sale_edit_payment",

                referenceId:
                  existingSale._id,

                notes:
                  "Invoice increased and paid",

                remainingDueAfter: 0,

                remainingCreditAfter,

                createdBy:
                  req.user.id,
              },
            ],
            { session }
          );
        }
      }

      // ===================================================
      // FULL STORE CREDIT
      // ===================================================

      else if (
        adjustmentType ===
        "store_credit"
      ) {

        let remainingCreditToUse =
          Number(difference);

        const credits =
          await StoreCredit.find({
            customerId:
              existingSale.customerId,

            createdBy:
              req.user.id,

            remainingAmount: {
              $gt: 0,
            },
          })
            .sort({
              createdAt: 1,
            })
            .session(session);

        for (const credit of credits) {

          if (
            remainingCreditToUse <= 0
          ) break;

          const usable =
            Math.min(
              credit.remainingAmount,
              remainingCreditToUse
            );

          credit.remainingAmount -=
            usable;

          await credit.save({
            session,
          });

          remainingCreditToUse -=
            usable;
        }

        storeCreditUsed +=
          Number(difference);

        paymentStatus = "Paid";

        const totalCreditAfter =
          await StoreCredit.aggregate([
            {
              $match: {
                customerId:
                  existingSale.customerId,

                createdBy:
                  new mongoose.Types.ObjectId(
                    req.user.id
                  ),
              },
            },

            {
              $group: {
                _id: null,

                total: {
                  $sum:
                    "$remainingAmount",
                },
              },
            },
          ]).session(session);

        const remainingCreditAfter =
          totalCreditAfter[0]
            ?.total || 0;

        await Payment.create(
          [
            {
            
              customerId:
                existingSale.customerId,
  invoiceNo:
  existingSale.invoiceNo,
              customerName:
                existingSale.customerName,

              customerPhone:
                existingSale.customerPhone,

              totalAmount:
                difference,

              paymentMethod:
                "STORE_CREDIT",

              transactionType:
                "store_credit",

              referenceType:
                "sale_edit_credit",

              referenceId:
                existingSale._id,

              notes:
                "Invoice adjusted using store credit",

              remainingDueAfter: 0,

              remainingCreditAfter,

              createdBy:
                req.user.id,
            },
          ],
          { session }
        );
      }
    }

    // =====================================================
    // INVOICE REDUCED
    // =====================================================

    else if (difference < 0) {

      const refundAmount =
        Math.abs(difference);

      // =========================================
      // REFUND CUSTOMER
      // =========================================

      if (
        adjustmentType ===
        "refund"
      ) {

        paidAmount =
          Math.max(
            0,
            Number(
              oldPaidAmount
            ) - refundAmount
          );

        paymentStatus =
          paidAmount <= 0
            ? "Unpaid"
            : "Partial";

        await Payment.create(
          [
            {
             
              customerId:
                existingSale.customerId,
 invoiceNo:
  existingSale.invoiceNo,
              customerName:
                existingSale.customerName,

              customerPhone:
                existingSale.customerPhone,

              totalAmount:
                refundAmount,

              paymentMethod:
                adjustmentPaymentMethod
                  ? adjustmentPaymentMethod
                      .charAt(0)
                      .toUpperCase() +
                    adjustmentPaymentMethod
                      .slice(1)
                      .toLowerCase()
                  : "Cash",

              transactionType:
                "refund",

              referenceType:
                "sale_edit_refund",

              referenceId:
                existingSale._id,

              notes:
                "Invoice reduced and refunded",

              createdBy:
                req.user.id,
            },
          ],
          { session }
        );
      }

      // =========================================
      // STORE CREDIT
      // =========================================

      else if (
        adjustmentType ===
        "store_credit"
      ) {

        await StoreCredit.create(
          [
            {
              customerId:
                existingSale.customerId,

              amount:
                refundAmount,

              remainingAmount:
                refundAmount,

              reason:
                "Sale edit adjustment",

              createdBy:
                req.user.id,
            },
          ],
          { session }
        );

        await Payment.create(
          [
            {
              customerId:
                existingSale.customerId,
              invoiceNo:
  existingSale.invoiceNo,

              customerName:
                existingSale.customerName,

              customerPhone:
                existingSale.customerPhone,

              totalAmount:
                refundAmount,

              paymentMethod:
                "STORE_CREDIT",

              transactionType:
                "store_credit",

              referenceType:
                "sale_edit_credit",

              referenceId:
                existingSale._id,

              notes:
                "Invoice reduced and converted to store credit",

              createdBy:
                req.user.id,
            },
          ],
          { session }
        );
      }
    }

    // =====================================================
    // UPDATE SALE
    // =====================================================

    existingSale.items =
      processedItems;

    existingSale.customerName =
      customerDetails.name;

    existingSale.billedTo =
      customerDetails.name;

    existingSale.customerPhone =
      customerDetails.phone;

    existingSale.customerEmail =
      customerDetails.email;

    existingSale.customerAddress =
      customerDetails.address;

    existingSale.customerGSTIN =
      customerDetails.gstin;

    existingSale.subtotal =
      subtotal;

    existingSale.totalCGST =
      totalCGST;

    existingSale.totalSGST =
      totalSGST;

    existingSale.totalGST =
      totalGST;

    existingSale.grandTotal =
      grandTotal;

    existingSale.totalQuantity =
      totalQuantity;

    existingSale.paidAmount =
      paidAmount;

    existingSale.storeCreditUsed =
      storeCreditUsed;

    existingSale.paymentStatus =
      paymentStatus;

    existingSale.paymentMethod =
      paymentDetails?.method ||
      existingSale.paymentMethod;

    existingSale.notes =
      notes !== undefined
        ? notes
        : existingSale.notes;

    existingSale.updatedAt =
      new Date();

    existingSale.updatedBy =
      req.user.id;

    // IMPORTANT
    // PRE SAVE HOOK CALCULATES:
    // dueAmount
    // netSale
    // etc

    await existingSale.save({
      session,
    });

    const updatedSale =
      await Sale.findById(
        existingSale._id
      ).populate(
        "items.productId"
      );

    await session.commitTransaction();

    res.status(200).json({
      success: true,
      message:
        "Sale updated successfully",
      sale: updatedSale,
    });

  } catch (error) {

    await session.abortTransaction();

    console.error(
      "Update sale error:",
      error
    );

    res.status(500).json({
      success: false,
      message:
        error.message ||
        "Failed to update sale",
    });

  } finally {

    session.endSession();
  }
};

// Update Sale Status
export const updateSaleStatus = async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;

    // Validate status
    const validStatuses = ["Confirmed", "Draft", "Cancelled", "Returned"];
    if (!validStatuses.includes(status)) {
      return res.status(400).json({
        success: false,
        message: `Invalid status. Must be one of: ${validStatuses.join(", ")}`,
      });
    }

    const sale = await Sale.findById(id);

    if (!sale) {
      return res.status(404).json({
        success: false,
        message: "Sale not found",
      });
    }

    // Check authorization
    if (sale.createdBy.toString() !== req.user.id) {
      return res.status(403).json({
        success: false,
        message: "Not authorized to update this sale",
      });
    }

    // Update status
    sale.status = status;
    sale.updatedAt = new Date();
    await sale.save();

    res.json({
      success: true,
      message: `Sale status updated to ${status}`,
      data: sale,
    });
  } catch (error) {
    console.error("Update sale status error:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Partial Update Sale
export const partialUpdateSale = async (req, res) => {
  try {
    const { id } = req.params;
    const { customerDetails, paymentDetails, notes, status } = req.body;

    const sale = await Sale.findById(id);

    if (!sale) {
      return res.status(404).json({
        success: false,
        message: "Sale not found",
      });
    }

    // Check authorization
    if (sale.createdBy.toString() !== req.user.id) {
      return res.status(403).json({
        success: false,
        message: "Not authorized to update this sale",
      });
    }

    // Update customer details if provided
    if (customerDetails) {
      if (customerDetails.name) sale.customerName = customerDetails.name;
      if (customerDetails.phone) sale.customerPhone = customerDetails.phone;
      if (customerDetails.email) sale.customerEmail = customerDetails.email;
      if (customerDetails.address)
        sale.customerAddress = customerDetails.address;
      if (customerDetails.gstin) sale.customerGSTIN = customerDetails.gstin;
    }

    // Update payment details if provided
    if (paymentDetails) {
      if (paymentDetails.status) {
        sale.paymentStatus = paymentDetails.status;

        if (paymentDetails.status === "Paid") {
          sale.paidAmount = sale.grandTotal;
        } else if (paymentDetails.status === "Unpaid") {
          sale.paidAmount = 0;
        } else if (
          paymentDetails.status === "Partial" &&
          paymentDetails.paidAmount
        ) {
          sale.paidAmount = paymentDetails.paidAmount;
        }

        sale.dueAmount = sale.grandTotal - sale.paidAmount;
      }

      if (paymentDetails.method) {
        sale.paymentMethod = paymentDetails.method;
      }
    }

    // Update notes if provided
    if (notes !== undefined) {
      sale.notes = notes;
    }

    // Update status if provided
    if (status) {
      const validStatuses = ["Confirmed", "Draft", "Cancelled", "Returned"];
      if (!validStatuses.includes(status)) {
        return res.status(400).json({
          success: false,
          message: `Invalid status. Must be one of: ${validStatuses.join(
            ", "
          )}`,
        });
      }
      sale.status = status;
    }

    sale.updatedAt = new Date();
    await sale.save();

    res.json({
      success: true,
      message: "Sale updated successfully",
      data: sale,
    });
  } catch (error) {
    console.error("Partial update sale error:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Delete Sale (Permanently remove and restore stock)
export const deleteSale = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { id } = req.params;

    const sale = await Sale.findById(id).session(session);

    if (!sale) {
      await session.abortTransaction();
      return res.status(404).json({
        success: false,
        message: "Sale not found",
      });
    }

    // Check authorization
    if (sale.createdBy.toString() !== req.user.id) {
      await session.abortTransaction();
      return res.status(403).json({
        success: false,
        message: "Not authorized to delete this sale",
      });
    }

    // Restore stock for all items
    for (const item of sale.items) {
      await Product.findByIdAndUpdate(
        item.productId,
        { $inc: { stock: item.quantity } },
        { session }
      );
    }

    // Delete the sale
    await Sale.findByIdAndDelete(id).session(session);

    await session.commitTransaction();

    res.json({
      success: true,
      message: "Sale deleted successfully and stock restored",
      data: {
        deletedSaleId: id,
        itemsRestored: sale.items.length,
        stockRestored: true,
      },
    });
  } catch (error) {
    await session.abortTransaction();
    console.error("Delete sale error:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  } finally {
    session.endSession();
  }
};
export const exportSalesPreview = async (req, res) => {
  try {
    const userId = req.user.id;
    const { range, month, quarter, finYear } = req.query;

    let startDate, endDate;

    if (range === "month" && month) {
      const y = new Date().getFullYear();
      startDate = new Date(y, month - 1, 1);
      endDate = new Date(y, month, 0, 23, 59, 59);
    }

    if (range === "quarter" && quarter) {
      const y = new Date().getFullYear();
      const map = { 1: [3, 5], 2: [6, 8], 3: [9, 11], 4: [0, 2] };
      const [s, e] = map[quarter];
      startDate = new Date(y, s, 1);
      endDate = new Date(y, e + 1, 0, 23, 59, 59);
    }

    if (range === "year" && finYear) {
      const parts = finYear.split("-");
      const fyStart = parseInt(parts[0]);
      const fyEnd = parseInt("20" + parts[1]);

      startDate = new Date(fyStart, 3, 1);
      endDate = new Date(fyEnd, 2, 31, 23, 59, 59);
    }

    if (!startDate) startDate = new Date(2000, 0, 1);
    if (!endDate) endDate = new Date();

    const results = await Sale.find(
      {
        createdBy: userId,
        invoiceDate: { $gte: startDate, $lte: endDate },
      },
      `
      invoiceNo
      invoiceDate
      customerName
      billedTo
      grandTotal
      paymentStatus
      paidAmount
      dueAmount
      status
      cancelledAt
      `
    ).sort({ invoiceDate: -1 });

    const data = results.map((s) => ({
      ...s.toObject(),

      /// ✅ Correct pending calculation
      pendingAmount:
        s.status === "Cancelled"
          ? 0
          : Math.max(Number(s.dueAmount || 0), 0),
    }));

    res.json({
      success: true,
      count: data.length,
      data,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({
      success: false,
      message: "Internal Server Error",
    });
  }
};

export const createSaleReturn = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { id } = req.params;
    const { items, reason, refundType, refundMethod, customerId } = req.body;

    const sale = await Sale.findById(id).session(session);

    if (!sale) throw new Error("Original sale not found");

    if (sale.createdBy.toString() !== req.user.id) {
      throw new Error("Not authorized");
    }

    if (sale.status === "Returned") {
      throw new Error("Sale already fully returned");
    }

    if (!items || items.length === 0) {
      throw new Error("At least one return item required");
    }

    if (!refundType) {
      throw new Error("Refund type is required");
    }

    if (refundType === "refund" && !refundMethod) {
      throw new Error("Refund method required");
    }

    if (refundType === "store_credit" && !customerId && !sale.customerId) {
      throw new Error("Customer required for store credit");
    }

    // --------------------------------------------------
    // Resolve Customer
    // --------------------------------------------------

    let finalCustomerId = customerId || sale.customerId || null;

    let customer = null;
    let customerName = sale.customerName;
    let customerPhone = sale.customerPhone;

    if (finalCustomerId) {
      customer = await Customer.findById(finalCustomerId).session(session);

      if (customer) {
        customerName = customer.name;
        customerPhone = customer.phone;
      }
    }

    // --------------------------------------------------
    // Attach customer to sale if it was walk-in sale
    // --------------------------------------------------

    if (!sale.customerId && customer) {
      sale.customerId = customer._id;
      sale.customerName = customer.name;
      sale.customerPhone = customer.phone;
    }

    // --------------------------------------------------
    // Process Return Items
    // --------------------------------------------------

    let processedReturnItems = [];
    let totalReturnAmount = 0;

    for (const returnItem of items) {
      const originalItem = sale.items.find(
        item => item.productId.toString() === returnItem.productId
      );

      if (!originalItem) {
        throw new Error("Product not found in original sale");
      }

      const returnQty = parseFloat(returnItem.quantity);

      if (isNaN(returnQty) || returnQty <= 0) {
        throw new Error("Invalid return quantity");
      }

      const remainingQty = parseFloat(
        (originalItem.quantity - originalItem.returnedQuantity).toFixed(3)
      );

      if (returnQty > remainingQty) {
        throw new Error(
          `Return exceeds remaining quantity. Remaining: ${remainingQty} ${originalItem.unit}`
        );
      }

      const basePerUnit = originalItem.costRate;

      const cgstRate = originalItem.cgstRate || 0;
      const sgstRate = originalItem.sgstRate || 0;

      const baseAmount = parseFloat((basePerUnit * returnQty).toFixed(2));

      const cgstAmount = parseFloat((baseAmount * (cgstRate / 100)).toFixed(2));
      const sgstAmount = parseFloat((baseAmount * (sgstRate / 100)).toFixed(2));

      const totalAmount = parseFloat(
        (baseAmount + cgstAmount + sgstAmount).toFixed(2)
      );

      totalReturnAmount += totalAmount;

      processedReturnItems.push({
        productId: originalItem.productId,
        description: originalItem.description,
        quantity: returnQty,
        unit: originalItem.unit,

        rate: basePerUnit,

        cgstRate,
        sgstRate,
        cgstAmount,
        sgstAmount,

        baseAmount,
        returnAmount: totalAmount,
      }); 

      originalItem.returnedQuantity = parseFloat(
        (originalItem.returnedQuantity + returnQty).toFixed(3)
      );

      sale.markModified("items");

      await Product.updateOne(
        { _id: originalItem.productId },
        { $inc: { stock: returnQty } },
        { session }
      );
    }

    // --------------------------------------------------
    // Adjust Due
    // --------------------------------------------------

    let adjustedAgainstDue = 0;
    let refundAmount = 0;

    const previousDue = sale.dueAmount || 0;

    if (totalReturnAmount <= previousDue) {
      adjustedAgainstDue = totalReturnAmount;
      sale.dueAmount = parseFloat(
        (previousDue - totalReturnAmount).toFixed(2)
      );
    } else {
      adjustedAgainstDue = previousDue;
      refundAmount = parseFloat(
        (totalReturnAmount - previousDue).toFixed(2)
      );
      sale.dueAmount = 0;
    }

    // --------------------------------------------------
    // Update Sale Totals
    // --------------------------------------------------

    sale.totalReturnedAmount = parseFloat(
      ((sale.totalReturnedAmount || 0) + totalReturnAmount).toFixed(2)
    );

    const payableAmount =
      sale.grandTotal -
      sale.totalReturnedAmount -
      (sale.storeCreditUsed || 0);

    if (sale.paidAmount >= payableAmount) {
      sale.paymentStatus = "Paid";
    } else if (sale.paidAmount === 0) {
      sale.paymentStatus = "Unpaid";
    } else {
      sale.paymentStatus = "Partial";
    }

    // --------------------------------------------------
    // Create Sale Return
    // --------------------------------------------------

    const saleReturn = new SaleReturn({
      originalSale: sale._id,
      saleId: sale._id,
      originalInvoiceNo: sale.invoiceNo,

      businessName: sale.businessName,
      businessAddress: sale.businessAddress,
      businessState: sale.businessState,
      businessDescription: sale.businessDescription,
      gstin: sale.gstin,

      customerId: finalCustomerId,
      customerName: sale.customerName,
      customerPhone: sale.customerPhone,
      customerEmail: sale.customerEmail,
      customerAddress: sale.customerAddress,
      customerGSTIN: sale.customerGSTIN,

      invoiceDate: sale.invoiceDate,
      paymentMethod: sale.paymentMethod,

      items: processedReturnItems,
      totalReturnAmount,
      reason,
      refundType,
      refundMethod,
      refundStatus: "Processed",
      adjustedAgainstDue,
      refundAmount,
      storeCreditCreated: refundType === "store_credit",

      createdBy: req.user.id
    });

    await saleReturn.save({ session });

    // --------------------------------------------------
    // Check Fully Returned
    // --------------------------------------------------

    const allItemsReturned = sale.items.every(
      item =>
        parseFloat(item.returnedQuantity.toFixed(3)) >=
        parseFloat(item.quantity.toFixed(3))
    );

    if (allItemsReturned) {
      sale.status = "Returned";
      sale.isPartiallyReturned = false;
      sale.returnedAt = new Date();
      sale.returnedBy = req.user.id;
    } else {
      sale.isPartiallyReturned = true;
    }

    sale.returnReason = reason || sale.returnReason;

    await sale.save({ session });

    // --------------------------------------------------
    // Create Store Credit
    // --------------------------------------------------

    let createdStoreCredit = null;

    if (customerId && sale.customerId && customerId !== sale.customerId.toString()) {
      throw new Error("Return customer must match original sale customer");
    }

    if (refundType === "refund" && refundAmount > 0 && finalCustomerId) {
      await Payment.create(
        [{
          customerId: finalCustomerId,
          customerName,
          customerPhone,
          totalAmount: refundAmount,
          paymentMethod: refundMethod,
          transactionType: "refund",
          referenceId: saleReturn._id,
          referenceType: "refund",
          createdBy: req.user.id
        }],
        { session }
      );
    }

    if (refundType === "store_credit" && refundAmount > 0 && finalCustomerId) {

      createdStoreCredit = new StoreCredit({
        customerId: finalCustomerId,
        customerName,
        customerPhone,
        originalSale: sale._id,
        returnId: saleReturn._id,
        creditAmount: refundAmount,
        remainingAmount: refundAmount,
        createdBy: req.user.id
      });

      await createdStoreCredit.save({ session });

      await Payment.create(
        [{
          customerId: finalCustomerId,
          customerName,
          customerPhone,
          totalAmount: refundAmount,
          paymentMethod: "STORE_CREDIT",
          transactionType: "store_credit",
          referenceId: saleReturn._id,
          referenceType: "credit_added",
          createdBy: req.user.id
        }],
        { session }
      );
    }

    await session.commitTransaction();
console.log("Saving return for sale:", sale._id);
    return res.status(201).json({
      success: true,
      message: "Return processed successfully",
      data: {
        return: saleReturn,
        sale,
        storeCredit: createdStoreCredit
      }
    });

  } catch (error) {
    await session.abortTransaction();

    return res.status(400).json({
      success: false,
      message: error.message
    });

  } finally {
    session.endSession();
  }
};

export const getSaleReturns = async (req, res) => {
  try {
    const { id } = req.params;

    const saleObjectId = new mongoose.Types.ObjectId(id);

    const returns = await SaleReturn.find({
      originalSale: saleObjectId,
      createdBy: req.user.id
    })
    .sort({ createdAt: -1 });

    
    console.log("Sale Returns Found:", returns.length);

    res.json({
      success: true,
      data: returns
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const getCustomerReturns = async (req, res) => {
  try {
    const { customerId } = req.params;

    const returns = await SaleReturn.find({
      customerId: customerId,
      createdBy: req.user.id
    })
    .sort({ createdAt: -1 });

    console.log("Customer Returns:", returns.length);

    res.json({
      success: true,
      data: returns
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const getReturnById = async (req, res) => {
  try {
    const { returnId } = req.params;

    const saleReturn = await SaleReturn.findById(returnId);

    if (!saleReturn) {
      return res.status(404).json({
        success: false,
        message: "Return not found",
      });
    }

    res.status(200).json({
      success: true,
      data: saleReturn,
    });
  } catch (error) {
    console.error("Get return by id error:", error);

    res.status(500).json({
      success: false,
      message: "Server error",
    });
  }
};