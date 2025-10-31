// routes/saleRoutes.js
import express from "express";
import {
  createSale,
  getAllSales,
  getSaleById,
  getSaleByInvoiceNo,
  updatePaymentStatus,
  cancelSale,
  getSalesSummary,
  getRecentSales,
} from "../controllers/sales_controllers.js";

import authMiddleware from "../middleware/auth_middleware.js"; // Your auth middleware

const salesRouter = express.Router();

// All routes are authMiddlewareed
salesRouter.use(authMiddleware);

// Create sale
salesRouter.post("/", createSale);

// Get all sales with filters
salesRouter.get("/", getAllSales);

// Get sales summary/report
salesRouter.get("/summary", getSalesSummary);

// Get recent sales
salesRouter.get("/recent", getRecentSales);

// Get sale by ID
salesRouter.get("/:id", getSaleById);

// Get sale by invoice number
salesRouter.get("/invoice/:invoiceNo", getSaleByInvoiceNo);

// Update payment status
salesRouter.patch("/:id/payment", updatePaymentStatus);

// Cancel sale
salesRouter.patch("/:id/cancel", cancelSale);

export { salesRouter };
