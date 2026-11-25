import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../services/gemini_service.dart';
import '../services/rag_engine.dart';
import '../services/elevenlabs_service.dart';
import '../services/supabase_service.dart';
import '../services/r2_storage_service.dart';
import '../../shared/models/course_model.dart';
import '../../shared/models/document_model.dart';
import '../../shared/models/chat_message_model.dart';
import '../../shared/models/chat_session_model.dart';
import '../../shared/models/ai_memory_model.dart';
import '../../shared/models/quiz_model.dart';
import '../../shared/models/user_profile_model.dart';
import '../../shared/models/study_task_model.dart';
import '../../features/courses/domain/course_file_type.dart';

// Services
final geminiServiceProvider = Provider<GeminiService>((ref) => GeminiService());
final ragEngineProvider = Provider<RAGEngine>((ref) {
  final gemini = ref.watch(geminiServiceProvider);
  return RAGEngine(gemini);
});
final elevenLabsServiceProvider = Provider<ElevenLabsService>((ref) => ElevenLabsService());

// Selected Course State
final selectedCourseProvider = StateProvider<CourseModel?>((ref) => null);

// Tutor Mode State: 'direct', 'socratic', 'beginner', 'exam'
final tutorModeProvider = StateProvider<String>((ref) => 'direct');

// Voice Speaking State
final isVoiceEnabledProvider = StateProvider<bool>((ref) => false);

// Theme Mode State: Light Theme Default
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

// -------------------------------------------------------------
// User Profile Notifier
// -------------------------------------------------------------
class UserProfileNotifier extends StateNotifier<UserProfileModel> {
  UserProfileNotifier() : super(
    UserProfileModel(
      id: '550e8400-e29b-41d4-a716-446655440000',
      fullName: 'Student User',
      email: '',
      university: '',
      major: '',
      academicYear: '',
      avatarPreset: 'scholar',
      streakDays: 0,
      dailyGoalMinutes: 60,
      todayStudyMinutes: 0,
    ),
  ) {
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    // 1. Load from local SharedPreferences for instant responsiveness & offline resilience
    try {
      final prefs = await SharedPreferences.getInstance();
      final localPath = prefs.getString('profile_avatar_path');
      final localPreset = prefs.getString('profile_avatar_preset');
      final localName = prefs.getString('profile_full_name');
      final localEmail = prefs.getString('profile_email');
      final localUni = prefs.getString('profile_university');
      final localMajor = prefs.getString('profile_major');
      final localYear = prefs.getString('profile_academic_year');

      if (localName != null || localPath != null || localPreset != null) {
        state = state.copyWith(
          fullName: localName ?? state.fullName,
          email: localEmail ?? state.email,
          university: localUni ?? state.university,
          major: localMajor ?? state.major,
          academicYear: localYear ?? state.academicYear,
          avatarPath: localPath,
          avatarPreset: localPreset ?? state.avatarPreset,
        );
      }
    } catch (e) {
      debugPrint("⚠️ SharedPreferences profile load error: $e");
    }

    // 2. Fetch from Supabase remote database & merge
    try {
      final remote = await SupabaseService.fetchUserProfile();
      if (remote != null) {
        String? mergedPath = _isRenderableAvatarPath(remote.avatarPath)
            ? remote.avatarPath
            : null;
        if (_isRenderableAvatarPath(state.avatarPath)) {
          mergedPath = state.avatarPath;
        }
        state = remote.copyWith(avatarPath: mergedPath);
        _saveToSharedPreferences(state);
      }
    } catch (e) {
      debugPrint("⚠️ Supabase profile sync error: $e");
    }
  }

