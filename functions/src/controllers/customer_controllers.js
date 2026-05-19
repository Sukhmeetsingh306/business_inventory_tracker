import mongoose from "mongoose";
import { getNextInvoiceNumber } from "../utils/invoice_counter.js";
import { Sale } from "../models/sales_model.js";
import { Customer } from "../models/customer_models.js";
import { StoreCredit } from "../models/store_credit_models.js";
import { Payment } from "../models/payment_model.js";
import { SaleReturn } from "../models/sale_return_models.js";

const normalize = (value) => {
  return value === "" || value === undefined ? null : value;
};

export const getOrCreateCustomer = async (req, res) => {
  const { name, phone } = req.body;
  let customer = await Customer.findOne({
    phone,
    createdBy: req.user.id
  });
  if (!customer) {
    customer = await Customer.create({
      name,
      phone,
      createdBy: req.user.id
    });
  }
  res.json({
    success: true,
    customer
  });
};

export const createCustomer = async (req, res) => {
  try {
    let {
      name,
      phone,
      email,
      panNumber,
      gstNumber,
      addressComponents,
      address,
      notes
    } = req.body;

    // ✅ Normalize optional fields
    email = normalize(email);
    panNumber = normalize(panNumber);
    gstNumber = normalize(gstNumber);
    address = normalize(address);

    // If addressComponents is empty object → null
    if (
      !addressComponents ||
      Object.values(addressComponents).every(v => !v)
    ) {
      addressComponents = null;
    }

    const existing = await Customer.findOne({
      phone,
      createdBy: req.user.id
    });

    if (existing) {
      return res.status(400).json({
        success: false,
        message: "Customer already exists"
      });
    }

    const customer = await Customer.create({
      name,
      phone,
      email,
      panNumber,
      gstNumber,
      addressComponents,
      address,
      notes,
      createdBy: req.user.id
    });

    res.status(201).json({
      success: true,
      customer
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const getCustomerStoreCredit = async (req, res) => {
  try {
    const { id } = req.params;
    const sale = await Sale.findById(id);
    if (!sale) {
      return res.status(404).json({
        success: false,
        message: "Sale not found"
      });
    }
    const credits = await StoreCredit.find({
      customerId: sale.customerId,
      createdBy: req.user.id,
      remainingAmount: { $gt: 0 }
    })
      .populate("originalSale", "invoiceNo grandTotal invoiceDate")
      .populate("returnId", "returnInvoiceNo totalReturnAmount")
      .sort({ createdAt: 1 });
    const totalCredit = credits.reduce(
      (sum, credit) => sum + credit.remainingAmount,
      0
    );
    res.status(200).json({
      success: true,
      customerName: sale.customerName,
      totalCredit,
      totalCredits: credits.length,
      credits
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const receiveCustomerPayment = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { customerId, amount, paymentMethod } = req.body;
    const amountNum = Number(amount);

    if (!amountNum || amountNum <= 0) {
      throw new Error("Invalid payment amount");
    }

    // Validate Customer First
    const customer = await Customer.findById(customerId).session(session);
    if (!customer) {
      throw new Error("Customer not found");
    }
    let remainingAmount = amountNum;
    const sales = await Sale.find({
      customerId,
      createdBy: req.user.id,
      dueAmount: { $gt: 0 },
      status: "Confirmed"
    })
      .sort({ invoiceDate: 1 })
      .session(session);
    if (!sales.length) {
      throw new Error("No due invoices found");
    }
    const allocations = [];
    for (const sale of sales) {
      if (remainingAmount <= 0) break;
      const due = sale.dueAmount;
      const allocated = Math.min(due, remainingAmount);
      sale.paidAmount += allocated;
      sale.dueAmount -= allocated;
      sale.paymentStatus = sale.dueAmount === 0 ? "Paid" : "Partial";
      await sale.save({ session });
      allocations.push({
        saleId: sale._id,
        invoiceNo: sale.invoiceNo,
        amountAllocated: allocated
      });
      remainingAmount -= allocated;
    }

    const totalDueAfter = await Sale.aggregate([
      {
        $match: {
          customerId: customer._id,
          createdBy: new mongoose.Types.ObjectId(req.user.id)
        }
      },
      {
        $group: {
          _id: null,
          total: { $sum: "$dueAmount" }
        }
      }
    ]).session(session);  

    const remainingDueAfter = totalDueAfter[0]?.total || 0;

    const payment = await Payment.create([
      {
        customerId: customer._id,
        customerName: customer.name,
        customerPhone: customer.phone,

        totalAmount: amountNum,
        paymentMethod,
        allocations,

        transactionType: "payment",
        referenceType: "payment",

        /// 🔥 ADD THESE
        remainingDueAfter,
        remainingCreditAfter: 0,

        createdBy: req.user.id
      }
    ], { session });
    await session.commitTransaction();
    res.json({
      success: true,
      payment,
      remainingUnallocated: remainingAmount
    });
  } catch (error) {
    await session.abortTransaction();
    res.status(400).json({
      success: false,
      message: error.message
    });
  } finally {
    session.endSession();
  }
};

export const getCustomerAccount = async (req, res) => {
  try {
    const { id } = req.params;

    const customer = await Customer.findOne({
      _id: id,
      createdBy: req.user.id
    });

    if (!customer) {
      return res.status(404).json({
        success: false,
        message: "Customer not found"
      });
    }

    const sales = await Sale.find({
      customerId: id,
      createdBy: req.user.id
    })
    .populate("items.productId", "name code companyName")
    .sort({ createdAt: -1 });

    const returns = await SaleReturn.find({
      customerId: id,
      createdBy: req.user.id
    })
    .populate("originalSale", "invoiceNo grandTotal invoiceDate")
    .sort({ createdAt: -1 });

    const credits = await StoreCredit.find({
      customerId: id,
      createdBy: req.user.id
    })
    .populate("originalSale", "invoiceNo grandTotal")
    .populate("returnId", "returnInvoiceNo")
    .sort({ createdAt: -1 });

    const payments = await Payment.find({
      customerId: id,
      createdBy: req.user.id
    }).sort({ createdAt: -1 });

    const salesDue = sales.reduce(
      (sum, sale) => sum + (sale.dueAmount || 0),
      0
    );

    const manualDue = payments
      .filter(
        (p) => p.transactionType === "due"
      )
      .reduce(
        (sum, p) => sum + (p.totalAmount || 0),
        0
      );

      const manualDuePayments = payments
      .filter(
        (p) =>
          p.transactionType === "payment" &&
          p.referenceType === "payment" &&
          p.allocations?.length === 0
      )
      .reduce(
        (sum, p) => sum + (p.totalAmount || 0),
        0
      );

    const totalDue =
      salesDue + manualDue - manualDuePayments;

    const totalCredit = credits.reduce(
      (sum, credit) => sum + (credit.remainingAmount || 0),
      0
    );

    res.json({
      success: true,
      customer,
      totalDue,
      totalCredit,
      sales,
      returns,
      credits,
      payments
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const getCustomersList = async (req, res) => {
  try {
    const customers = await Customer.find({
      createdBy: req.user.id
    }).sort({ createdAt: -1 });

    const customerIds = customers.map(c => c._id);

        // 🔹 Aggregate sales due
    const salesAgg = await Sale.aggregate([
      {
        $match: {
          customerId: { $in: customerIds },
          createdBy: new mongoose.Types.ObjectId(
            req.user.id
          ),
          status: "Confirmed",
        },
      },
      {
        $group: {
          _id: "$customerId",

          salesDue: {
            $sum: "$dueAmount",
          },
        },
      },
    ]);

    // 🔹 Aggregate manual due
    const manualDueAgg =
        await Payment.aggregate([
          {
            $match: {
              customerId: {
                $in: customerIds,
              },

              createdBy:
                  new mongoose.Types.ObjectId(
                    req.user.id
                  ),

              transactionType: "due",
          },
        },

        {
          $group: {
            _id: "$customerId",

            manualDue: {
              $sum: "$totalAmount",
            },
          },
        },
      ]);

// 🔹 Aggregate manual due payments
    const manualPaymentAgg =
    await Payment.aggregate([
      {
        $match: {
          customerId: {
            $in: customerIds,
          },

          createdBy:
              new mongoose.Types.ObjectId(
                req.user.id
              ),
          transactionType: "payment",
          referenceType: "payment",
          allocations: {
            $size: 0,
          }
        },
      },

      {
        $group: {
          _id: "$customerId",

          manualPaid: {
            $sum: "$totalAmount",
          },
        },
      },
    ]);

    // 🔹 Aggregate credits
    const creditAgg = await StoreCredit.aggregate([
      {
        $match: {
          customerId: { $in: customerIds },
          createdBy: new mongoose.Types.ObjectId(req.user.id)
        }
      },
      {
        $group: {
          _id: "$customerId",
          totalCredit: { $sum: "$remainingAmount" }
        }
      }
    ]);

    const salesMap = {};
    salesAgg.forEach((s) => {
      salesMap[s._id.toString()] = {
        salesDue: s.salesDue || 0,
      };
    });

    const manualDueMap = {};

    manualDueAgg.forEach((d) => {
      manualDueMap[d._id.toString()] =
          d.manualDue || 0;
    });

    const manualPaymentMap = {};

    manualPaymentAgg.forEach((p) => {
      manualPaymentMap[p._id.toString()] =
          p.manualPaid || 0;
    });

    const creditMap = {};
    creditAgg.forEach(c => {
      creditMap[c._id.toString()] = c.totalCredit;
    });

    // 🔹 Final response
    const result = customers.map(c => {
      const salesData =
          salesMap[c._id.toString()] || {};

      const salesDue =
          salesData.salesDue || 0;

      const manualDue =
          manualDueMap[c._id.toString()] || 0;

      const manualPaid =
          manualPaymentMap[c._id.toString()] || 0;

      const totalDue =
          salesDue +
          manualDue -
              manualPaid;
      const totalCredit = creditMap[c._id.toString()] || 0;

      return {
        _id: c._id,
        name: c.name,
        phone: c.phone,
        totalDue,
        totalCredit,
        netBalance: totalCredit - totalDue
      };
    });

    res.json({
      success: true,
      customers: result
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const updateCustomer = async (req, res) => {
  try {
    const { id } = req.params;

    let {
      name,
      phone,
      email,
      panNumber,
      gstNumber,
      addressComponents,
      address,
      notes
    } = req.body;

    // ✅ Normalize function
    const normalize = (value) =>
      value === "" || value === undefined ? null : value;

    email = normalize(email);
    panNumber = normalize(panNumber);
    gstNumber = normalize(gstNumber);
    address = normalize(address);

    if (
      !addressComponents ||
      Object.values(addressComponents).every(v => !v)
    ) {
      addressComponents = null;
    }

    // 🔍 Get existing customer
    const existingCustomer = await Customer.findOne({
      _id: id,
      createdBy: req.user.id
    });

    if (!existingCustomer) {
      return res.status(404).json({
        success: false,
        message: "Customer not found"
      });
    }

    // ⚠️ Check phone uniqueness if changed
    if (phone && phone !== existingCustomer.phone) {
      const phoneExists = await Customer.findOne({
        phone,
        createdBy: req.user.id,
        _id: { $ne: id }
      });

      if (phoneExists) {
        return res.status(400).json({
          success: false,
          message: "Another customer with this phone already exists"
        });
      }
    }

    // ✅ Update fields
    existingCustomer.name = name ?? existingCustomer.name;
    existingCustomer.phone = phone ?? existingCustomer.phone;
    existingCustomer.email = email;
    existingCustomer.panNumber = panNumber;
    existingCustomer.gstNumber = gstNumber;
    existingCustomer.addressComponents = addressComponents;
    existingCustomer.address = address;
    existingCustomer.notes = notes;

    await existingCustomer.save();

    res.json({
      success: true,
      customer: existingCustomer
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const getCustomerById = async (req, res) => {
  try {
    const { id } = req.params;

    const customer = await Customer.findOne({
      _id: id,
      createdBy: req.user.id,
    });

    if (!customer) {
      return res.status(404).json({
        success: false,
        message: "Customer not found",
      });
    }

    res.status(200).json({
      success: true,
      customer,
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

export const payCustomerCredit = async (req, res) => {
  try {
    const { customerId, amount, paymentMethod } = req.body;

    const amountNum = Number(amount);

    if (!amountNum || amountNum <= 0) {
      throw new Error("Invalid amount");
    }

    const customer = await Customer.findById(customerId);
    if (!customer) throw new Error("Customer not found");

    const credits = await StoreCredit.find({
      customerId,
      remainingAmount: { $gt: 0 }
    }).sort({ createdAt: 1 });

    let remaining = amountNum;

    for (const credit of credits) {
      if (remaining <= 0) break;

      const usable = Math.min(credit.remainingAmount, remaining);

      credit.remainingAmount -= usable;
      await credit.save();

      remaining -= usable;
    }

    const totalCreditAfter = await StoreCredit.aggregate([
      {
        $match: {
          customerId: new mongoose.Types.ObjectId(customerId),
          createdBy: new mongoose.Types.ObjectId(req.user.id)
        }
      },
      {
        $group: {
          _id: null,
          total: { $sum: "$remainingAmount" }
        }
      }
    ]);

    const remainingCreditAfter = totalCreditAfter[0]?.total || 0;

    const payment = await Payment.create({
      customerId,
      customerName: customer.name,
      customerPhone: customer.phone,

      totalAmount: amountNum,
      paymentMethod,

      transactionType: "refund",
      referenceType: "SaleReturn",

      remainingDueAfter: 0,
      remainingCreditAfter,

      createdBy: req.user.id
    });

    res.json({ success: true, payment });

  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message
    });
  }
};

export const fetchCustomerReturnsById = async (req, res) => { 
  try {
    const returnData = await SaleReturn.findById(req.params.id);

    if (!returnData) {
      return res.status(404).json({ success: false });
    }

    res.json({
      success: true,
      data: returnData,
    });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
}

export const addCustomerDue = async (req, res) => {
  const session = await mongoose.startSession();

  session.startTransaction();

  try {
    const { id } = req.params;
    const { amount, paymentMethod } = req.body;
    const amountNum = Number(amount);

    if (!amountNum || amountNum <= 0) {
      throw new Error("Invalid amount");
    }

    const customer = await Customer.findById(id)
      .session(session);

    if (!customer) {
      throw new Error("Customer not found");
    }

    // -----------------------------------------
    // CALCULATE CURRENT TOTAL DUE
    // -----------------------------------------

    const totalDueAgg = await Payment.aggregate([
      {
        $match: {
          customerId: customer._id,
          createdBy: new mongoose.Types.ObjectId(
            req.user.id
          ),
        },
      },

      {
        $group: {
          _id: null,
          totalDue: {
            $sum: {
              $cond: [
                {
                  $eq: [
                    "$transactionType",
                    "due",
                  ],
                },
                "$totalAmount",
                0,
              ],
            },
          },

          totalPaid: {
            $sum: {
              $cond: [
                {
                  $eq: [
                    "$transactionType",
                    "payment",
                  ],
                },
                "$totalAmount",
                0,
              ],
            },
          },
        },
      },
    ]).session(session);

    const currentDue =
      (totalDueAgg[0]?.totalDue || 0) -
      (totalDueAgg[0]?.totalPaid || 0);

    const remainingDueAfter =
      currentDue + amountNum;

    // -----------------------------------------
    // CREATE DUE LEDGER ENTRY
    // -----------------------------------------

    const payment = await Payment.create(
      [
        {
          customerId: customer._id,
          customerName: customer.name,
          customerPhone: customer.phone,
          totalAmount: amountNum,
          paymentMethod:
            paymentMethod || "Cash",
          transactionType: "due",
          referenceType: "due_added",
          remainingDueAfter,
          remainingCreditAfter: 0,
          notes: "Manual due added",
          createdBy: req.user.id,
        },
      ],
      { session }
    );

    await session.commitTransaction();

    return res.json({
      success: true,
      payment,
      remainingDueAfter,
    });
  } catch (error) {
    await session.abortTransaction();
    return res.status(400).json({
      success: false,
      message: error.message,
    });
  } finally {
    session.endSession();
  }
};

export const addCustomerCredit = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { id } = req.params;
    const { amount, paymentMethod } = req.body;

    const amountNum = Number(amount);
    if (!amountNum || amountNum <= 0) throw new Error("Invalid amount");

    const customer = await Customer.findById(id).session(session);
    if (!customer) throw new Error("Customer not found");

    await StoreCredit.create([{
      customerId: customer._id,

      creditAmount: amountNum,        
      remainingAmount: amountNum,

      originalSale: null,
      createdBy: req.user.id
    }], { session });

    const totalCredit = await StoreCredit.aggregate([
      {
        $match: {
          customerId: customer._id,
          createdBy: new mongoose.Types.ObjectId(req.user.id)
        }
      },
      { $group: { _id: null, total: { $sum: "$remainingAmount" } } }
    ]).session(session);

    const remainingCreditAfter = totalCredit[0]?.total || 0;

    const payment = await Payment.create([{
      customerId: customer._id,
      customerName: customer.name,
      customerPhone: customer.phone,

      totalAmount: amountNum,

      transactionType: "store_credit",
      referenceType: "credit_added",   // or make "Manual" allowed in schema
      paymentMethod: paymentMethod || "STORE_CREDIT",
      
      remainingDueAfter: 0,
      remainingCreditAfter,

      createdBy: req.user.id
    }], { session });

    await session.commitTransaction();

    res.json({ success: true, payment, remainingCreditAfter });

  } catch (error) {
    await session.abortTransaction();
    res.status(400).json({ success: false, message: error.message });
  } finally {
    session.endSession();
  }
};

// controllers/customer_sales_paginated.js

export const getCustomerSalesPaginated = async (req, res) => {
  try {
    const { id } = req.params;

    const {
      page = 1,
      limit = 15,
      search = "",
      status,
      paymentStatus,
      startDate,
      endDate
    } = req.query;

    const query = {
      customerId: id,
      createdBy: req.user.id
    };

    if (paymentStatus && paymentStatus !== "All") {
      query.paymentStatus = paymentStatus;
      query.status = { $ne: "Cancelled" }; // ✅ exclude cancelled
    }

    if (status === "Cancelled") {
      query.status = "Cancelled";
    }

    if (paymentStatus && paymentStatus !== "All") {
      query.paymentStatus = paymentStatus;
    }

    if (search) {
      const searchRegex = new RegExp(search, "i");

      query.$or = [
        { invoiceNo: searchRegex },
        { customerName: searchRegex },
        { billedTo: searchRegex },
        { grandTotal: isNaN(search) ? undefined : Number(search) },
      ].filter(Boolean);
    }

    /// 📅 DATE FILTER
    if (startDate || endDate) {
      query.createdAt = {};

      if (startDate) {
        query.createdAt.$gte = new Date(startDate);
      }

      if (endDate) {
        const end = new Date(endDate);
        end.setHours(23, 59, 59, 999); // include full day
        query.createdAt.$lte = end;
      }
    }

    const pageNum = Number(page);
    const limitNum = Number(limit);

    /// 🔥 MAIN QUERY
    const sales = await Sale.find(query)
      .select(
        "invoiceNo billedTo customerName grandTotal dueAmount paymentStatus status invoiceDate totalQuantity items createdAt"
      ) // ✅ lightweight response
      .sort({ createdAt: -1 }) // latest → oldest
      .skip((pageNum - 1) * limitNum)
      .limit(limitNum)
      .lean(); // ✅ faster

    const total = await Sale.countDocuments(query);

    res.json({
      success: true,
      data: sales,
      pagination: {
        total,
        page: pageNum,
        limit: limitNum,
        hasMore: pageNum * limitNum < total
      }
    });

  } catch (error) {
    console.error("Pagination error:", error);
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const getCustomerReturnsPaginated = async (req, res) => {
  try {
    const { id } = req.params;

    const {
      page = 1,
      limit = 15,
      search = "",
      startDate,
      endDate,
      returnType // optional (Full / Partial etc.)
    } = req.query;

    const query = {
      customerId: new mongoose.Types.ObjectId(id),
      createdBy: new mongoose.Types.ObjectId(req.user.id),
    };

    /// 🔍 SEARCH FILTER
    if (search) {
      const searchRegex = new RegExp(search, "i");

      query.$or = [
        { returnInvoiceNo: searchRegex },
        { originalInvoiceNo: searchRegex },
        { customerName: searchRegex },
        {
          totalReturnAmount: isNaN(search)
            ? undefined
            : Number(search),
        },
      ].filter(Boolean);
    }

    /// 📅 DATE FILTER (day / month / year supported)
    if (startDate || endDate) {
      query.createdAt = {};

      if (startDate) {
        query.createdAt.$gte = new Date(startDate);
      }

      if (endDate) {
        const end = new Date(endDate);
        end.setHours(23, 59, 59, 999);
        query.createdAt.$lte = end;
      }
    }

    /// 🔥 OPTIONAL RETURN TYPE FILTER
    if (returnType && returnType !== "All") {
      query.returnType = returnType;
    }

    const pageNum = Number(page);
    const limitNum = Number(limit);

    // console.log("🔍 QUERY:", query);

    const totalAmountAgg = await SaleReturn.aggregate([
      {
        $match: {
          customerId: new mongoose.Types.ObjectId(id),
          createdBy: new mongoose.Types.ObjectId(req.user.id),
        },
      },
      {
        $group: {
          _id: null,
          totalAmount: {
            $sum: { $toDouble: "$totalReturnAmount" },
          },
        },
      },
    ]);

    // console.log("🧮 AGG RESULT:", totalAmountAgg);

    const totalAmount = totalAmountAgg[0]?.totalAmount || 0;

    // console.log("💰 FINAL TOTAL:", totalAmount);
    /// 🚀 MAIN QUERY
    const returns = await SaleReturn.find(query)
      .select(`
        returnInvoiceNo
        originalSale
        originalInvoiceNo
        customerName
        totalReturnAmount
        refundType
        refundMethod
        refundStatus
        adjustedAgainstDue
        refundAmount
        storeCreditCreated
        reason
        items
        businessName
        businessAddress
        gstin
        customerPhone
        customerEmail
        customerAddress
        customerGSTIN
        createdAt
      `)
      .sort({ createdAt: -1 })
      .skip((pageNum - 1) * limitNum)
      .limit(limitNum)
      .lean();

    const total = await SaleReturn.countDocuments(query);

    res.json({
      success: true,
      data: returns,
      pagination: {
        total,
        page: pageNum,
        limit: limitNum,
        hasMore: pageNum * limitNum < total,
      },
      totalReturnAmount: totalAmount
    });
  } catch (error) {
    console.error("Returns Pagination error:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};
export const getCustomerCreditsPaginated = async (req, res) => {
  try {
    const { id } = req.params;

    const {
      page = 1,
      limit = 15,
      search = "",
      startDate,
      endDate,
      status,
    } = req.query;

    const query = {
      customerId: new mongoose.Types.ObjectId(id),
      createdBy: new mongoose.Types.ObjectId(req.user.id),
    };

    /// 🔍 SEARCH
    if (search) {
      const searchRegex = new RegExp(search, "i");

      query.$or = [
        { note: searchRegex },
        { type: searchRegex },
        { reference: searchRegex },
        {
          creditAmount: isNaN(search)
              ? undefined
              : Number(search),
        },
      ].filter(Boolean);
    }

    /// 📅 DATE FILTER
    if (startDate || endDate) {
      query.createdAt = {};

      if (startDate) {
        query.createdAt.$gte = new Date(startDate);
      }

      if (endDate) {
        const end = new Date(endDate);
        end.setHours(23, 59, 59, 999);

        query.createdAt.$lte = end;
      }
    }

    /// 🔥 STATUS FILTER
    if (status === "Used") {
      query.remainingAmount = { $lte: 0 };
    }

    if (status === "Remaining") {
      query.remainingAmount = { $gt: 0 };
    }

    const pageNum = Number(page);
    const limitNum = Number(limit);

    /// 🔥 FETCH CREDITS
    const credits = await StoreCredit.find(query)
      .populate("originalSale", "invoiceNo")
      .populate("returnId", "returnInvoiceNo")
      .sort({ createdAt: -1 })
      .skip((pageNum - 1) * limitNum)
      .limit(limitNum)
      .lean();

    const total = await StoreCredit.countDocuments(query);

    /// 🔥 ANALYTICS
    const analyticsAgg = await StoreCredit.aggregate([
      {
        $match: {
          customerId: new mongoose.Types.ObjectId(id),
          createdBy: new mongoose.Types.ObjectId(req.user.id),
        },
      },
      {
        $group: {
          _id: null,

          totalCreditAmount: {
            $sum: "$creditAmount",
          },

          totalRemainingAmount: {
            $sum: "$remainingAmount",
          },
        },
      },
    ]);

    const analytics = analyticsAgg[0] || {};

    const totalCreditAmount =
        analytics.totalCreditAmount || 0;

    const totalRemainingAmount =
        analytics.totalRemainingAmount || 0;

    const totalUsedAmount =
        totalCreditAmount - totalRemainingAmount;

    res.json({
      success: true,

      data: credits,

      pagination: {
        total,
        page: pageNum,
        limit: limitNum,
        hasMore: pageNum * limitNum < total,
      },

      analytics: {
        totalCreditAmount,
        totalRemainingAmount,
        totalUsedAmount,
      },
    });
  } catch (error) {
    console.error(
      "Customer credits pagination error:",
      error
    );

    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

export const getCustomerPaymentsPaginated = async (
  req,
  res
) => {
  try {
    const { id } = req.params;

    const {
      page = 1,
      limit = 15,
      search = "",
      startDate,
      endDate,
      type,
    } = req.query;

    const query = {
      customerId: new mongoose.Types.ObjectId(id),
      createdBy: new mongoose.Types.ObjectId(req.user.id),
    };

    /// 🔍 SEARCH
    if (search) {
      const searchRegex = new RegExp(search, "i");

      query.$or = [
        { paymentMethod: searchRegex },
        { referenceType: searchRegex },
        { transactionType: searchRegex },
        {
          totalAmount: isNaN(search)
              ? undefined
              : Number(search),
        },
      ].filter(Boolean);
    }

    /// 📅 DATE FILTER
    if (startDate || endDate) {
      query.createdAt = {};

      if (startDate) {
        query.createdAt.$gte = new Date(startDate);
      }

      if (endDate) {
        const end = new Date(endDate);

        end.setHours(23, 59, 59, 999);

        query.createdAt.$lte = end;
      }
    }

    /// 🔥 TYPE FILTER
    if (type === "Received") {
      query.referenceType = "Sale";
    }

    if (type === "Refunded") {
      query.referenceType = "SaleReturn";
    }

    const pageNum = Number(page);
    const limitNum = Number(limit);

    /// 🔥 FETCH PAYMENTS
    const payments = await Payment.find(query)
      .sort({ createdAt: -1 })
      .skip((pageNum - 1) * limitNum)
      .limit(limitNum)
      .lean();

    const total =
        await Payment.countDocuments(query);

    /// 🔥 ANALYTICS
    const analyticsAgg =
        await Payment.aggregate([
          {
            $match: query,
          },

          {
            $group: {
              _id: null,

              totalReceivedAmount: {
                $sum: {
                  $cond: [
                    {
                      $eq: [
                        "$referenceType",
                        "Sale",
                      ],
                    },
                    "$totalAmount",
                    0,
                  ],
                },
              },

              totalRefundedAmount: {
                $sum: {
                  $cond: [
                    {
                      "$eq": [
                        "$referenceType",
                        "SaleReturn",
                      ],
                    },
                    "$totalAmount",
                    0,
                  ],
                },
              },
            },
          },
        ]);

    const analytics =
        analyticsAgg[0] || {};

    const totalReceivedAmount =
        analytics.totalReceivedAmount || 0;

    const totalRefundedAmount =
        analytics.totalRefundedAmount || 0;

    const netSettlementAmount =
        totalReceivedAmount -
        totalRefundedAmount;

    res.json({
      success: true,

      data: payments,

      pagination: {
        total,
        page: pageNum,
        limit: limitNum,
        hasMore:
            pageNum * limitNum < total,
      },

      analytics: {
        totalReceivedAmount,
        totalRefundedAmount,
        netSettlementAmount,
      },
    });
  } catch (error) {
    console.error(
      "Customer payments pagination error:",
      error
    );

    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};