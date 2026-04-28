
import mongoose from "mongoose";

import { Sale } from "../models/sales_model.js";
import { SaleReturn } from "../models/sale_return_models.js";
import { Product } from "../models/product_models.js";
import { StoreCredit } from "../models/store_credit_models.js";
import { Payment } from "../models/payment_model.js";

export const getDashboardAnalytics = async (req, res) => {
  try {
    const userId = req.user.id;
    const startOfDay = new Date();
    startOfDay.setHours(0, 0, 0, 0);
    const endOfDay = new Date();
    endOfDay.setHours(23, 59, 59, 999);
    // ---------------------
    // TODAY SALES
    // ---------------------
    const todaySalesAgg = await Sale.aggregate([
      {
        $match: {
          createdBy: new mongoose.Types.ObjectId(userId),
          invoiceDate: { $gte: startOfDay, $lte: endOfDay }
        }
      },
      {
        $group: {
          _id: null,
          totalSales: { $sum: "$grandTotal" }
        }
      }
    ]);
    const todaySales = todaySalesAgg[0]?.totalSales || 0;
    // ---------------------
    // TODAY RETURNS
    // ---------------------
    const todayReturnsAgg = await SaleReturn.aggregate([
      {
        $match: {
          createdBy: new mongoose.Types.ObjectId(userId),
          createdAt: { $gte: startOfDay, $lte: endOfDay }
        }
      },
      {
        $group: {
          _id: null,
          totalReturns: { $sum: "$totalReturnAmount" }
        }
      }
    ]);
    const todayReturns = todayReturnsAgg[0]?.totalReturns || 0;
    // ---------------------
    // REVENUE
    // ---------------------
    const todayRevenue = todaySales - todayReturns;
    // ---------------------
    // PENDING PAYMENTS
    // ---------------------
    const pendingAgg = await Sale.aggregate([
      {
        $match: {
          createdBy: new mongoose.Types.ObjectId(userId),
          dueAmount: { $gt: 0 }
        }
      },
      {
        $group: {
          _id: null,
          pendingPayments: { $sum: "$dueAmount" }
        }
      }
    ]);
    const pendingPayments = pendingAgg[0]?.pendingPayments || 0;
    // ---------------------
    // TOTAL CUSTOMERS
    // ---------------------
    const customersAgg = await Sale.aggregate([
      {
        $match: {
          createdBy: new mongoose.Types.ObjectId(userId)
        }
      },
      {
        $group: {
          _id: "$customerPhone"
        }
      }
    ]);
    const totalCustomers = customersAgg.length;
    // --------------------
    // TOTAL PRODUCTS
    // ---------------------
    const totalProducts = await Product.countDocuments({
      createdBy: userId
    });

    // ---------------------
    // LOW STOCK
    // ---------------------
    const lowStockProducts = await Product.countDocuments({
      createdBy: userId,
      stock: { $lte: 5 }
    });
    // ---------------------
    // STORE CREDIT BALANCE
    // ---------------------
    const creditAgg = await StoreCredit.aggregate([
      {
        $match: {
          createdBy: new mongoose.Types.ObjectId(userId),
          remainingAmount: { $gt: 0 }
        }
      },
      {
        $group: {
          _id: null,
          totalCredit: { $sum: "$remainingAmount" }
        }
      }
    ]);
    const totalStoreCredit = creditAgg[0]?.totalCredit || 0;
    res.json({
    success: true,
    analytics: {
      todaySales: Number(todaySales.toFixed(2)),
      todayReturns: Number(todayReturns.toFixed(2)),
      todayRevenue: Number(todayRevenue.toFixed(2)),
      pendingPayments: Number(pendingPayments.toFixed(2)),
      totalCustomers,
      totalProducts,
      lowStockProducts,
      totalStoreCredit: Number(totalStoreCredit.toFixed(2))
    }
  });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

export const getRecentActivity = async (req, res) => {
  try {

    const userId = req.user.id;

    // -------------------------
    // RECENT SALES
    // -------------------------

    const recentSales = await Sale.find({
      createdBy: userId
    })
      .select("invoiceNo customerName grandTotal paymentStatus invoiceDate")
      .sort({ createdAt: -1 })
      .limit(5);

    // -------------------------
    // RECENT RETURNS
    // -------------------------

    const recentReturns = await SaleReturn.find({
      createdBy: userId
    })
      .select("returnInvoiceNo customerName totalReturnAmount createdAt")
      .sort({ createdAt: -1 })
      .limit(5);

    // -------------------------
    // RECENT PAYMENTS
    // -------------------------

    const recentPayments = await Payment.find({
      createdBy: userId
    })
      .select("customerName totalAmount paymentMethod createdAt")
      .sort({ createdAt: -1 })
      .limit(5);

    res.json({
      success: true,
      activity: {
        recentSales,
        recentReturns,
        recentPayments
      }
    });

  } catch (error) {

    res.status(500).json({
      success: false,
      message: error.message
    });

  }
};