  bool _isRenderableAvatarPath(String? path) {
    if (path == null || path.isEmpty) return false;
    if (path.startsWith('data:image/') ||
        path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('blob:')) {
      return true;
    }
    if (!kIsWeb) {
      try {
        return File(path).existsSync();
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  Future<void> _saveToSharedPreferences(UserProfileModel profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (profile.avatarPath != null && profile.avatarPath!.isNotEmpty) {
        await prefs.setString('profile_avatar_path', profile.avatarPath!);
      } else {
        await prefs.remove('profile_avatar_path');
      }
      await prefs.setString('profile_avatar_preset', profile.avatarPreset);
      await prefs.setString('profile_full_name', profile.fullName);
      await prefs.setString('profile_email', profile.email);
      await prefs.setString('profile_university', profile.university);
      await prefs.setString('profile_major', profile.major);
      await prefs.setString('profile_academic_year', profile.academicYear);
    } catch (e) {
      debugPrint("⚠️ SharedPreferences save error: $e");
    }
  }

  void updateProfile({
    String? fullName,
    String? email,
    String? university,
    String? major,
    String? academicYear,
    String? avatarPath,
    String? avatarPreset,
    int? dailyGoalMinutes,
  }) {
    state = state.copyWith(
      fullName: fullName,
      email: email,
      university: university,
      major: major,
      academicYear: academicYear,
      avatarPath: avatarPath,
      avatarPreset: avatarPreset,
      dailyGoalMinutes: dailyGoalMinutes,
    );
    _saveToSharedPreferences(state);
    SupabaseService.saveUserProfile(state);
  }

  Future<void> setAvatarBytes(
    Uint8List bytes, {
    String? extension,
    String? sourcePath,
  }) async {
    try {
      final previousAvatar = state.avatarPath;
      final rawExt = (extension ??
              (sourcePath != null && sourcePath.contains('.')
                  ? sourcePath.split('.').last
                  : 'png'))
          .toLowerCase();
      final mimeSubType = rawExt == 'jpg' ? 'jpeg' : rawExt;
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      String persistentPath = 'data:image/$mimeSubType;base64,${base64Encode(bytes)}';

      if (!kIsWeb) {
        final appDocDir = await getApplicationDocumentsDirectory();
        final savedFile = File('${appDocDir.path}/profile_avatar_$timestamp.$rawExt');
        await savedFile.writeAsBytes(bytes, flush: true);
        persistentPath = savedFile.path;
      }

      if (CloudflareR2Service.isConfigured) {
        final uploadedUrl = await CloudflareR2Service.uploadBytes(
          remotePath: 'avatars/profile_${state.id}_$timestamp.$rawExt',
          bytes: bytes,
          contentType: 'image/$mimeSubType',
        );
        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          persistentPath = uploadedUrl;
          if (previousAvatar != null &&
              previousAvatar.startsWith('http') &&
              previousAvatar != uploadedUrl) {
            CloudflareR2Service.deleteObject(previousAvatar);
          }
        }
      }

      state = state.copyWith(avatarPath: persistentPath);
      await _saveToSharedPreferences(state);
      await SupabaseService.saveUserProfile(state);
    } catch (e) {
      debugPrint("❌ Error persisting avatar bytes: $e");
    }
  }

  Future<void> setAvatarPath(String sourcePath) async {
    if (kIsWeb) return;
    try {
      final sourceFile = File(sourcePath);
      if (await sourceFile.exists()) {
        final bytes = await sourceFile.readAsBytes();
        final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'png';
        await setAvatarBytes(bytes, extension: ext, sourcePath: sourcePath);
      }
    } catch (e) {
      debugPrint("❌ Error persisting avatar path: $e");
    }
  }

  Future<void> setAvatarPreset(String preset) async {
    final previousAvatar = state.avatarPath;
    state = UserProfileModel(
      id: state.id,
      fullName: state.fullName,
      email: state.email,
      university: state.university,
      major: state.major,
      academicYear: state.academicYear,
      avatarPath: null,
      avatarPreset: preset,
      streakDays: state.streakDays,
      dailyGoalMinutes: state.dailyGoalMinutes,
      todayStudyMinutes: state.todayStudyMinutes,
    );
    await _saveToSharedPreferences(state);
    await SupabaseService.saveUserProfile(state);
    if (previousAvatar != null && previousAvatar.startsWith('http')) {
      CloudflareR2Service.deleteObject(previousAvatar);
    }
  }

  void incrementStudyTime(int minutes) {
    state = state.copyWith(todayStudyMinutes: state.todayStudyMinutes + minutes);
    _saveToSharedPreferences(state);
    SupabaseService.saveUserProfile(state);
  }
}

final userProfileProvider = StateNotifierProvider<UserProfileNotifier, UserProfileModel>((ref) {
  return UserProfileNotifier();
});

// -------------------------------------------------------------
// Courses Notifier - Full CRUD
// -------------------------------------------------------------
// Courses Notifier - Full Local & Cloud Persistence
// -------------------------------------------------------------
class CoursesNotifier extends StateNotifier<List<CourseModel>> {
  static const String _prefKey = 'local_courses_v1';

