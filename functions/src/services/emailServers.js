// src/services/emailServers.js
import nodemailer from "nodemailer";
import dotenv from "dotenv";

dotenv.config();

const transporter = nodemailer.createTransport({
  host: "smtp-relay.brevo.com",
  port: 587,
  secure: false,
  auth: {
    user: process.env.BREVO_LOGIN_KEY,
    pass: process.env.BREVO_API_KEY,
  },
  tls: {
    rejectUnauthorized: false,
  },
});

transporter.verify((error, success) => {
  if (error) {
    console.error("SMTP VERIFY ERROR:", error);
  } else {
    console.log("SMTP SERVER READY");
  }
});

// 🔐 GENERAL OTP (USED EVERYWHERE – DO NOT CHANGE)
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
}

export async function sendDeleteAccountOtpEmail(toEmail, otp) {
  await transporter.sendMail({
    from: `"${process.env.SENDER_NAME}" <${process.env.SENDER_EMAIL}>`,
    to: toEmail,
    subject: "Inventory Manager – Confirm Account Deletion",
    html: `
      <div style="font-family: Arial, sans-serif; line-height: 1.6;">
        <h2 style="color:#dc2626;">Account Deletion Confirmation</h2>
        <p>You requested to delete your <strong>Inventory Manager</strong> account.</p>
        <p>Your one-time password (OTP) is:</p>
        <h1 style="letter-spacing:4px;">${otp}</h1>
        <p>
          Entering this OTP will permanently delete your account.
          <br/>
          <strong>This action is irreversible.</strong>
          You will lose access to all your data.
        </p>
        <p>This OTP is valid for <strong>5 minutes</strong>.</p>
        <hr/>
        <p style="font-size:12px;color:#666;">
          If you did not request this, please ignore this email.
        </p>
      </div>
    `,
  });
}
