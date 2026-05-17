import express from "express";
import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import dotenv from "dotenv";
import { UserRegistration } from "../models/user_registration_model.js";
import authMiddleware from "../middleware/auth_middleware.js";
import { sendOtpEmail, sendDeleteAccountOtpEmail , sendRegisterOtpEmail, sendForgotPasswordOtpEmail} from "../services/emailServers.js";
import { EmailOtp } from "../models/email_otp_models.js";
import { Product } from "../models/product_models.js";
import { Sale } from "../models/sales_model.js";
import { UserCodes } from "../models/user_code_models.js";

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
      !address
    ) {
      return res.status(400).json({
        message: "Missing required registration fields",
      });
    }

    // ✅ CHECK OTP VERIFICATION (ONLY SOURCE OF TRUTH)
    const otpRecord = await EmailOtp.findOne({
      email,
      verified: true,
    });

    if (!otpRecord) {
      return res.status(400).json({
        message: "Please verify your email before registration",
      });
    }

    // ✅ CHECK EXISTING USER
    const existingUser = await UserRegistration.findOne({ email });
    if (existingUser) {
      return res
        .status(400)
        .json({ message: "User with this email already exists" });
    }

    // 🔐 HASH PASSWORD
    const salt = await bcrypt.genSalt(10);
    const hashedPassword = await bcrypt.hash(password, salt);

    const normalizeCompanyType =
      companyType.charAt(0).toUpperCase() + companyType.slice(1).toLowerCase();

    // ✅ CREATE USER (ONLY HERE)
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
      companyType: normalizeCompanyType,
      panNumber: panNumber || null,
      gstNumber: gstNumber || null,
      address,
      addressComponents: addressComponents || {},
      roles: ["employer"],
    });

    await newUser.save();

    // 🧹 CLEANUP OTP RECORD
    await EmailOtp.deleteOne({ email });

    return res.status(201).json({
      message: "User registered successfully",
      userId: newUser._id,
    });
  } catch (error) {
    console.error("REGISTER ERROR:", error);

    if (error.name === "ValidationError") {
      return res.status(400).json({
        message: "Validation failed",
        errors: Object.values(error.errors).map((e) => e.message),
      });
    }

    return res.status(500).json({ message: "Internal server error" });
  }
});
routerRegister.post("/owner/login", async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        message: "Email and password required",
      });
    }

    const user = await UserRegistration.findOne({ email }).lean();

    if (!user) {
      return res.status(400).json({
        message: "Invalid email or password",
      });
    }

    const match = await bcrypt.compare(password, user.password);

    if (!match) {
      return res.status(400).json({
        message: "Invalid email or password",
      });
    }

    const token = jwt.sign(
      {
        id: user._id,
        email: user.email,
        roles: user.roles,
      },
      process.env.JWT_SECRET,
      { expiresIn: "3h" }
    );

    return res.status(200).json({
      message: "Login successful",
      token,
      user: {
        id: user._id,
        email: user.email,
        companyName: user.companyName,
        roles: user.roles,
      },
    });
  } catch (error) {
    console.error("LOGIN ERROR:", error);

    return res.status(500).json({
      message: "Internal server error",
    });
  }
});

routerRegister.get(
  "/owner/profile",
  authMiddleware,
  async (req, res) => {
    try {
      const userId = req.user.id;

      const user = await UserRegistration.findById(userId)
        .select("-password")
        .lean();

      if (!user) {
        return res.status(404).json({
          message: "User not found",
        });
      }

      return res.status(200).json({
        user,
      });
    } catch (error) {
      console.error("PROFILE FETCH ERROR:", error);

      return res.status(500).json({
        message: "Internal server error",
      });
    }
  }
);

routerRegister.put(
  "/owner/update-profile",
  authMiddleware,
  async (req, res) => {
    try {
      const userId = req.user.id;

      const updatedData = { ...req.body };
      delete updatedData.password;

      const updateQuery = {};

      // 🔁 GST HANDLING (already present)
      if ("gstNumber" in updatedData) {
        if (updatedData.gstNumber === null) {
          updateQuery.$unset = { ...(updateQuery.$unset || {}), gstNumber: "" };
        } else {
          updateQuery.$set = {
            ...(updateQuery.$set || {}),
            gstNumber: updatedData.gstNumber,
          };
        }
        delete updatedData.gstNumber;
      }

      // 🆕 PAN HANDLING (same behavior as GST)
      if ("panNumber" in updatedData) {
        if (updatedData.panNumber === null) {
          updateQuery.$unset = { ...(updateQuery.$unset || {}), panNumber: "" };
        } else {
          updateQuery.$set = {
            ...(updateQuery.$set || {}),
            panNumber: updatedData.panNumber,
          };
        }
        delete updatedData.panNumber;
      }

      // Other fields
      if (Object.keys(updatedData).length > 0) {
        updateQuery.$set = {
          ...(updateQuery.$set || {}),
          ...updatedData,
        };
      }

      const updatedUser = await UserRegistration.findByIdAndUpdate(
        userId,
        updateQuery,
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
      return res.status(400).json({
        message: "Email is required",
      });
    }

    const otp = Math.floor(
      100000 + Math.random() * 900000
    ).toString();

    await EmailOtp.findOneAndUpdate(
      { email },
      {
        otp,
        expiresAt: new Date(
          Date.now() + 5 * 60 * 1000
        ),
        verified: false,
      },
      { upsert: true }
    );

    await sendRegisterOtpEmail(email, otp);

    return res.status(200).json({
      message: "OTP sent to email",
    });
  } catch (error) {
    console.error("SEND OTP ERROR:", error);

    return res.status(500).json({
      message:
        error?.message || "Failed to send OTP",
    });
  }
});