  CoursesNotifier() : super([]) {
    _initCourses();
  }

  Future<void> _saveToSharedPreferences(List<CourseModel> courses) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(courses.map((c) => c.toJson()).toList());
      await prefs.setString(_prefKey, encoded);
    } catch (e) {
      debugPrint("⚠️ Courses SharedPreferences save error: $e");
    }
  }

  Future<void> _initCourses() async {
    List<CourseModel> loaded = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_prefKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonString);
        loaded = list.map((item) => CourseModel.fromJson(item)).toList();
        state = loaded;
      }
    } catch (e) {
      debugPrint("⚠️ SharedPreferences courses load error: $e");
    }

    try {
      final remoteCourses = await SupabaseService.fetchCourses();
      if (remoteCourses.isNotEmpty) {
        final Map<String, CourseModel> courseMap = {for (final c in loaded) c.id: c};
        for (final rc in remoteCourses) {
          courseMap[rc.id] = rc;
        }
        final merged = courseMap.values.toList();
        state = merged;
        await _saveToSharedPreferences(merged);
      }
    } catch (e) {
      debugPrint("⚠️ Supabase fetchCourses error: $e");
    }
  }

  void addCourse({
    required String title,
    required String code,
    required String colorHex,
    String semester = 'Fall 2026',
  }) {
    final newCourse = CourseModel(
      id: const Uuid().v4(),
      title: title,
      code: code,
      semester: semester,
      colorHex: colorHex,
      documentCount: 0,
      masteryScore: 0,
    );
    state = [...state, newCourse];
    _saveToSharedPreferences(state);
    SupabaseService.saveCourse(newCourse);
  }

  void updateCourse(CourseModel updatedCourse) {
    state = state.map((c) => c.id == updatedCourse.id ? updatedCourse : c).toList();
    _saveToSharedPreferences(state);
    SupabaseService.saveCourse(updatedCourse);
  }

  void updateMasteryScore(String courseId, int score) {
    final clampedScore = score.clamp(0, 100);
    state = state.map((c) {
      if (c.id == courseId) {
        final updated = CourseModel(
          id: c.id,
          title: c.title,
          code: c.code,
          semester: c.semester,
          colorHex: c.colorHex,
          documentCount: c.documentCount,
          masteryScore: clampedScore,
        );
        SupabaseService.saveCourse(updated);
        return updated;
      }
      return c;
    }).toList();
    _saveToSharedPreferences(state);
  }

  void deleteCourse(String id) {
    state = state.where((c) => c.id != id).toList();
    _saveToSharedPreferences(state);
    SupabaseService.deleteCourse(id);
  }
}

final coursesProvider = StateNotifierProvider<CoursesNotifier, List<CourseModel>>((ref) {
  return CoursesNotifier();
});

// In-memory cache of uploaded/fetched raw binary bytes keyed by document ID for instant previews.
final documentBytesCacheProvider = StateProvider<Map<String, Uint8List>>((ref) => const {});

// -------------------------------------------------------------
// Documents Notifier - Full Local & Cloud Persistence
// -------------------------------------------------------------
class DocumentsNotifier extends StateNotifier<List<DocumentModel>> {
  static const String _prefKey = 'local_documents_v1';
  final Ref ref;

  DocumentsNotifier(this.ref) : super([]) {
    _initializeIndex();
  }

