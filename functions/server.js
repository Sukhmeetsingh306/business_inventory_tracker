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

const app = express();

const isProduction = process.env.NODE_ENV === "production";

const port = process.env.PORT || 5051;
const uri = process.env.MONGODB_URI;

const allowedOrigins = [
  "https://inventorymanager.in",
  "https://www.inventorymanager.in",
  "http://localhost:3000",
  "http://localhost:5051",
  "http://127.0.0.1:3000",
  "http://192.168.1.61:5051"
];

const corsOptions = {
  origin: function (origin, callback) {
    // Allow mobile apps / Postman
    if (!origin) return callback(null, true);

    // Allow ALL localhost ports (Flutter web)
    if (origin.startsWith("http://localhost")) {
      return callback(null, true);
    }

    if (origin.startsWith("http://127.0.0.1")) {
      return callback(null, true);
    }

    // Allow local network (iPhone testing)
    if (origin.startsWith("http://192.168.")) {
      return callback(null, true);
    }

    // Production domains
    if (
      origin === "https://inventorymanager.in" ||
      origin === "https://www.inventorymanager.in"
    ) {
      return callback(null, true);
    }

    return callback(new Error("Not allowed by CORS"));
  },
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

app.get("/", (req, res) => {
  res.send("Welcome to my page!");
});

app.get("/secure-data", authMiddleware, (req, res) => {
  res.json({ message: "This is secure data!", user: req.user });
});

if (!uri) {
  console.error("MongoDB URI missing");
}

const connectDB = async () => {
  try {
    await mongoose.connect(uri);
    console.log("Connected to MongoDB");
  } catch (err) {
    console.error("MongoDB connection error:", err);
  }
};

const main = async () => {
  await connectDB();
  app.listen(port, "0.0.0.0", () => {
    console.log(`Server running on port ${port}`);
  });
};

main();