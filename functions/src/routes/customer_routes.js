import express from "express";
import {
    getOrCreateCustomer,
    createCustomer,
    updateCustomer,
    getCustomerById,
    getCustomerStoreCredit,
    receiveCustomerPayment,
    getCustomerAccount,
    getCustomersList,
    payCustomerCredit,
    fetchCustomerReturnsById,
    addCustomerDue,
    addCustomerCredit,
    getCustomerSalesPaginated,
    getCustomerReturnsPaginated,
    getCustomerCreditsPaginated,
    getCustomerPaymentsPaginated
} from "../controllers/customer_controllers.js";

import authMiddleware from "../middleware/auth_middleware.js";

const customerRouter = express.Router();

customerRouter.use(authMiddleware);

customerRouter.post("/get-or-create", getOrCreateCustomer);
customerRouter.post("/", createCustomer);
customerRouter.post("/:id/pay-credit", payCustomerCredit);
customerRouter.post("/:id/add-due", addCustomerDue);
customerRouter.post("/:id/add-credit", addCustomerCredit);

customerRouter.get("/list", getCustomersList);
customerRouter.get("/get/:id", getCustomerById); 
customerRouter.get("/returns/:id", fetchCustomerReturnsById)
customerRouter.get("/:id/sales",authMiddleware,getCustomerSalesPaginated)
customerRouter.get("/:id/returns", authMiddleware, getCustomerReturnsPaginated)
customerRouter.get("/:id/credits", authMiddleware, getCustomerCreditsPaginated)
customerRouter.get("/:id/payments",authMiddleware,getCustomerPaymentsPaginated)

customerRouter.put("/edit/:id", updateCustomer); 

customerRouter.get("/:id/store-credit", getCustomerStoreCredit);
customerRouter.post("/:id/payments", receiveCustomerPayment);
customerRouter.get("/:id/account", getCustomerAccount);

export { customerRouter };