  Future<void> _saveToSharedPreferences(List<DocumentModel> docs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(docs.map((d) => d.toJson()).toList());
      await prefs.setString(_prefKey, encoded);
    } catch (e) {
      debugPrint("⚠️ Documents SharedPreferences save error: $e");
    }
  }

  Future<void> _initializeIndex() async {
    List<DocumentModel> localDocs = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_prefKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonString);
        localDocs = list.map((item) => DocumentModel.fromJson(item)).toList();
        state = localDocs;
      }
    } catch (e) {
      debugPrint("⚠️ SharedPreferences documents load error: $e");
    }

    try {
      final remoteDocs = await SupabaseService.fetchDocuments();
      if (remoteDocs.isNotEmpty) {
        final Map<String, DocumentModel> docMap = {for (final d in localDocs) d.id: d};
        for (final rd in remoteDocs) {
          final existing = docMap[rd.id];
          docMap[rd.id] = rd.copyWith(
            fullContent: rd.fullContent ?? existing?.fullContent,
            fileUrl: rd.fileUrl ?? existing?.fileUrl,
          );
        }
        final merged = docMap.values.toList();
        state = merged;
        await _saveToSharedPreferences(merged);
      }
    } catch (e) {
      debugPrint("⚠️ Supabase fetchDocuments error: $e");
    }

    // Hydrate missing document text from Cloudflare R2 and index for RAG.
    final ragEngine = ref.read(ragEngineProvider);
    bool hydratedAny = false;
    final hydratedDocs = <DocumentModel>[];

    for (final doc in state) {
      String? content = doc.fullContent;
      if ((content == null || content.isEmpty) && CloudflareR2Service.isConfigured) {
        content = await CloudflareR2Service.fetchTextContent('documents/${doc.id}.txt');
        if ((content == null || content.isEmpty) &&
            doc.fileUrl != null &&
            (doc.fileUrl!.endsWith('.txt') || doc.fileUrl!.endsWith('.md'))) {
          content = await CloudflareR2Service.fetchTextContent(doc.fileUrl!);
        }
        if (content != null && content.isNotEmpty) {
          hydratedAny = true;
          hydratedDocs.add(doc.copyWith(fullContent: content));
        } else {
          hydratedDocs.add(doc);
        }
      } else {
        hydratedDocs.add(doc);
      }

      if (content != null && content.isNotEmpty) {
        await ragEngine.processAndChunkDocument(
          documentId: doc.id,
          courseId: doc.courseId,
          documentTitle: doc.title,
          fullText: content,
        );
      }
    }

    if (hydratedAny) {
      state = hydratedDocs;
      await _saveToSharedPreferences(state);
    }
  }

  Future<void> uploadDocument({
    required String courseId,
    required String title,
    required String fullText,
    int? pageCountOverride,
    Uint8List? rawFileBytes,
    String? fileName,
  }) async {
    final docId = const Uuid().v4();

    int pageCount;
    if (pageCountOverride != null && pageCountOverride > 0) {
      pageCount = pageCountOverride;
    } else {
      final pageMarkerMatches = RegExp(
        r'\[Page\s*\d+\]|---+\s*Page\s*\d+|Page\s+\d+:\s*|\f',
        caseSensitive: false,
      ).allMatches(fullText).length;
      if (pageMarkerMatches > 0) {
        pageCount = pageMarkerMatches;
      } else {
        final wordCount = fullText.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length;
        pageCount = (wordCount / 120).ceil().clamp(1, 999);
      }
    }

    final ragEngine = ref.read(ragEngineProvider);
    final chunks = await ragEngine.processAndChunkDocument(
      documentId: docId,
      courseId: courseId,
      documentTitle: title,
      fullText: fullText,
    );

    // Upload extracted study text + optional original binary file to Cloudflare R2.
    String? uploadedFileUrl = await CloudflareR2Service.uploadBytes(
      remotePath: 'documents/$docId.txt',
      bytes: Uint8List.fromList(utf8.encode(fullText)),
      contentType: 'text/plain; charset=utf-8',
    );

    final effectiveName = fileName ?? title;
    final resolvedExt = CourseFileTypeResolver.extractExtension(effectiveName);
    if (rawFileBytes != null && rawFileBytes.isNotEmpty) {
      // Cache bytes immediately so PDF/image/doc preview works instantaneously.
      ref.read(documentBytesCacheProvider.notifier).update(
        (cache) => {...cache, docId: rawFileBytes},
      );
      await _persistLocalBinaryBytes(docId, rawFileBytes);
      final rawUrl = await CloudflareR2Service.uploadBytes(
        remotePath: 'documents/$docId/$effectiveName',
        bytes: rawFileBytes,
        contentType: CourseFileTypeResolver.mimeTypeForName(effectiveName),
      );
      if (rawUrl != null && rawUrl.isNotEmpty) {
        uploadedFileUrl = rawUrl;
      }
    }

    final newDoc = DocumentModel(
      id: docId,
      courseId: courseId,
      title: title,
      fileType: resolvedExt,
      pageCount: pageCount > 0 ? pageCount : 1,
      chunkCount: chunks.length,
      createdAt: DateTime.now(),
      fullContent: fullText,
      fileUrl: uploadedFileUrl,
    );

    state = [newDoc, ...state];
    await _saveToSharedPreferences(state);

    await SupabaseService.saveDocument(newDoc);

    // Save chunks & embeddings to Supabase DB
    for (final chunk in chunks) {
      await SupabaseService.saveChunk(
        id: chunk.id,
        documentId: docId,
        courseId: courseId,
        content: chunk.content,
        pageNumber: chunk.pageNumber,
        chunkIndex: chunk.chunkIndex,
        embedding: chunk.embedding,
      );
    }

    // Update document count on course
    final coursesNotifier = ref.read(coursesProvider.notifier);
    final currentCourses = ref.read(coursesProvider);
    coursesNotifier.state = currentCourses.map((c) {
      if (c.id == courseId) {
        final updatedCourse = CourseModel(
          id: c.id,
          title: c.title,
          code: c.code,
          semester: c.semester,
          colorHex: c.colorHex,
          documentCount: c.documentCount + 1,
          masteryScore: c.masteryScore,
        );
        SupabaseService.saveCourse(updatedCourse);
        return updatedCourse;
      }
      return c;
    }).toList();
  }

  void updateDocument({
    required String id,
    String? title,
    int? pageCount,
  }) {
    state = state.map((d) {
      if (d.id == id) {
        final updated = DocumentModel(
          id: d.id,
          courseId: d.courseId,
          title: title ?? d.title,
          fileType: d.fileType,
          pageCount: pageCount ?? d.pageCount,
          chunkCount: d.chunkCount,
          createdAt: d.createdAt,
          fullContent: d.fullContent,
        );
        SupabaseService.saveDocument(updated);
        return updated;
      }
      return d;
    }).toList();
    _saveToSharedPreferences(state);
  }

  void renameDocument({required String id, required String newTitle}) {
    updateDocument(id: id, title: newTitle);
  }

  void deleteDocument(String id) {
    final target = state.where((d) => d.id == id).firstOrNull;
    state = state.where((d) => d.id != id).toList();
    ref.read(documentBytesCacheProvider.notifier).update((cache) {
      if (!cache.containsKey(id)) return cache;
      final next = Map<String, Uint8List>.from(cache)..remove(id);
      return next;
    });
    _removeLocalBinaryBytes(id);
    _saveToSharedPreferences(state);
    SupabaseService.deleteDocument(id);
    CloudflareR2Service.deleteObject('documents/$id.txt');
    if (target?.fileUrl != null && target!.fileUrl!.isNotEmpty) {
      CloudflareR2Service.deleteObject(target.fileUrl!);
    }
  }

  Future<void> _persistLocalBinaryBytes(String docId, Uint8List bytes) async {
    try {
      if (!kIsWeb) {
        final appDocDir = await getApplicationDocumentsDirectory();
        final dir = Directory('${appDocDir.path}/course_files');
        if (!await dir.exists()) await dir.create(recursive: true);
        await File('${dir.path}/$docId.bin').writeAsBytes(bytes, flush: true);
      } else if (bytes.length <= 1500000) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('doc_bytes_$docId', base64Encode(bytes));
      }
    } catch (e) {
      debugPrint("⚠️ Local document bytes cache skipped: $e");
    }
  }

  static Future<Uint8List?> readLocalBinaryBytes(String docId) async {
    try {
      if (!kIsWeb) {
        final appDocDir = await getApplicationDocumentsDirectory();
        final file = File('${appDocDir.path}/course_files/$docId.bin');
        if (await file.exists()) {
          return await file.readAsBytes();
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        final encoded = prefs.getString('doc_bytes_$docId');
        if (encoded != null && encoded.isNotEmpty) {
          return base64Decode(encoded);
        }
      }
    } catch (e) {
      debugPrint("⚠️ Local document bytes read error: $e");
    }
    return null;
  }

  Future<void> _removeLocalBinaryBytes(String docId) async {
    try {
      if (!kIsWeb) {
        final appDocDir = await getApplicationDocumentsDirectory();
        final file = File('${appDocDir.path}/course_files/$docId.bin');
        if (await file.exists()) await file.delete();
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('doc_bytes_$docId');
      }
    } catch (_) {}
  }
}

