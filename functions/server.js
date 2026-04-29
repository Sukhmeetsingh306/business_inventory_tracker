import express from "express";
import dotenv from "dotenv";
import mongoose from "mongoose";
import cors from "cors";
import authMiddleware from "./src/middleware/auth_middleware.js";
import { routerRegister } from "./src/routes/user_registration_routes.js";
import { productRouter } from "./src/routes/product_routes.js";
import { codesRouter } from "./src/routes/user_code_routes.js";
import { salesRouter } from "./src/routes/sales_routes.js";
import { analyticsRouter } from "./src/routes/analytics_routes.js";
import { customerRouter } from "./src/routes/customer_routes.js";

dotenv.config();

// Disable logs in production
if (process.env.NODE_ENV === "production") {
  console.log = () => {};
  console.info = () => {};
  console.warn = () => {};
}

const app = express();

const port = process.env.PORT || 3000;
const uri = process.env.MONGODB_URI;

const corsOptions = {
  origin: [
    "https://inventorymanager.in",
    "https://www.inventorymanager.in"
  ],
  methods: ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
  allowedHeaders: ["Content-Type", "Authorization"],
  credentials: true
};

app.use(express.json());
app.use(cors(corsOptions));
app.options("*", cors(corsOptions)); 
app.use(routerRegister);
app.use("/product/codes", codesRouter);
app.use("/product", productRouter);
app.use("/sales", salesRouter);
app.use("/customers", customerRouter);
app.use("/analytics", analyticsRouter);

app.get("/ping", (req, res) => {
  res.status(200).send("ok");
});

if (!uri) {
  console.error("MongoDB URI is not defined. Please check your .env file.");
  process.exit(1);
}

// MongoDB connection function
const connectDB = async () => {
  try {
    await mongoose.connect(uri);
    console.log("Connected to MongoDB"); // Silenced in production
  } catch (err) {
    console.error("Error connecting to MongoDB:", err);
    process.exit(1);
  }
};

app.get("/", (req, res) => {
  res.send("Welcome to my page!");
});

app.get("/ping", (req, res) => {
  res.json({ message: "Server is up!" });
});

app.get("/secure-data", authMiddleware, (req, res) => {
  res.json({ message: "This is secure data!", user: req.user });
});

const main = async () => {
  await connectDB();
  app.listen(port, "0.0.0.0", () => {
    console.log(`Server is running on port ${port}`);
  });
};

main();
