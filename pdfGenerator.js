import PDFDocument from "pdfkit";
import fs from "fs";
import QRCode from "qrcode";

// Function to generate certificate PDF
export async function generateCertificate(data) {
    const { studentName, courseName, issueDate, txHash, outputFile } = data;

    // Generate QR code for verification link
    const qrCodeData = await QRCode.toDataURL(`http://localhost:5000/verify/${txHash}`);

    // Create PDF document
    const doc = new PDFDocument({
        size: "A4",
        layout: "landscape",
        margins: { top: 50, bottom: 50, left: 50, right: 50 }
    });

    // Output file path
    const outputPath = `certificates/${outputFile}.pdf`;
    doc.pipe(fs.createWriteStream(outputPath));

    // Background & Border
    doc.rect(0, 0, doc.page.width, doc.page.height).fill("#f8f9fa");
    doc.rect(20, 20, doc.page.width - 40, doc.page.height - 40).stroke("#3a57e8").lineWidth(5);

    // Title
    doc.fontSize(36).fillColor("#3a57e8").text("Degree Certificate", { align: "center", underline: true });

    // Student Info
    doc.moveDown(2);
    doc.fontSize(20).fillColor("#000").text("This is to certify that", { align: "center" });
    doc.moveDown(1);
    doc.fontSize(28).fillColor("#000").text(studentName, { align: "center", bold: true });
    doc.moveDown(1);
    doc.fontSize(20).fillColor("#000").text(`has successfully completed the course`, { align: "center" });
    doc.moveDown(1);
    doc.fontSize(24).fillColor("#3a57e8").text(courseName, { align: "center", bold: true });

    // Issue Date & Tx Hash
    doc.moveDown(2);
    doc.fontSize(16).fillColor("#555").text(`Date of Issue: ${issueDate}`, { align: "center" });
    doc.moveDown(0.5);
    doc.fontSize(14).fillColor("#555").text(`Blockchain Hash: ${txHash}`, { align: "center" });

    // Add QR code
    const qrImg = qrCodeData.replace(/^data:image\/png;base64,/, "");
    doc.image(Buffer.from(qrImg, "base64"), doc.page.width / 2 - 50, doc.page.height - 150, { width: 100, height: 100 });

    doc.end();
    return outputPath;
}