final documentsProvider = StateNotifierProvider<DocumentsNotifier, List<DocumentModel>>((ref) {
  return DocumentsNotifier(ref);
});

// -------------------------------------------------------------
// ChatGPT / Gemini Style AI Memories Notifier
// -------------------------------------------------------------
class AIMemoriesNotifier extends StateNotifier<List<AIMemoryModel>> {
  AIMemoriesNotifier() : super([]) {
    _loadMemories();
  }

  Future<void> _loadMemories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('ai_tutor_memories');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonStr);
        state = list.map((e) => AIMemoryModel.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        // Initial default memory items to showcase ChatGPT/Gemini style memory feature
        state = [
          AIMemoryModel(
            id: 'm-1',
            content: 'Student prefers clear, structured explanations with bullet points and code/math examples.',
            category: 'preference',
            isEnabled: true,
            createdAt: DateTime.now(),
          ),
          AIMemoryModel(
            id: 'm-2',
            content: 'Always provide real-world academic analogies when explaining abstract theoretical concepts.',
            category: 'preference',
            isEnabled: true,
            createdAt: DateTime.now(),
          ),
        ];
        _saveMemories();
      }
    } catch (e) {
      debugPrint("⚠️ AIMemories load error: $e");
    }
  }

  Future<void> _saveMemories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(state.map((m) => m.toJson()).toList());
      await prefs.setString('ai_tutor_memories', jsonStr);
    } catch (e) {
      debugPrint("⚠️ AIMemories save error: $e");
    }
  }

  void addMemory(String content, {String category = 'preference'}) {
    if (content.trim().isEmpty) return;
    final newMemory = AIMemoryModel(
      id: const Uuid().v4(),
      content: content.trim(),
      category: category,
      isEnabled: true,
      createdAt: DateTime.now(),
    );
    state = [newMemory, ...state];
    _saveMemories();
  }

  void toggleMemory(String id) {
    state = state.map((m) => m.id == id ? m.copyWith(isEnabled: !m.isEnabled) : m).toList();
    _saveMemories();
  }

  void editMemory(String id, String newContent) {
    state = state.map((m) => m.id == id ? m.copyWith(content: newContent.trim()) : m).toList();
    _saveMemories();
  }

  void deleteMemory(String id) {
    state = state.where((m) => m.id != id).toList();
    _saveMemories();
  }

  String getMemoriesSystemPrompt() {
    final active = state.where((m) => m.isEnabled).toList();
    if (active.isEmpty) return "";
    final buffer = StringBuffer();
    buffer.writeln("STORED USER MEMORIES & PREFERENCES (REMEMBER & STRICTLY ADHERE TO):");
    for (int i = 0; i < active.length; i++) {
      buffer.writeln("${i + 1}. ${active[i].content}");
    }
    return buffer.toString();
  }
}

