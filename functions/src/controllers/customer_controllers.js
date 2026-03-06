import mongoose from "mongoose";
import { getNextInvoiceNumber } from "../utils/invoice_counter.js";
import { Sale } from "../models/sales_model.js";
import { Customer } from "../models/customer_models.js";
import { StoreCredit } from "../models/store_credit_models.js";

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
    const { name, phone, email, address, gstin } = req.body;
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
      address,
      gstin,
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
    let remainingAmount = amount;
    const sales = await Sale.find({
    customerId,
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
      if (sale.dueAmount === 0) {
        sale.paymentStatus = "Paid";
      } else {
        sale.paymentStatus = "Partial";
      }
      await sale.save({ session });
      allocations.push({
        saleId: sale._id,
        invoiceNo: sale.invoiceNo,
        amountAllocated: allocated
      });
      remainingAmount -= allocated;
    }
    const payment = await Payment.create(
    [{
      customerName,
      totalAmount: amount,
      paymentMethod,
      allocations,
      createdBy: req.user.id
      }],
      { session }
      );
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
    const sales = await Sale.find({
      customerId: id,
      createdBy: req.user.id
    }).sort({ createdAt: -1 });
    const returns = await SaleReturn.find({
      customerId: id,
      createdBy: req.user.id
    }).sort({ createdAt: -1 });
    const credits = await StoreCredit.find({
      customerId: id,
      createdBy: req.user.id
    });
    const totalDue = sales.reduce((sum, sale) => sum + sale.dueAmount, 0);
    const totalCredit = credits.reduce(
      (sum, c) => sum + c.remainingAmount,
      0
    );
    res.json({
      success: true,
      customerId: id,
      totalDue,
      totalCredit,
      sales,
      returns,
      credits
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
    res.json({
      success: true,
      count: customers.length,
      customers
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};