routerRegister.post("/owner/verify-email-otp", async (req, res) => {
  try {
    const { email, otp } = req.body;

    const record = await EmailOtp.findOne({ email });
    if (!record) return res.status(400).json({ message: "OTP not requested" });

    if (record.expiresAt < new Date())
      return res.status(400).json({ message: "OTP expired" });

    if (record.otp !== otp)
      return res.status(400).json({ message: "Invalid OTP" });

    record.verified = true;
    await record.save();

    return res.status(200).json({ message: "Email verified successfully" });
  } catch (error) {
    console.error("VERIFY OTP ERROR:", error);
    return res.status(500).json({ message: "OTP verification failed" });
  }
});

routerRegister.post("/owner/forgot-password/send-otp", async (req, res) => {
  const { email } = req.body;

  const user = await UserRegistration.findOne({ email }).lean();
  if (!user) return res.status(404).json({ message: "Account not found" });

  const otp = Math.floor(100000 + Math.random() * 900000).toString();

  await EmailOtp.findOneAndUpdate(
    { email },
    {
      otp,
      expiresAt: new Date(Date.now() + 5 * 60 * 1000),
      verified: false,
    },
    { upsert: true }
  );

  // 🔁 Forgot-password specific email template
  await sendForgotPasswordOtpEmail(email, otp);

  return res.status(200).json({ message: "OTP sent" });
});


routerRegister.post("/owner/forgot-password/reset", async (req, res) => {
  const { email, newPassword } = req.body;

  const otpRecord = await EmailOtp.findOne({ email, verified: true });
  if (!otpRecord)
    return res.status(400).json({ message: "OTP verification required" });

  const salt = await bcrypt.genSalt(10);
  const hashedPassword = await bcrypt.hash(newPassword, salt);

  await UserRegistration.findOneAndUpdate(
    { email },
    { password: hashedPassword }
  );

  await EmailOtp.deleteOne({ email });

  return res.status(200).json({ message: "Password updated successfully" });
});

routerRegister.post("/owner/forgot-password/verify-otp", async (req, res) => {
  try {
    const { email, otp } = req.body;

    if (!email || !otp) {
      return res.status(400).json({ message: "Email and OTP required" });
    }

    const record = await EmailOtp.findOne({ email });

    if (!record) {
      return res.status(400).json({ message: "OTP not requested" });
    }

    if (record.expiresAt < new Date()) {
      return res.status(400).json({ message: "OTP expired" });
    }

    if (record.otp !== otp) {
      return res.status(400).json({ message: "Invalid OTP" });
    }

    record.verified = true;
    await record.save();

    return res.status(200).json({
      message: "OTP verified successfully",
    });
  } catch (error) {
    console.error("FORGOT VERIFY OTP ERROR:", error);
    return res.status(500).json({ message: "OTP verification failed" });
  }
});


// 🔐 SEND OTP FOR DELETE ACCOUNT
routerRegister.post(
  "/owner/delete-account/send-otp",
  authMiddleware,
  async (req, res) => {
    try {
      const userId = req.user.id;

      const user = await UserRegistration.findById(userId);
      if (!user) {
        return res.status(404).json({ message: "User not found" });
      }

      const otp = Math.floor(100000 + Math.random() * 900000).toString();

      await EmailOtp.findOneAndUpdate(
        { email: user.email },
        {
          otp,
          expiresAt: new Date(Date.now() + 5 * 60 * 1000),
          verified: false,
        },
        { upsert: true }
      );

      await sendDeleteAccountOtpEmail(user.email, otp);

      return res.status(200).json({
        message: "OTP sent to registered email",
      });
    } catch (error) {
      console.error("DELETE OTP ERROR:", error);
      return res.status(500).json({ message: "Failed to send OTP" });
    }
  }
);

// ❌ VERIFY OTP & DELETE ACCOUNT
routerRegister.post(
  "/owner/delete-account/confirm",
  authMiddleware,
  async (req, res) => {
    try {
      const { otp } = req.body;
      const userId = req.user.id;

      if (!otp) {
        return res.status(400).json({ message: "OTP is required" });
      }

      const user = await UserRegistration.findById(userId);
      if (!user) {
        return res.status(404).json({ message: "User not found" });
      }

      const record = await EmailOtp.findOne({ email: user.email });

      if (!record) {
        return res.status(400).json({ message: "OTP not requested" });
      }

      if (record.expiresAt < new Date()) {
        return res.status(400).json({ message: "OTP expired" });
      }

      if (record.otp !== otp) {
        return res.status(400).json({ message: "Invalid OTP" });
      }

      // 🔥 FULL WIPE OF USER DATA
     await Promise.all([
      Product.deleteMany({ createdBy: userId }),
      Sale.deleteMany({ createdBy: userId }),
      UserCodes.deleteOne({ userEmail: user.email }),
      EmailOtp.deleteOne({ email: user.email }),
      UserRegistration.findByIdAndDelete(userId),
    ]);

      return res.status(200).json({
        message: "Account and all related data deleted successfully",
      });
    } catch (error) {
      console.error("DELETE ACCOUNT ERROR:", error);
      return res.status(500).json({ message: "Failed to delete account" });
    }
  }
);

export { routerRegister };