final aiMemoriesProvider = StateNotifierProvider<AIMemoriesNotifier, List<AIMemoryModel>>((ref) {
  return AIMemoriesNotifier();
});

// Chat loading state provider for reactive thinking/loading feedback
final isChatLoadingProvider = StateProvider<bool>((ref) => false);

// -------------------------------------------------------------
// Chat Messages Notifier
// -------------------------------------------------------------
class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  final Ref ref;
  ChatNotifier(this.ref) : super([]) {
    _loadFromSupabase();
  }

  Future<void> _loadFromSupabase() async {
    final remoteMsgs = await SupabaseService.fetchChatMessages();
    if (remoteMsgs.isNotEmpty) {
      state = remoteMsgs;
    }
  }

  void setMessages(List<ChatMessage> messages) {
    state = messages;
  }

  bool get isLoading => ref.read(isChatLoadingProvider);

  Future<void> sendMessage(String question) async {
    if (question.trim().isEmpty || ref.read(isChatLoadingProvider)) return;

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      role: 'user',
      text: question,
      timestamp: DateTime.now(),
    );

    state = [...state, userMsg];
    SupabaseService.saveChatMessage(userMsg);
    ref.read(userProfileProvider.notifier).incrementStudyTime(2);
    ref.read(chatSessionsProvider.notifier).updateCurrentSessionMessages(state);
    ref.read(isChatLoadingProvider.notifier).state = true;

    try {
      final selectedCourse = ref.read(selectedCourseProvider);
      final tutorMode = ref.read(tutorModeProvider);
      final ragEngine = ref.read(ragEngineProvider);
      final geminiService = ref.read(geminiServiceProvider);
      final elevenLabs = ref.read(elevenLabsServiceProvider);
      final isVoiceEnabled = ref.read(isVoiceEnabledProvider);
      final memoriesPrompt = ref.read(aiMemoriesProvider.notifier).getMemoriesSystemPrompt();

      final relevantChunks = await ragEngine.retrieveRelevantChunks(
        query: question,
        courseId: selectedCourse?.id,
        topK: 4,
      );

      final ragResponse = await geminiService.generateRAGAnswer(
        question: question,
        chunks: relevantChunks,
        tutorMode: tutorMode,
        chatHistory: state,
        userMemoriesPrompt: memoriesPrompt,
      );

      final assistantMsg = ChatMessage(
        id: const Uuid().v4(),
        role: 'assistant',
        text: ragResponse.answer,
        citations: ragResponse.citations,
        timestamp: DateTime.now(),
      );

      state = [...state, assistantMsg];
      SupabaseService.saveChatMessage(assistantMsg);
      ref.read(chatSessionsProvider.notifier).updateCurrentSessionMessages(state);

      if (isVoiceEnabled) {
        await elevenLabs.speak(ragResponse.answer);
      }
    } catch (e) {
      final errorMsg = ChatMessage(
        id: const Uuid().v4(),
        role: 'assistant',
        text: "I encountered an error generating the answer. Please check your internet connection or try rephrasing your query.",
        timestamp: DateTime.now(),
      );
      state = [...state, errorMsg];
      SupabaseService.saveChatMessage(errorMsg);
      ref.read(chatSessionsProvider.notifier).updateCurrentSessionMessages(state);
    } finally {
      ref.read(isChatLoadingProvider.notifier).state = false;
    }
  }

  void clearChat() {
    state = [];
    ref.read(chatSessionsProvider.notifier).updateCurrentSessionMessages(state);
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, List<ChatMessage>>((ref) {
  return ChatNotifier(ref);
});

// -------------------------------------------------------------
// ChatGPT / Gemini Style Multi-Chat Sessions Notifier
// -------------------------------------------------------------
class ChatSessionsNotifier extends StateNotifier<List<ChatSessionModel>> {
  final Ref ref;
  String? activeSessionId;

  ChatSessionsNotifier(this.ref) : super([]) {
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('ai_tutor_chat_sessions');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonStr);
        final loaded = list.map((e) => ChatSessionModel.fromJson(e as Map<String, dynamic>)).toList();
        if (loaded.isNotEmpty) {
          state = loaded;
          activeSessionId = prefs.getString('ai_tutor_active_session_id') ?? loaded.first.id;
          final currentSession = state.firstWhere((s) => s.id == activeSessionId, orElse: () => loaded.first);
          ref.read(chatProvider.notifier).setMessages(currentSession.messages);
          return;
        }
      }
    } catch (e) {
      debugPrint("⚠️ ChatSessions load error: $e");
    }

    // Default initial session
    createNewSession(title: "BAUST AI");
  }

  Future<void> _saveSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(state.map((s) => s.toJson()).toList());
      await prefs.setString('ai_tutor_chat_sessions', jsonStr);
      if (activeSessionId != null) {
        await prefs.setString('ai_tutor_active_session_id', activeSessionId!);
      }
    } catch (e) {
      debugPrint("⚠️ ChatSessions save error: $e");
    }
  }

  ChatSessionModel? get activeSession {
    if (activeSessionId == null) return null;
    return state.firstWhere((s) => s.id == activeSessionId, orElse: () => state.first);
  }

  void createNewSession({String title = "New Chat", String? courseId}) {
    final newId = const Uuid().v4();
    final newSession = ChatSessionModel(
      id: newId,
      title: title,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      messages: [
        ChatMessage(
          id: const Uuid().v4(),
          role: 'assistant',
          text: "Hello! I am your AI Academic Tutor grounded in your course materials and memories. How can I assist your study session today?",
          timestamp: DateTime.now(),
        ),
      ],
      courseId: courseId,
    );

    state = [newSession, ...state];
    activeSessionId = newId;
    ref.read(chatProvider.notifier).setMessages(newSession.messages);
    _saveSessions();
  }

  void switchSession(String sessionId) {
    final sessionIndex = state.indexWhere((s) => s.id == sessionId);
    if (sessionIndex != -1) {
      activeSessionId = sessionId;
      ref.read(chatProvider.notifier).setMessages(state[sessionIndex].messages);
      _saveSessions();
    }
  }

  void updateCurrentSessionMessages(List<ChatMessage> messages) {
    if (activeSessionId == null) return;
    
    String sessionTitle = activeSession?.title ?? "New Chat";
    if ((sessionTitle == "New Chat" || sessionTitle == "BAUST AI") && messages.any((m) => m.isUser)) {
      final firstUserMsg = messages.firstWhere((m) => m.isUser).text;
      sessionTitle = firstUserMsg.length > 28 ? "${firstUserMsg.substring(0, 28)}..." : firstUserMsg;
    }

    state = state.map((s) {
      if (s.id == activeSessionId) {
        return s.copyWith(
          title: sessionTitle,
          messages: messages,
          updatedAt: DateTime.now(),
        );
      }
      return s;
    }).toList();
    _saveSessions();
  }

  void renameSession(String id, String newTitle) {
    state = state.map((s) => s.id == id ? s.copyWith(title: newTitle) : s).toList();
    _saveSessions();
  }

  void deleteSession(String id) {
    state = state.where((s) => s.id != id).toList();
    if (activeSessionId == id) {
      if (state.isNotEmpty) {
        switchSession(state.first.id);
      } else {
        createNewSession();
      }
    } else {
      _saveSessions();
    }
  }
}

