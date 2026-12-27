import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'dashboard_service.dart';
import 'export_file_stub.dart'
    if (dart.library.io) 'export_file_io.dart'
    as platform;
import 'export_result.dart';

class TransactionExportService {
  TransactionExportService._();

  static final instance = TransactionExportService._();

  final _dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
  final _money = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '\u20B9',
    decimalDigits: 2,
  );

  Future<ExportResult> writeCsv({
    required String accountName,
    required List<AccountTransaction> transactions,
  }) async {
    final rows = <List<String>>[
      ['Account', accountName],
      [],
      [
        'Date',
        'Description',
        'Type',
        'Category',
        'Subcategory',
        'Payment type',
        'Amount',
        'Balance after',
      ],
      ...transactions.map(
        (transaction) => [
          _dateFormat.format(
            transaction.date?.toLocal() ??
                DateTime.fromMillisecondsSinceEpoch(0),
          ),
          transaction.description,
          _typeLabel(transaction.type),
          transaction.category ?? '',
          transaction.subcategory ?? '',
          transaction.paymentType ?? '',
          _money.format(transaction.amount),
          _money.format(transaction.balanceAfter),
        ],
      ),
    ];
    final csv = rows.map((row) => row.map(_escapeCsv).join(',')).join('\r\n');
    return _exportFile(
      'transactions_${_stamp()}.csv',
      utf8.encode('\uFEFF$csv'),
      'text/csv;charset=utf-8',
    );
  }

  Future<ExportResult> writePdf({
    required String accountName,
    required List<AccountTransaction> transactions,
  }) async {
    final font = pw.Font.ttf(
      (await rootBundle.load('assets/fonts/arial.ttf')).buffer.asByteData(),
    );
    final boldFont = pw.Font.ttf(
      (await rootBundle.load('assets/fonts/arialbd.ttf')).buffer.asByteData(),
    );
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: font, bold: boldFont),
        header: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Expense Manager',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              '$accountName · Transactions',
              style: const pw.TextStyle(fontSize: 11),
            ),
            pw.SizedBox(height: 12),
          ],
        ),
        build: (_) => [
          pw.TableHelper.fromTextArray(
            headers: const [
              'Date',
              'Description',
              'Type',
              'Category',
              'Amount',
              'Balance',
            ],
            data: transactions
                .map(
                  (transaction) => [
                    _dateFormat.format(
                      transaction.date?.toLocal() ??
                          DateTime.fromMillisecondsSinceEpoch(0),
                    ),
                    transaction.description,
                    _typeLabel(transaction.type),
                    transaction.category ?? '—',
                    _money.format(transaction.amount),
                    _money.format(transaction.balanceAfter),
                  ],
                )
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 8,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.all(5),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.3),
              1: pw.FlexColumnWidth(2.2),
              2: pw.FlexColumnWidth(1),
              3: pw.FlexColumnWidth(1.4),
              4: pw.FlexColumnWidth(1.2),
              5: pw.FlexColumnWidth(1.2),
            },
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Transactions: ${transactions.length}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
    return _exportFile(
      'transactions_${_stamp()}.pdf',
      await document.save(),
      'application/pdf',
    );
  }

  Future<ExportResult> _exportFile(
    String name,
    List<int> bytes,
    String mimeType,
  ) => platform.exportFile(name: name, bytes: bytes, mimeType: mimeType);

  String _escapeCsv(String value) {
    if (!value.contains(',') && !value.contains('"') && !value.contains('\n')) {
      return value;
    }
    return '"${value.replaceAll('"', '""')}"';
  }

  String _stamp() => DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());

  String _typeLabel(String type) => switch (type) {
    'income' => 'Income',
    'expense' => 'Expense',
    'transfer-in' => 'Transfer in',
    'transfer-out' => 'Transfer out',
    _ => type,
  };
}
