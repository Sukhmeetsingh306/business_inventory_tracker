import express from "express";
import authMiddleware from "../middleware/auth_middleware.js";
import { UserCodes } from "../models/user_code_models.js";

const codesRouter = express.Router();

// Add a new code (type, code, or shelf)
codesRouter.post("/add-code", authMiddleware, async (req, res) => {
  try {
    const { category, value } = req.body; // category = 'productTypes' | 'productCodes' | 'shelfCodes'
    const userEmail = req.user?.email;

    if (!userEmail) {
      return res
        .status(401)
        .json({ message: "Unauthorized: user email is missing" });
    }

    if (
      !["productTypes", "productCodes", "shelfCodes", "companyNames"].includes(
        category
      )
    ) {
      return res.status(400).json({ message: "Invalid category name." });
    }

    let userCodes = await UserCodes.findOne({ userEmail });

    // Create a new document for the user if it does not exist
    if (!userCodes) {
      userCodes = new UserCodes({
        userEmail,
        productTypes: [],
        productCodes: [],
        shelfCodes: [],
        companyNames: [],
      });
    }

    // Prevent duplicates
    if (userCodes[category].includes(value)) {
      return res.status(400).json({ message: "Code already exists." });
    }

    userCodes[category].push(value);
    await userCodes.save();

    res.status(201).json({
      message: `New value added to ${category}`,
      codes: userCodes,
    });
  } catch (error) {
    console.error("Error adding code:", error);
    res.status(500).json({ message: "Internal server error" });
  }
});

// Fetch all codes for the logged-in user
codesRouter.get("/", authMiddleware, async (req, res) => {
  try {
    const userEmail = req.user?.email;

    if (!userEmail) {
      return res
        .status(401)
        .json({ message: "Unauthorized: user email is missing" });
    }

    const userCodes = await UserCodes.findOne({ userEmail });

    if (!userCodes) {
      return res.status(200).json({
        productTypes: [],
        productCodes: [],
        shelfCodes: [],
        companyNames: [],
      });
    }

    res.status(200).json(userCodes);
  } catch (error) {
    console.error("Error fetching user codes:", error);
    res.status(500).json({ message: "Internal server error" });
  }
});

export { codesRouter };