final chatSessionsProvider = StateNotifierProvider<ChatSessionsNotifier, List<ChatSessionModel>>((ref) {
  return ChatSessionsNotifier(ref);
});

// -------------------------------------------------------------
// Quiz Notifier - Full CRUD
// -------------------------------------------------------------
class QuizNotifier extends StateNotifier<List<QuizQuestion>> {
  final Ref ref;
  bool isGenerating = false;

  QuizNotifier(this.ref) : super([]);

  Future<void> generateQuizForTopic(String topic) async {
    isGenerating = true;
    try {
      final gemini = ref.read(geminiServiceProvider);
      final documents = ref.read(documentsProvider);

      final contextText = documents
          .map((d) => d.fullContent ?? '')
          .where((t) => t.isNotEmpty)
          .join('\n\n');

      final rawQuestions = await gemini.generateQuiz(
        topic: topic,
        contextText: contextText,
        count: 5,
      );

      final questions = rawQuestions.map((q) => QuizQuestion.fromJson(q)).toList();
      state = questions;
    } catch (e) {
      // Keep existing
    } finally {
      isGenerating = false;
    }
  }

  void addQuestion(QuizQuestion q) {
    state = [...state, q];
  }

  void deleteQuestion(String id) {
    state = state.where((q) => q.id != id).toList();
  }

