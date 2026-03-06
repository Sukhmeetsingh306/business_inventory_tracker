import express from "express";
import {
    getDashboardAnalytics,
    getRecentActivity
} from "../controllers/analytics_controllers.js";

import authMiddleware from "../middleware/auth_middleware.js";

const analyticsRouter = express.Router();

// Use auth middleware
analyticsRouter.use(authMiddleware);

analyticsRouter.get("/dashboard", authMiddleware, getDashboardAnalytics);
analyticsRouter.get("/recent-activity", getRecentActivity);

export { analyticsRouter };