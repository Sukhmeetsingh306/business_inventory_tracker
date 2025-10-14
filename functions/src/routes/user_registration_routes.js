import express from "express";
import bcrypt from "bcrypt";
import { UserRegistration } from "../models/user_registration_model.js";

const routerRegister = express();
routerRegister.post("/owner/register", async (req, res) => {
  try {
    const {
      email,
      password,
      companyName,
      companyDescription,
      companyNumber,
      bankName,
      bankAccountNumber,
      ifsCode,
      companyType,
      gstNumber,
    } = req.body;

    // Validate required fields
    if (
      !email ||
      !password ||
      !companyName ||
      !companyNumber ||
      !bankName ||
      !bankAccountNumber ||
      !ifsCode ||
      !companyType
    ) {
      return res.status(400).json({
        message:
          "Missing required fields: email, password, companyName, companyNumber, bankAccountNumber, ifsCode, companyType",
      });
    }

    // Check if user already exists by email
    const existingUser = await UserRegistration.findOne({ email });
    if (existingUser) {
      return res
        .status(400)
        .json({ message: "User with this email already exists." });
    }

    // Hash password
    const salt = await bcrypt.genSalt(15);
    const hashedPassword = await bcrypt.hash(password, salt);

    // Create user document
    const newUser = new UserRegistration({
      email,
      password: hashedPassword,
      companyName,
      companyDescription: companyDescription || null,
      companyNumber,
      bankName,
      bankAccountNumber,
      ifsCode,
      companyType,
      gstNumber: gstNumber || null,
    });

    // Save to DB
    await newUser.save();

    res.status(201).json({
      message: "User registered successfully.",
      user: {
        id: newUser._id,
        email: newUser.email,
        companyName: newUser.companyName,
        companyDescription: newUser.companyDescription,
        companyNumber: newUser.companyNumber,
        bankName: newUser.bankName,
        bankAccountNumber: newUser.bankAccountNumber,
        ifsCode: newUser.ifsCode,
        companyType: newUser.companyType,
        gstNumber: newUser.gstNumber,
      },
    });
  } catch (error) {
    console.error("Error in /register:", error);
    res.status(500).json({ message: "Internal server error" });
  }
});

export { routerRegister };
