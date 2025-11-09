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
} from "../controllers/sales_controllers.js";

import authMiddleware from "../middleware/auth_middleware.js";

const salesRouter = express.Router();

// Use auth middleware
salesRouter.use(authMiddleware);

// Create and Read
salesRouter.post("/", createSale);
salesRouter.get("/", getAllSales);
salesRouter.get("/summary", getSalesSummary);
salesRouter.get("/recent", getRecentSales);
salesRouter.get("/export", authMiddleware, exportSalesPreview);
salesRouter.get("/invoice/:invoiceNo", getSaleByInvoiceNo);
salesRouter.get("/:id", getSaleById);

salesRouter.put("/:id", updateSale);
salesRouter.patch("/:id", partialUpdateSale);
salesRouter.patch("/:id/status", updateSaleStatus);
salesRouter.patch("/:id/payment", updatePaymentStatus);
salesRouter.patch("/:id/cancel", cancelSale);

salesRouter.delete("/:id", deleteSale);

export { salesRouter };
