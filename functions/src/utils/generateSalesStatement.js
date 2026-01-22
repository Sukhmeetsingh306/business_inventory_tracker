import PDFDocument from "pdfkit";

async function generateSalesStatementPDF(period, param) {
  const salesData = await fetchSalesDataFilteredByPeriod(period, param);
  if (!salesData || salesData.length === 0) {
    return null;
  }

  return new Promise((resolve, reject) => {
    try {
      const doc = new PDFDocument({ size: "A4", margin: 50 });
      const buffers = [];

      doc.on("data", buffers.push.bind(buffers));
      doc.on("end", () => resolve(Buffer.concat(buffers)));

      // Header
      doc.fontSize(18).text("Sales Statement", { align: "center" });
      doc.moveDown();
      doc.fontSize(12).text(`Period: ${period.toUpperCase()} - ${param}`, {
        align: "center",
      });
      doc.moveDown();

      // Table Headers
      doc.font("Helvetica-Bold");
      doc.text("Date", 50, doc.y, { continued: true });
      doc.text("Invoice No.", 150, doc.y, { continued: true });
      doc.text("Customer", 250, doc.y, { continued: true });
      doc.text("Amount (₹)", 400, doc.y);
      doc.moveDown();

      doc.font("Helvetica");
      for (const sale of salesData) {
        doc.text(formatDate(sale.date), 50, doc.y, { continued: true });
        doc.text(sale.invoiceNo || "N/A", 150, doc.y, { continued: true });
        doc.text(sale.customerName, 250, doc.y, { continued: true });
        doc.text(sale.grandTotal.toFixed(2), 400, doc.y);
        doc.moveDown();
      }

      // Summary
      const totalAmount = salesData.reduce((sum, s) => sum + s.grandTotal, 0);
      doc.moveDown();
      doc.font("Helvetica-Bold");
      doc.text(`Total Sales Amount: ₹${totalAmount.toFixed(2)}`, {
        align: "right",
      });

      doc.end();
    } catch (err) {
      reject(err);
    }
  });
}

// Mock helper for date formatting
function formatDate(date) {
  const d = new Date(date);
  return d.toISOString().split("T")[0];
}

export default generateSalesStatementPDF;
