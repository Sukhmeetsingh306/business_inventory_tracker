import express from "express";
import {
    getOrCreateCustomer,
    createCustomer,
    getCustomerStoreCredit,
    receiveCustomerPayment,
    getCustomerAccount,
    getCustomersList,
} from "../controllers/customer_controllers.js";

import authMiddleware from "../middleware/auth_middleware.js";

const customerRouter = express.Router();

// Use auth middleware
customerRouter.use(authMiddleware);

customerRouter.post("/get-or-create", getOrCreateCustomer);
customerRouter.post("/", createCustomer);
customerRouter.get("/list", getCustomersList);

customerRouter.get("/:id/store-credit", getCustomerStoreCredit);
customerRouter.post("/:id/payments", receiveCustomerPayment);
customerRouter.get("/:id/account", getCustomerAccount);

export { customerRouter };