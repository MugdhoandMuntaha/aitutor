import 'dart:typed_data';

import 'package:aitutor/core/providers/app_providers.dart';
import 'package:aitutor/features/courses/domain/course_file_type.dart';
import 'package:aitutor/features/courses/presentation/courses_screen.dart';
import 'package:aitutor/features/courses/presentation/widgets/course_folder_card.dart';
import 'package:aitutor/features/courses/presentation/widgets/file_preview_modal.dart';
import 'package:aitutor/features/documents/presentation/document_upload_screen.dart';
import 'package:aitutor/shared/models/course_model.dart';
import 'package:aitutor/shared/models/document_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestCoursesNotifier extends CoursesNotifier {
  _TestCoursesNotifier(List<CourseModel> initial) : super() {
    state = initial;
  }
}

class _TestDocumentsNotifier extends DocumentsNotifier {
  _TestDocumentsNotifier(super.ref, List<DocumentModel> initial) {
    state = initial;
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: '', isOptional: true);
  });

  // Valid 1x1 transparent PNG bytes.
  final pngBytes = Uint8List.fromList(<int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ]);

  final course = CourseModel(
    id: 'c-1',
    title: 'Operating Systems',
    code: 'CS301',
    semester: 'Fall 2026',
    masteryScore: 84,
  );

  final sampleDocs = [
    DocumentModel(
      id: 'd-pdf',
      courseId: 'c-1',
      title: 'Deadlocks.pdf',
      fileType: 'pdf',
      pageCount: 14,
      chunkCount: 20,
      createdAt: DateTime(2026, 11, 25),
      fullContent: 'Coffman conditions for deadlock.',
    ),
    DocumentModel(
      id: 'd-doc',
      courseId: 'c-1',
      title: 'Lab_Report_Template.docx',
      fileType: 'docx',
      pageCount: 3,
      chunkCount: 4,
      createdAt: DateTime(2026, 11, 25),
      fullContent: 'Lab report instructions and rubric.',
    ),
    DocumentModel(
      id: 'd-img',
      courseId: 'c-1',
      title: 'Memory_Layout.png',
      fileType: 'png',
      pageCount: 1,
      chunkCount: 1,
      createdAt: DateTime(2026, 11, 25),
      fullContent: 'Stack vs heap diagram.',
    ),
    DocumentModel(
      id: 'd-note',
      courseId: 'c-1',
      title: 'Lecture_Summary.md',
      fileType: 'md',
      pageCount: 2,
      chunkCount: 3,
      createdAt: DateTime(2026, 11, 25),
      fullContent: '# Scheduling\nRound-robin time quantum notes.',
    ),
    DocumentModel(
      id: 'd-other',
      courseId: 'c-1',
      title: 'Kernel_Starter.zip',
      fileType: 'zip',
      pageCount: 1,
      chunkCount: 1,
      createdAt: DateTime(2026, 11, 25),
    ),
  ];

  test('CourseFileTypeResolver classifies PDF, docs, images, notes, and other files', () {
    expect(CourseFileTypeResolver.resolveCategory(sampleDocs[0]), CourseFileCategory.pdf);
    expect(CourseFileTypeResolver.resolveCategory(sampleDocs[1]), CourseFileCategory.document);
    expect(CourseFileTypeResolver.resolveCategory(sampleDocs[2]), CourseFileCategory.image);
    expect(CourseFileTypeResolver.resolveCategory(sampleDocs[3]), CourseFileCategory.note);
    expect(CourseFileTypeResolver.resolveCategory(sampleDocs[4]), CourseFileCategory.other);
    expect(
      CourseFileTypeResolver.mimeTypeForName('Memory_Layout.png'),
      'image/png',
    );
    expect(
      CourseFileTypeResolver.mimeTypeForName('Kernel_Starter.zip'),
      'application/octet-stream',
    );
  });

  testWidgets('CourseFolderCard displays file breakdown and opens on tap', (tester) async {
    var opened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CourseFolderCard(
            course: course,
            files: sampleDocs,
            onOpen: () => opened = true,
            onUploadFile: () {},
            onEditCourse: () {},
            onDeleteCourse: () {},
          ),
        ),
      ),
    );

    expect(find.text('CS301'), findsOneWidget);
    expect(find.text('Operating Systems'), findsOneWidget);
    expect(find.text('Fall 2026 · 5 files'), findsOneWidget);
    expect(find.text('1 PDF · 1 Document · 1 Image · 1 Note · 1 File'), findsOneWidget);

    await tester.tap(find.text('Operating Systems'));
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('CoursesScreen opens folder, filters by category, and opens FilePreviewModal', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coursesProvider.overrideWith((_) => _TestCoursesNotifier([course])),
          documentsProvider.overrideWith((ref) => _TestDocumentsNotifier(ref, sampleDocs)),
          documentBytesCacheProvider.overrideWith((_) => {'d-img': pngBytes}),
        ],
        child: const MaterialApp(
          home: CoursesScreen(),
        ),
      ),
    );
    await tester.pump();

    // Root view shows Course Folders
    expect(find.text('Course Folders'), findsOneWidget);
    expect(find.text('Operating Systems'), findsOneWidget);

    // Tap folder to open it
    await tester.tap(find.text('Operating Systems'));
    await tester.pumpAndSettle();

    // Inside folder shows all 5 files and category chips
    expect(find.text('CS301 · Operating Systems'), findsOneWidget);
    expect(find.text('Deadlocks.pdf'), findsOneWidget);
    expect(find.text('Lab_Report_Template.docx'), findsOneWidget);
    expect(find.text('Memory_Layout.png'), findsOneWidget);
    expect(find.text('Lecture_Summary.md'), findsOneWidget);
    expect(find.text('Kernel_Starter.zip'), findsOneWidget);

    // Filter by Images
    await tester.tap(find.text('Images (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Memory_Layout.png'), findsOneWidget);
    expect(find.text('Deadlocks.pdf'), findsNothing);

    // Tap image file to open FilePreviewModal
    await tester.tap(find.text('Memory_Layout.png'));
    await tester.pumpAndSettle();
    expect(find.byType(FilePreviewModal), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    // Close preview modal
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();
    expect(find.byType(FilePreviewModal), findsNothing);

    // Switch filter to Notes and preview markdown note
    await tester.tap(find.text('Notes (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lecture_Summary.md'));
    await tester.pumpAndSettle();
    expect(find.byType(FilePreviewModal), findsOneWidget);
    expect(find.text('Scheduling'), findsOneWidget);

    // Close preview modal and test PDF fallback preview with notes
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();
    // Do not await showDialog; it resolves only when closed.
    showDialog<void>(
      context: tester.element(find.byType(CoursesScreen)),
      builder: (_) => FilePreviewModal(
        document: sampleDocs[0],
        localBytesLoader: (_) async => null,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FilePreviewModal), findsOneWidget);
    expect(find.text('Coffman conditions for deadlock.'), findsOneWidget);
  });

  testWidgets('DocumentUploadScreen uploads whole files without manual Pages field', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coursesProvider.overrideWith((_) => _TestCoursesNotifier([course])),
          documentsProvider.overrideWith(
            (ref) => _TestDocumentsNotifier(ref, sampleDocs),
          ),
        ],
        child: MaterialApp(
          home: DocumentUploadScreen(selectedCourse: course),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pages'), findsNothing);
    expect(find.text('Choose whole file from device'), findsOneWidget);
    expect(find.text('Upload & Save to Folder'), findsOneWidget);
  });
}
