import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class BulletinPdfService {
  static Future<void> exportBulletinPdf({
    required String studentName,
    required String matricule,
    required String promotion,
    required List<dynamic> grades,
    required double generalAverage,
    String academicYear = '2026',
  }) async {
    final pdf = pw.Document();

    final String cleanName = studentName.trim().isEmpty
        ? 'Étudiant(e)'
        : studentName.trim();
    final String cleanMatricule = matricule.trim().isEmpty
        ? 'N/A'
        : matricule.trim();
    final String cleanPromotion = promotion.trim().isEmpty
        ? 'N/A'
        : promotion.trim();

    final String mention = _getMention(generalAverage);
    final bool isAdmitted = generalAverage >= 10.0;
    final String decision = isAdmitted ? 'ADMIS(E)' : 'AJOURNÉ(E)';

    final DateTime now = DateTime.now();
    final String dateEdition =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    final List<List<String>> tableData = grades.isEmpty
        ? [
            ['-', 'Aucune note disponible pour cet étudiant', '-', '-', '-'],
          ]
        : grades.map((item) {
            final String code = (item['code'] ?? item['course_code'] ?? '')
                .toString()
                .trim();
            final String title = (item['title'] ?? item['course_title'] ?? '')
                .toString()
                .trim();
            final double cc = _parseDouble(item['cc_score']);
            final double exam = _parseDouble(item['exam_score']);
            final double avg = _parseDouble(
              item['average'] ?? item['final_score'] ?? item['grade'],
            );

            return [
              code.isEmpty ? '-' : code,
              title.isEmpty ? 'Cours sans titre' : title,
              cc.toStringAsFixed(2),
              exam.toStringAsFixed(2),
              avg.toStringAsFixed(2),
            ];
          }).toList();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.indigo900,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'ACADÉMIX',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Gestion des Notes et Bulletins Académiques',
                          style: const pw.TextStyle(
                            color: PdfColors.indigo100,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'BULLETIN DE NOTES',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Édité le : $dateEdition',
                          style: const pw.TextStyle(
                            color: PdfColors.indigo100,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Étudiant(e) : $cleanName',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Matricule : $cleanMatricule',
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'Promotion : $cleanPromotion',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Année académique : $academicYear',
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                  fontSize: 10,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.indigo700,
                ),
                cellStyle: const pw.TextStyle(fontSize: 10),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 7,
                ),
                rowDecoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                  ),
                ),
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.center,
                  3: pw.Alignment.center,
                  4: pw.Alignment.centerRight,
                },
                headers: const [
                  'Code',
                  'Cours',
                  'CC / 20',
                  'Examen / 20',
                  'Moyenne / 20',
                ],
                data: tableData,
              ),
              pw.SizedBox(height: 20),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.indigo700, width: 1.5),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Moyenne générale : ${generalAverage.toStringAsFixed(2)} / 20',
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.indigo900,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Mention : $mention',
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: pw.BoxDecoration(
                        color: isAdmitted
                            ? PdfColors.green100
                            : PdfColors.red100,
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        'Décision : $decision',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                          color: isAdmitted
                              ? PdfColors.green900
                              : PdfColors.red900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.Spacer(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Généré par AcadémiX',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey600,
                    ),
                  ),
                  pw.Column(
                    children: [
                      pw.Text(
                        'Direction Académique',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 24),
                      pw.Text(
                        '_______________________',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    final String safeName = cleanName
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^\w\-]'), '');
    final String safeMatricule = cleanMatricule.replaceAll(
      RegExp(r'[^\w\-]'),
      '_',
    );

    await Printing.layoutPdf(
      name: 'Bulletin_${safeMatricule}_$safeName.pdf',
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.').trim()) ?? 0.0;
  }

  static String _getMention(double avg) {
    if (avg >= 16) return 'Très Bien';
    if (avg >= 14) return 'Bien';
    if (avg >= 12) return 'Assez Bien';
    if (avg >= 10) return 'Passable';
    return 'Insuffisant';
  }
}
