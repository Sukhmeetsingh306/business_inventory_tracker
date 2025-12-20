// src/services/emailServers.js
import nodemailer from "nodemailer";
import dotenv from "dotenv";

// ✅ ENSURE env is loaded in this file
dotenv.config();

const transporter = nodemailer.createTransport({
  host: "smtp-relay.brevo.com",
  port: 587,
  secure: false, // MUST be false for port 587
  auth: {
    user: process.env.BREVO_LOGIN_KEY, // MUST be exactly "apikey"
    pass: process.env.BREVO_API_KEY, // MUST exist
  },
  tls: {
    rejectUnauthorized: false, // avoids TLS edge cases
  },
});

// ✅ Optional but HIGHLY recommended test
transporter.verify((error, success) => {
  if (error) {
    console.error("SMTP VERIFY ERROR:", error);
  } else {
    console.log("SMTP SERVER READY");
  }
});

export async function sendOtpEmail(toEmail, otp) {
  if (!process.env.BREVO_API_KEY) {
    throw new Error("BREVO_API_KEY missing in environment");
  }

  if (!process.env.SENDER_EMAIL || !process.env.SENDER_NAME) {
    throw new Error("SENDER_EMAIL or SENDER_NAME missing in environment");
  }

  await transporter.sendMail({
    from: `"${process.env.SENDER_NAME}" <${process.env.SENDER_EMAIL}>`,
    to: toEmail,
    subject: "Your Email Verification Code",
    html: `
      <p>Your OTP is <strong>${otp}</strong></p>
      <p>This OTP is valid for 5 minutes.</p>
    `,
  });
  // console.log("BREVO_API_KEY:", process.env.BREVO_API_KEY);
}
