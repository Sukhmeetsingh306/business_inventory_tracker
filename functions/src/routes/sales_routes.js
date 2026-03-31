// src/routes/sales_routes.js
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
  updateSale,
  updateSaleStatus,
  partialUpdateSale,
  deleteSale,
  exportSalesPreview,
  createSaleReturn,
  getSaleReturns,
  getCustomerReturns,
  getReturnById
} from "../controllers/sales_controllers.js";

import authMiddleware from "../middleware/auth_middleware.js";

const salesRouter = express.Router();

// Use auth middleware
salesRouter.use(authMiddleware);

// Create
salesRouter.post("/", createSale);
salesRouter.post("/:id/return", authMiddleware, createSaleReturn);

// Static GET routes FIRST
salesRouter.get("/summary", getSalesSummary);
salesRouter.get("/recent", getRecentSales);
salesRouter.get("/export", authMiddleware, exportSalesPreview);
salesRouter.get("/invoice/:invoiceNo", getSaleByInvoiceNo);

// General list
salesRouter.get("/", getAllSales);

// Nested dynamic routes
salesRouter.get("/:id/returns", getSaleReturns);
salesRouter.get('/customers/:customerId/returns', getCustomerReturns);
salesRouter.get('/returns/:returnId', getReturnById);

// Update routes
salesRouter.put("/:id", updateSale);
salesRouter.patch("/:id", partialUpdateSale);
salesRouter.patch("/:id/status", updateSaleStatus);
salesRouter.patch("/:id/payment", updatePaymentStatus);
salesRouter.patch("/:id/cancel", cancelSale);
salesRouter.delete("/:id", deleteSale);

// ALWAYS LAST
salesRouter.get("/:id", getSaleById);

export { salesRouter };