  void resetQuiz() {
    state = [];
  }
}

final quizProvider = StateNotifierProvider<QuizNotifier, List<QuizQuestion>>((ref) {
  return QuizNotifier(ref);
});

// -------------------------------------------------------------
// Study Tasks Notifier - Full CRUD
// -------------------------------------------------------------
class StudyTasksNotifier extends StateNotifier<List<StudyTaskModel>> {
  StudyTasksNotifier() : super([]);

  void addTask({
    required String dayGroup,
    required String courseTitle,
    required String topicSubtitle,
    required String timeSpan,
  }) {
    final newTask = StudyTaskModel(
      id: const Uuid().v4(),
      dayGroup: dayGroup,
      courseTitle: courseTitle,
      topicSubtitle: topicSubtitle,
      timeSpan: timeSpan,
      isCompleted: false,
    );
    state = [...state, newTask];
  }

  void updateTask(StudyTaskModel updatedTask) {
    state = state.map((t) => t.id == updatedTask.id ? updatedTask : t).toList();
  }

  void toggleTaskCompletion(String id) {
    state = state.map((t) {
      if (t.id == id) {
        return t.copyWith(isCompleted: !t.isCompleted);
      }
      return t;
    }).toList();
  }

  void deleteTask(String id) {
    state = state.where((t) => t.id != id).toList();
  }
}

final studyTasksProvider = StateNotifierProvider<StudyTasksNotifier, List<StudyTaskModel>>((ref) {
  return StudyTasksNotifier();
});
