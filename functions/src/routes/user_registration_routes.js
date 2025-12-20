import express from "express";
import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import dotenv from "dotenv";
import { UserRegistration } from "../models/user_registration_model.js";
import authMiddleware from "../middleware/auth_middleware.js";
import { sendOtpEmail } from "../services/emailServers.js";

dotenv.config();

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
      bankBranch,
      ifsCode,
      companyType,
      panNumber,
      gstNumber,
      address,
      addressComponents,
    } = req.body;

    if (
      !email ||
      !password ||
      !companyName ||
      !companyNumber ||
      !bankName ||
      !bankAccountNumber ||
      !bankBranch ||
      !ifsCode ||
      !companyType ||
      !panNumber ||
      !address
    ) {
      return res.status(400).json({
        message:
          "Missing required fields: email, password, companyName, companyNumber, bankName, bankAccountNumber, ifsCode, companyType, panNumber, address",
      });
    }

    // Check if user already exists by email
    const existingUser = await UserRegistration.findOne({ email });
    if (existingUser) {
      return res
        .status(400)
        .json({ message: "User with this email already exists." });
    }

    const verifiedUser = await UserRegistration.findOne({
      email,
      emailVerified: true,
    });

    if (!verifiedUser) {
      return res.status(400).json({
        message: "Please verify your email before registration",
      });
    }

    // Hash password
    const salt = await bcrypt.genSalt(15);
    const hashedPassword = await bcrypt.hash(password, salt);

    const capitalize = (str) =>
      str.charAt(0).toUpperCase() + str.slice(1).toLowerCase();

    const normalizedCompanyType = capitalize(companyType);

    const newUser = new UserRegistration({
      email,
      password: hashedPassword,
      companyName,
      companyDescription: companyDescription || null,
      companyNumber,
      bankName,
      bankAccountNumber,
      bankBranch,
      ifsCode,
      companyType: normalizedCompanyType,
      panNumber,
      gstNumber: gstNumber || null,
      address,
      addressComponents: addressComponents || {},
      roles: ["employer"],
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
        bankBranch: newUser.bankBranch,
        ifsCode: newUser.ifsCode,
        companyType: newUser.companyType,
        panNumber: newUser.panNumber,
        gstNumber: newUser.gstNumber,
        roles: newUser.roles,
        address: newUser.address,
        addressComponents: newUser.addressComponents,
      },
    });
  } catch (error) {
    console.error("Error in /register:", error);
    if (error.code === 11000) {
      return res
        .status(400)
        .json({ message: "User with this email already exists." });
    }

    if (error.name === "ValidationError") {
      const messages = Object.values(error.errors).map((err) => err.message);
      return res.status(400).json({
        message: "Validation failed",
        errors: messages,
      });
    }

    return res.status(500).json({ message: "Internal server error" });
  }
});

routerRegister.post("/owner/login", async (req, res) => {
  try {
    const { email, password } = req.body;

    // 1. Check if email and password are provided
    if (!email || !password) {
      return res
        .status(400)
        .json({ message: "Email and password are required." });
    }

    // 2. Find user in database by email
    const findUser = await UserRegistration.findOne({ email });
    if (!findUser) {
      return res.status(400).json({ message: "Invalid email or password!." });
    }

    // 3. Validate password hash match
    const isMatch = await bcrypt.compare(password, findUser.password);
    if (!isMatch) {
      return res.status(400).json({ message: "Invalid email or password!." });
    }

    // 4. Get roles (default employer if missing)
    let roles = findUser.roles || [];
    if (!roles.includes("employer")) {
      roles.push("employer");
    }

    // 5. Generate JWT Token
    const token = jwt.sign(
      {
        id: findUser._id,
        roles,
        email: findUser.email,
      },
      process.env.JWT_SECRET,
      { expiresIn: "3h" }
    );

    // 6. Remove password before sending response
    const { password: _, ...userWithoutPassword } = findUser._doc;

    // 7. Send success response with token and user details
    return res.status(200).json({
      message: "Login successful.",
      token,
      user: {
        ...userWithoutPassword,
        bankBranch: findUser.bankBranch,
        addressComponents: findUser.addressComponents,
        roles,
      },
    });
  } catch (error) {
    console.error("Error in /owner/login:", error);
    return res.status(500).json({ message: "Internal server error." });
  }
});

routerRegister.put(
  "/owner/update-profile",
  authMiddleware,
  async (req, res) => {
    try {
      const userId = req.user.id;

      const updatedData = req.body;
      delete updatedData.password;

      const updatedUser = await UserRegistration.findByIdAndUpdate(
        userId,
        updatedData,
        { new: true }
      ).select("-password");

      if (!updatedUser) {
        return res.status(404).json({ message: "User not found." });
      }

      return res.status(200).json({
        message: "Profile updated successfully.",
        user: updatedUser,
      });
    } catch (error) {
      console.error("Update Profile Error:", error);
      return res.status(500).json({ message: "Internal server error." });
    }
  }
);

routerRegister.post("/owner/send-email-otp", async (req, res) => {
  try {
    const { email } = req.body;

    if (!email) {
      return res.status(400).json({ message: "Email is required" });
    }

    const otp = Math.floor(100000 + Math.random() * 900000).toString();
    const expiry = new Date(Date.now() + 5 * 60 * 1000);

    await UserRegistration.findOneAndUpdate(
      { email },
      {
        emailOtp: otp,
        emailOtpExpiry: expiry,
        emailVerified: false,
      },
      { upsert: true, new: true }
    );

    await sendOtpEmail(email, otp);

    return res.status(200).json({ message: "OTP sent to email" });
  } catch (error) {
    console.error("Send OTP Error:", error);
    return res.status(500).json({ message: "Failed to send OTP" });
  }
});

routerRegister.post("/owner/verify-email-otp", async (req, res) => {
  try {
    const { email, otp } = req.body;

    if (!email || !otp) {
      return res.status(400).json({ message: "Email and OTP are required" });
    }

    const user = await UserRegistration.findOne({ email });

    if (!user || !user.emailOtp) {
      return res.status(400).json({ message: "OTP not requested" });
    }

    if (user.emailOtp !== otp) {
      return res.status(400).json({ message: "Invalid OTP" });
    }

    if (user.emailOtpExpiry < new Date()) {
      return res.status(400).json({ message: "OTP expired" });
    }

    user.emailVerified = true;
    user.emailOtp = null;
    user.emailOtpExpiry = null;

    await user.save();

    return res.status(200).json({ message: "Email verified successfully" });
  } catch (error) {
    console.error("Verify OTP Error:", error);
    return res.status(500).json({ message: "OTP verification failed" });
  }
});

export { routerRegister };
