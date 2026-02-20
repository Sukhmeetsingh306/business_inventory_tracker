import PDFDocument from "pdfkit";
import Sale from "../models/Sale.js"; // adjust path if needed

async function fetchSalesDataFilteredByPeriod(period, param, userId) {

  let startDate, endDate;
  const now = new Date();

  if (period === "month") {
    const month = Number(param);
    const year = now.getFullYear();
    startDate = new Date(year, month - 1, 1);
    endDate = new Date(year, month, 0, 23, 59, 59);
  }

  if (period === "quarter") {
    const q = Number(param);
    const year = now.getFullYear();
    const map = {
      1: [3, 5],
      2: [6, 8],
      3: [9, 11],
      4: [0, 2],
    };
    const [start, end] = map[q];
    startDate = new Date(year, start, 1);
    endDate = new Date(year, end + 1, 0, 23, 59, 59);
  }

  if (period === "year") {
    const parts = param.split("-");
    const startYear = parseInt(parts[0]);
    const endYear = parseInt("20" + parts[1]);
    startDate = new Date(startYear, 3, 1);
    endDate = new Date(endYear, 2, 31, 23, 59, 59);
  }

  if (!startDate) startDate = new Date(2000, 0, 1);

  if (!endDate) endDate = new Date();

  const results = await Sale.find({
    createdBy: userId,
    invoiceDate: {
      $gte: startDate,
      $lte: endDate,
    },
  })
  .select(`
    invoiceNo
    invoiceDate
    customerName
    billedTo
    grandTotal
    paymentStatus
    paidAmount
    dueAmount
    status
    cancelledAt
  `)
  .sort({ invoiceDate: -1 });


  return results.map(s => s.toObject());
}


async function generateSalesStatementPDF(period, param, userId) {

  const salesData = await fetchSalesDataFilteredByPeriod(
    period,
    param,
    userId
  );

  if (!salesData || salesData.length === 0) {
    return null;
  }


  return new Promise((resolve, reject) => {

    try {

      const doc = new PDFDocument({
        size: "A4",
        margin: 40,
      });

      const buffers = [];

      doc.on("data", buffers.push.bind(buffers));

      doc.on("end", () => {
        resolve(Buffer.concat(buffers));
      });

      doc
        .fontSize(20)
        .text("SALES STATEMENT REPORT", {
          align: "center",
        });

      doc.moveDown(0.5);

      doc
        .fontSize(11)
        .text(`Period: ${period.toUpperCase()} - ${param}`, {
          align: "center",
        });
      doc.moveDown(1);

      const startY = doc.y;

      const col = {
        date: 40,
        invoice: 100,
        customer: 170,
        amount: 310,
        payment: 390,
        pending: 460,
        status: 530,
      };

      doc.text("Date", col.date, startY);
      doc.text("Invoice", col.invoice, startY);
      doc.text("Customer", col.customer, startY);
      doc.text("Amount", col.amount, startY, { width: 70, align: "right" });
      doc.text("Payment", col.payment, startY);
      doc.text("Pending", col.pending, startY, { width: 60, align: "right" });
      doc.text("Status", col.status, startY);
      doc.moveDown(0.5);

      let totalAmount = 0;

      let totalPending = 0;
      let totalReceived = 0;

      for (const sale of salesData) {
        const y = doc.y;
        const status = sale.status || "Confirmed";
        const isCancelled =
          status.toLowerCase() === "cancelled";
        const grandTotal =
          isCancelled ? 0 : Number(sale.grandTotal || 0);
        const paidAmount =
          isCancelled ? 0 : Number(sale.paidAmount || 0);
        const pendingAmount =
          isCancelled
            ? 0
            : sale.paymentStatus === "Partial" ||
              sale.paymentStatus === "Unpaid"
              ? Number(sale.dueAmount || 0)
              : 0;
        doc.text(formatDate(sale.invoiceDate), col.date, y);
        doc.text(
          sale.invoiceNo || "N/A",
          col.invoice,
          y
        );
        doc.text(
          sale.customerName || sale.billedTo || "N/A",
          col.customer,
          y,
          { width: 130, ellipsis: true }
        );
        doc.text(
          grandTotal.toFixed(2),
          col.amount,
          y,
          { width: 70, align: "right" }
        );
        doc.text(
          sale.paymentStatus || "Paid",
          col.payment,
          y
        );
        doc.text(
          pendingAmount.toFixed(2),
          col.pending,
          y,
          { width: 60, align: "right" }
        );
        doc.text(status, col.status, y);
        doc.moveDown(0.5);
        console.log('asd')
        totalAmount += grandTotal;
        totalReceived += paidAmount;
        totalPending += pendingAmount;
      }
      doc.moveDown(1);
      doc.text(
        `Total Sales Amount: ₹${totalAmount.toFixed(2)}`,
        { align: "right" }
      );
      doc.text(
        `Total Received: ₹${totalReceived.toFixed(2)}`,
        { align: "right" }
      );
      doc.text(
        `Total Pending: ₹${totalPending.toFixed(2)}`,
        { align: "right" }
      );
      doc.end();
    }
    catch (err) {
      reject(err);
    }
  });
}

function formatDate(date) {
  if (!date) return "";
  const d = new Date(date);
  return `${String(d.getDate()).padStart(2, "0")}-${String(
    d.getMonth() + 1
  ).padStart(2, "0")}-${d.getFullYear()}`;
}



export default generateSalesStatementPDF;
