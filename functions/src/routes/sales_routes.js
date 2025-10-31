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
} from "../controllers/sales_controllers.js";

import authMiddleware from "../middleware/auth_middleware.js";

const salesRouter = express.Router();

// Use auth middleware
salesRouter.use(authMiddleware);

salesRouter.post("/", createSale);
salesRouter.get("/", getAllSales);
salesRouter.get("/summary", getSalesSummary);
salesRouter.get("/recent", getRecentSales);
salesRouter.get("/:id", getSaleById);
salesRouter.get("/invoice/:invoiceNo", getSaleByInvoiceNo);
salesRouter.patch("/:id/payment", updatePaymentStatus);
salesRouter.patch("/:id/cancel", cancelSale);

export { salesRouter };
