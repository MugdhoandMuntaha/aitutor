import 'dart:convert';
import 'dart:typed_data';

import 'package:aitutor/core/providers/app_providers.dart';
import 'package:aitutor/features/ai_tutor/domain/services/chat_note_exporter.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/save_chat_note_dialog.dart';
import 'package:aitutor/shared/models/chat_message_model.dart';
import 'package:aitutor/shared/models/course_model.dart';
import 'package:aitutor/shared/models/document_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class _TestCoursesNotifier extends CoursesNotifier {
  _TestCoursesNotifier(List<CourseModel> initial) : super() {
    state = initial;
  }
}

class _FakeDocumentsNotifier extends DocumentsNotifier {
  final List<({String courseId, String title, String? fileName, int? pages, int bytesLen})>
      recordedUploads = [];

  _FakeDocumentsNotifier(super.ref) : super() {
    state = [];
  }

  @override
  Future<void> uploadDocument({
    required String courseId,
    required String title,
    required String fullText,
    int? pageCountOverride,
    Uint8List? rawFileBytes,
    String? fileName,
  }) async {
    recordedUploads.add((
      courseId: courseId,
      title: title,
      fileName: fileName,
      pages: pageCountOverride,
      bytesLen: rawFileBytes?.length ?? 0,
    ));
    state = [
      DocumentModel(
        id: 'exported-${recordedUploads.length}',
        courseId: courseId,
        title: title,
        fileType: fileName != null && fileName.endsWith('.md') ? 'md' : 'pdf',
        pageCount: pageCountOverride ?? 1,
        chunkCount: 1,
        createdAt: DateTime.now(),
        fullContent: fullText,
      ),
      ...state,
    ];
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: '', isOptional: true);
  });

  final sampleMessages = [
    ChatMessage(
      id: 'm1',
      role: 'user',
      text: 'Explain Coffman deadlock conditions briefly.',
      timestamp: DateTime(2026, 11, 25, 10, 0),
    ),
    ChatMessage(
      id: 'm2',
      role: 'assistant',
      text:
          '## Deadlock Conditions\nMutual exclusion → Hold & Wait → No preemption → Circular wait.\nTime bound: O(n) ≤ O(n²).',
      citations: [
        Citation(
          documentTitle: 'OS_Ch6.pdf',
          pageNumber: 12,
          snippet: 'Four necessary conditions for deadlock.',
        ),
      ],
      timestamp: DateTime(2026, 11, 25, 10, 1),
    ),
  ];

  test('ChatNoteExporter generates Markdown and parseable PDF with Unicode symbols', () async {
    final draft = ChatNoteExporter.buildEditableDraftFromMessages(sampleMessages);
    expect(draft, contains('### You'));
    expect(draft, contains('### Academic Tutor'));
    expect(draft, contains('> Sources: OS_Ch6.pdf (p.12)'));

    final md = await ChatNoteExporter.exportToBytes(
      title: 'Deadlocks Study Guide',
      bodyText: draft,
      format: ChatNoteFormat.markdown,
      courseLabel: 'CSE321 — Operating Systems',
      timestamp: DateTime(2026, 11, 25, 10, 5),
    );
    expect(md.fileName, 'Deadlocks Study Guide.md');
    final decodedMd = utf8.decode(md.bytes);
    expect(decodedMd, contains('# Deadlocks Study Guide'));
    expect(decodedMd, contains('Course: CSE321 — Operating Systems'));
    expect(decodedMd, contains('Circular wait'));

    final pdf = await ChatNoteExporter.exportToBytes(
      title: 'Deadlocks Study Guide',
      bodyText: draft,
      format: ChatNoteFormat.pdf,
      courseLabel: 'CSE321 — Operating Systems',
      timestamp: DateTime(2026, 11, 25, 10, 5),
    );
    expect(pdf.fileName, 'Deadlocks Study Guide.pdf');
    expect(utf8.decode(pdf.bytes.sublist(0, 4)), '%PDF');
    expect(pdf.pageCount, greaterThanOrEqualTo(1));

    // Confirm generated PDF parses back cleanly via Syncfusion PdfDocument.
    final parsed = PdfDocument(inputBytes: pdf.bytes);
    expect(parsed.pages.count, pdf.pageCount);
    final extracted = PdfTextExtractor(parsed).extractText();
    expect(extracted, contains('Deadlocks Study Guide'));
    expect(extracted, contains('Deadlock Conditions'));
    parsed.dispose();
  });

  testWidgets('SaveChatNoteDialog lets user choose course folder, format, excerpt, and save note', (
    tester,
  ) async {
    final courses = [
      CourseModel(
        id: 'c-os',
        title: 'Operating Systems',
        code: 'CSE321',
        semester: 'Fall 2026',
      ),
      CourseModel(
        id: 'c-algo',
        title: 'Algorithms',
        code: 'CSE221',
        semester: 'Fall 2026',
      ),
    ];

    late _FakeDocumentsNotifier fakeDocs;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coursesProvider.overrideWith((_) => _TestCoursesNotifier(courses)),
          documentsProvider.overrideWith((ref) {
            fakeDocs = _FakeDocumentsNotifier(ref);
            return fakeDocs;
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => SaveChatNoteDialog.show(
                    context,
                    selectedMessages: sampleMessages,
                    initialCourse: courses[0],
                    sessionTitle: 'OS Review',
                  ),
                  child: const Text('Open Export'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Export'));
    await tester.pumpAndSettle();

    expect(find.text('Save Chat Portion as Note'), findsOneWidget);
    expect(find.text('2 messages selected · Explain Coffman deadlock conditions briefly. Notes.pdf'), findsOneWidget);

    // Switch destination course to Algorithms (CSE221)
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CSE221 — Algorithms').last);
    await tester.pumpAndSettle();

    // Switch format to Markdown
    await tester.tap(find.text('Markdown'));
    await tester.pumpAndSettle();

    // Update filename and trimmed excerpt
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Custom Deadlock Note');
    await tester.enterText(fields.at(1), 'Key takeaway: break circular wait.');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Markdown to Folder'));
    await tester.pumpAndSettle();

    expect(fakeDocs.recordedUploads.length, 1);
    final upload = fakeDocs.recordedUploads.first;
    expect(upload.courseId, 'c-algo');
    expect(upload.fileName, 'Custom Deadlock Note.md');
    expect(upload.bytesLen, greaterThan(0));
  });
}
