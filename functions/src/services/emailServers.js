// src/services/emailServers.js

import dotenv from "dotenv";
import Brevo from "@getbrevo/brevo";

dotenv.config();

if (!process.env.BREVO_API_KEY) {
  throw new Error("BREVO_API_KEY missing in environment");
}

if (!process.env.SENDER_EMAIL || !process.env.SENDER_NAME) {
  throw new Error(
    "SENDER_EMAIL or SENDER_NAME missing in environment"
  );
}

// ----------------------------------------------------
// BREVO API CONFIG
// ----------------------------------------------------

const apiInstance = new Brevo.TransactionalEmailsApi();

apiInstance.authentications.apiKey.apiKey = process.env.BREVO_API_KEY;

// ----------------------------------------------------
// COMMON EMAIL SENDER
// ----------------------------------------------------

async function sendEmail({
  toEmail,
  subject,
  htmlContent,
}) {
  try {
    //console.log("📨 Sending email to:", toEmail);

    const response = await Promise.race([
      apiInstance.sendTransacEmail({
        sender: {
          email: process.env.SENDER_EMAIL,
          name: process.env.SENDER_NAME,
        },

        to: [
          {
            email: toEmail,
          },
        ],

        subject,
        htmlContent,
      }),

      new Promise((_, reject) =>
        setTimeout(
          () => reject(new Error("Brevo timeout")),
          15000
        )
      ),
    ]);

    //console.log("✅ Email sent successfully");

    return response;
  } catch (error) {
    //console.error("❌ EMAIL SEND ERROR:", error);

    throw new Error(
      error?.message || "Failed to send email"
    );
  }
}

// ----------------------------------------------------
// GENERAL OTP EMAIL
// ----------------------------------------------------

export async function sendOtpEmail(toEmail, otp) {
  return await sendEmail({
    toEmail,

    subject: "Your Email Verification Code",

    htmlContent: `
      <p>Your OTP is <strong>${otp}</strong></p>
      <p>This OTP is valid for 5 minutes.</p>
    `,
  });
}

// ----------------------------------------------------
// ACCOUNT CREATION OTP
// ----------------------------------------------------

export async function sendRegisterOtpEmail(
  toEmail,
  otp
) {
  return await sendEmail({
    toEmail,

    subject: "Inventory Manager – Verify Your Account",

    htmlContent: `
      <div style="font-family: Arial, sans-serif; line-height: 1.6;">
        <h2 style="color:#0246a6;">Welcome to Inventory Manager</h2>

        <p>Thank you for creating an account.</p>

        <p>Your verification OTP is:</p>

        <h1 style="letter-spacing:4px;">${otp}</h1>

        <p>
          This OTP is valid for
          <strong>5 minutes</strong>.
        </p>

        <p>
          Please enter this code to complete your registration.
        </p>

        <hr />

        <p style="font-size:12px;color:#666;">
          If you did not request this, please ignore this email.
        </p>
      </div>
    `,
  });
}

// ----------------------------------------------------
// FORGOT PASSWORD OTP
// ----------------------------------------------------

export async function sendForgotPasswordOtpEmail(
  toEmail,
  otp
) {
  return await sendEmail({
    toEmail,

    subject: "Inventory Manager – Reset Your Password",

    htmlContent: `
      <div style="font-family: Arial, sans-serif; line-height: 1.6;">
        <h2 style="color:#0246a6;">
          Password Reset Request
        </h2>

        <p>
          We received a request to reset your Inventory Manager password.
        </p>

        <p>Your OTP is:</p>

        <h1 style="letter-spacing:4px;">${otp}</h1>

        <p>
          This OTP is valid for
          <strong>5 minutes</strong>.
        </p>

        <p>
          Enter this code to create a new password.
        </p>

        <hr />

        <p style="font-size:12px;color:#666;">
          If you did not request a password reset,
          you can safely ignore this email.
        </p>
      </div>
    `,
  });
}

// ----------------------------------------------------
// DELETE ACCOUNT OTP
// ----------------------------------------------------

export async function sendDeleteAccountOtpEmail(
  toEmail,
  otp
) {
  return await sendEmail({
    toEmail,

    subject:
      "Inventory Manager – Confirm Account Deletion",

    htmlContent: `
      <div style="font-family: Arial, sans-serif; line-height: 1.6;">
        <h2 style="color:#dc2626;">
          Account Deletion Confirmation
        </h2>

        <p>
          You requested to delete your
          <strong>Inventory Manager</strong> account.
        </p>

        <p>Your OTP is:</p>

        <h1 style="letter-spacing:4px;">${otp}</h1>

        <p>
          Entering this OTP will permanently delete your account.
        </p>

        <p>
          <strong>
            This action is irreversible.
          </strong>
        </p>

        <p>
          This OTP is valid for
          <strong>5 minutes</strong>.
        </p>

        <hr />

        <p style="font-size:12px;color:#666;">
          If you did not request this,
          please ignore this email.
        </p>
      </div>
    `,
  });
}