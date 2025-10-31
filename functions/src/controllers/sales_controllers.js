// controllers/saleController.js
import { Product } from "../models/product_models.js";
import { Sale } from "../models/sales_model.js";
import mongoose from "mongoose";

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

// Create Sale/Invoice with Inventory Reduction
// controllers/saleController.js - FIX stock vs quantity issue

export const createSale = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const {
      billedTo,
      items,
      customerDetails,
      shippingDetails,
      bankDetails,
      paymentDetails,
      businessDetails,
    } = req.body;

    if (!items || items.length === 0) {
      throw new Error("At least one product is required");
    }

    let totalQuantity = 0;
    let subtotal = 0;
    let totalCGST = 0;
    let totalSGST = 0;
    let totalGST = 0;
    let processedItems = [];

    for (let i = 0; i < items.length; i++) {
      const item = items[i];

      const product = await Product.findById(item.productId).session(session);

      if (!product) {
        throw new Error(`Product with ID ${item.productId} not found`);
      }

      // ✅ FIX: Use product.stock instead of product.quantity
      if (product.stock < item.quantity) {
        throw new Error(
          `Insufficient stock for ${product.name}. Available: ${product.stock}, Required: ${item.quantity}`
        );
      }

      const sellingPrice = item.sellingPrice || product.price;
      const costAmount = item.quantity * sellingPrice;
      const cgstAmount = (costAmount * product.cgst) / 100;
      const sgstAmount = (costAmount * product.sgst) / 100;
      const totalGstForItem = cgstAmount + sgstAmount;
      const itemTotal = costAmount + totalGstForItem;

      processedItems.push({
        srNo: i + 1,
        description: item.description || product.name,
        hsnSacCode: product.code,
        size: item.size || "",
        quantity: item.quantity,
        unit: product.unit,
        costRate: sellingPrice,
        costAmount: parseFloat(costAmount.toFixed(2)),
        sgstRate: product.sgst,
        sgstAmount: parseFloat(sgstAmount.toFixed(2)),
        cgstRate: product.cgst,
        cgstAmount: parseFloat(cgstAmount.toFixed(2)),
        totalGst: parseFloat(totalGstForItem.toFixed(2)),
        amount: parseFloat(itemTotal.toFixed(2)),
        productId: product._id,
      });

      totalQuantity += item.quantity;
      subtotal += costAmount;
      totalCGST += cgstAmount;
      totalSGST += sgstAmount;
      totalGST += totalGstForItem;

      // ✅ FIX: Reduce product.stock instead of product.quantity
      product.stock -= item.quantity;
      await product.save({ session });
    }

    const grandTotal = subtotal + totalGST;
    const taxableAmount = processedItems.reduce(
      (sum, item) => sum + item.costAmount,
      0
    );

    // ✅ FIX: Get userId properly
    const userId = req.user?._id || new mongoose.Types.ObjectId();

    const sale = new Sale({
      businessName: businessDetails?.name || "Your Business Name",
      businessAddress: businessDetails?.address || "",
      gstin: businessDetails?.gstin || "",
      billedTo,
      customerName: customerDetails?.name || billedTo,
      customerPhone: customerDetails?.phone || "",
      customerEmail: customerDetails?.email || "",
      customerGSTIN: customerDetails?.gstin || "",
      customerAddress: customerDetails?.address || "",
      shippedTo: shippingDetails?.shippedTo || "",
      shippingAddress: shippingDetails?.address || "",
      partyPAN: customerDetails?.pan || "",
      partyMobileNo: customerDetails?.mobile || customerDetails?.phone || "",
      placeOfSupply: req.body.placeOfSupply || "Punjab (03)",
      reverseCharge: req.body.reverseCharge || "N",
      items: processedItems,
      subtotal: parseFloat(subtotal.toFixed(2)),
      totalCGST: parseFloat(totalCGST.toFixed(2)),
      totalSGST: parseFloat(totalSGST.toFixed(2)),
      totalGST: parseFloat(totalGST.toFixed(2)),
      grandTotal: parseFloat(grandTotal.toFixed(2)),
      totalQuantity,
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
        bankName: "HDFC BANK",
        branch: "THE MALL ROAD",
        accountNumber: "01152000003933",
        ifscCode: "HDFC0000115",
      },
      termsAndConditions: [
        "E & O.E",
        "Goods once sold will not be taken back.",
        "Interest @ 18% p.a. will be charged if the payment is not made within the stipulated time.",
        "Subject to 'Amritsar' Jurisdiction only.",
      ],
      paymentStatus: paymentDetails?.status || "Unpaid",
      paidAmount: paymentDetails?.paidAmount || 0,
      paymentMethod: paymentDetails?.method || "",
      paymentDate: paymentDetails?.date || null,
      authorizedSignatory: req.body.authorizedSignatory || "Narinder Singh",
      createdBy: userId,
      notes: req.body.notes || "",
    });

    await sale.save({ session });
    await session.commitTransaction();
    session.endSession();

    res.status(201).json({
      success: true,
      message: "Sale created successfully and inventory updated",
      data: sale,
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

// Get all sales with filters and pagination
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

    const query = { createdBy: req.user._id };

    if (status) query.status = status;
    if (paymentStatus) query.paymentStatus = paymentStatus;

    // Date range filter
    if (startDate || endDate) {
      query.invoiceDate = {};
      if (startDate) query.invoiceDate.$gte = new Date(startDate);
      if (endDate) query.invoiceDate.$lte = new Date(endDate);
    }

    // Search by invoice number or customer name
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

    // Check if user owns this sale
    if (sale.createdBy._id.toString() !== req.user._id.toString()) {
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
      createdBy: req.user._id,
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
    const { paidAmount, paymentMethod, paymentDate, paymentStatus } = req.body;

    const sale = await Sale.findOne({
      _id: req.params.id,
      createdBy: req.user._id,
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

    sale.paidAmount = paidAmount;
    sale.paymentMethod = paymentMethod;
    sale.paymentDate = paymentDate;
    sale.dueAmount = sale.grandTotal - paidAmount;

    // Auto-update payment status based on amount
    if (paidAmount === 0) {
      sale.paymentStatus = "Unpaid";
    } else if (paidAmount >= sale.grandTotal) {
      sale.paymentStatus = "Paid";
    } else {
      sale.paymentStatus = "Partial";
    }

    sale.updatedBy = req.user._id;
    await sale.save();

    res.json({
      success: true,
      message: "Payment updated successfully",
      data: sale,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Cancel sale and restore inventory
export const cancelSale = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const sale = await Sale.findOne({
      _id: req.params.id,
      createdBy: req.user._id,
    }).session(session);

    if (!sale) {
      throw new Error("Sale not found");
    }

    if (sale.status === "Cancelled") {
      throw new Error("Sale is already cancelled");
    }

    // Restore product stock
    for (const item of sale.items) {
      const product = await Product.findById(item.productId).session(session);
      if (product) {
        product.stock += item.quantity;
        await product.save({ session });
      }
    }

    // Update sale status
    sale.status = "Cancelled";
    sale.updatedBy = req.user._id;
    await sale.save({ session });

    await session.commitTransaction();
    session.endSession();

    res.json({
      success: true,
      message: "Sale cancelled and inventory restored",
      data: sale,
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

// Get sales summary/report
export const getSalesSummary = async (req, res) => {
  try {
    const { startDate, endDate } = req.query;

    const matchQuery = {
      createdBy: req.user._id,
      status: { $ne: "Cancelled" },
    };

    if (startDate || endDate) {
      matchQuery.invoiceDate = {};
      if (startDate) matchQuery.invoiceDate.$gte = new Date(startDate);
      if (endDate) matchQuery.invoiceDate.$lte = new Date(endDate);
    }

    const summary = await Sale.aggregate([
      { $match: matchQuery },
      {
        $group: {
          _id: null, // Group all matching documents together
          totalSales: { $sum: 1 }, // Count total invoices
          totalRevenue: { $sum: "$grandTotal" }, // Sum of all grandTotals
          totalPaid: { $sum: "$paidAmount" }, // Sum of all payments received
          totalDue: { $sum: "$dueAmount" }, // Sum of all pending amounts
          totalQuantitySold: { $sum: "$totalQuantity" }, // Total items sold
          totalTaxCollected: { $sum: "$totalGST" }, // Total GST collected
        },
      },
    ]);

    const paymentStatusBreakdown = await Sale.aggregate([
      { $match: matchQuery },
      {
        $group: {
          _id: "$paymentStatus",
          count: { $sum: 1 },
          amount: { $sum: "$grandTotal" },
        },
      },
    ]);

    const topProducts = await Sale.aggregate([
      { $match: matchQuery },
      { $unwind: "$items" },
      {
        $group: {
          _id: "$items.productId",
          productName: { $first: "$items.description" },
          totalQuantity: { $sum: "$items.quantity" },
          totalRevenue: { $sum: "$items.amount" },
        },
      },
      { $sort: { totalRevenue: -1 } },
      { $limit: 10 },
    ]);

    res.json({
      success: true,
      data: {
        summary: summary[0] || {
          totalSales: 0,
          totalRevenue: 0,
          totalPaid: 0,
          totalDue: 0,
          totalQuantitySold: 0,
          totalTaxCollected: 0,
        },
        paymentStatusBreakdown,
        topProducts,
      },
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Get recent sales (last 10)
export const getRecentSales = async (req, res) => {
  try {
    const sales = await Sale.find({
      createdBy: req.user._id,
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
