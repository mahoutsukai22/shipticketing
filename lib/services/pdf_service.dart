import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';

class PdfService {
  static Future<Uint8List> generateTicketPdf(Booking booking, String passengerName) async {
    final pdf = pw.Document();
    final schedule = booking.schedule;
    
    final origin = schedule?.originPort?.city ?? schedule?.originPort?.name ?? 'Origin';
    final destination = schedule?.destinationPort?.city ?? schedule?.destinationPort?.name ?? 'Destination';
    final shipName = schedule?.ship?.name ?? 'Premium Vessel';
    final dateStr = schedule != null ? DateFormat('MMM dd, yyyy').format(schedule.departureTime) : 'N/A';
    final timeStr = schedule != null ? DateFormat('HH:mm').format(schedule.departureTime) : 'N/A';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(40),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('PORTIFY PASS', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.red)),
                    pw.Text('Ticket ID: #${booking.id.substring(0, 8).toUpperCase()}', style: const pw.TextStyle(fontSize: 12)),
                  ],
                ),
                pw.Divider(thickness: 2),
                pw.SizedBox(height: 20),
                pw.Text('VESSEL: $shipName', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('FROM', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                        pw.Text(origin, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('TO', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                        pw.Text(destination, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('PASSENGER', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                        pw.Text(passengerName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('DATE & TIME', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                        pw.Text('$dateStr @ $timeStr', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('SEATS', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                        pw.Text(booking.seats.join(', '), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('TOTAL PAID', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                        pw.Text('PHP ${booking.totalPrice.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                pw.Spacer(),
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text('PLEASE PRESENT THIS TICKET AT BOARDING', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 10),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: 'PORTIFY-TICKET-${booking.id}',
                        width: 120,
                        height: 120,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> printTicket(Booking booking, String passengerName) async {
    final pdfBytes = await generateTicketPdf(booking, passengerName);
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdfBytes);
  }

  static Future<void> shareTicket(Booking booking, String passengerName) async {
    final pdfBytes = await generateTicketPdf(booking, passengerName);
    await Printing.sharePdf(bytes: pdfBytes, filename: 'portify-ticket-${booking.id.substring(0, 8)}.pdf');
  }
}
