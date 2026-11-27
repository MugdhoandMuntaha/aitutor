import 'dart:math';
import '../../shared/models/rag_chunk_model.dart';
import 'gemini_service.dart';

class RAGEngine {
  final GeminiService _geminiService;
  final List<RAGChunk> _inMemoryChunkIndex = [];

  RAGEngine(this._geminiService);

  /// Split raw document text into semantic chunks with metadata
  Future<List<RAGChunk>> processAndChunkDocument({
    required String documentId,
    required String courseId,
    required String documentTitle,
    required String fullText,
    int chunkSize = 400, // words per chunk approx
  }) async {
    final List<RAGChunk> chunks = [];
    final pagePattern = RegExp(r'\[Page\s+(\d+)\]');
    final pageMatches = pagePattern.allMatches(fullText).toList();

    int chunkCounter = 0;

    Future<void> addChunksForSegment(String segmentText, int pageNum) async {
      final cleaned = segmentText.trim();
      if (cleaned.isEmpty) return;
      final words = cleaned.split(RegExp(r'\s+'));
      for (int w = 0; w < words.length; w += chunkSize) {
        final end = (w + chunkSize < words.length) ? w + chunkSize : words.length;
        final chunkText = words.sublist(w, end).join(' ');
        final embedding = await _geminiService.generateEmbedding(chunkText);
        chunks.add(
          RAGChunk(
            id: "${documentId}_${chunkCounter++}",
            documentId: documentId,
            courseId: courseId,
            documentTitle: documentTitle,
            content: chunkText,
            pageNumber: pageNum,
            chunkIndex: chunkCounter,
            embedding: embedding,
          ),
        );
      }
    }

    if (pageMatches.isNotEmpty) {
      // Preserve any preamble before the first [Page N] marker as page 1.
      if (pageMatches.first.start > 0) {
        await addChunksForSegment(
          fullText.substring(0, pageMatches.first.start),
          1,
        );
      }
      for (int i = 0; i < pageMatches.length; i++) {
        final match = pageMatches[i];
        final pageNum = int.tryParse(match.group(1) ?? '1') ?? 1;
        final bodyStart = match.end;
        final bodyEnd = (i + 1 < pageMatches.length)
            ? pageMatches[i + 1].start
            : fullText.length;
        await addChunksForSegment(fullText.substring(bodyStart, bodyEnd), pageNum);
      }
    } else {
      // Fallback simple word chunking
      final words = fullText.split(RegExp(r'\s+'));
      for (int w = 0; w < words.length; w += chunkSize) {
        final end = (w + chunkSize < words.length) ? w + chunkSize : words.length;
        final chunkText = words.sublist(w, end).join(' ');
        final embedding = await _geminiService.generateEmbedding(chunkText);
        chunks.add(
          RAGChunk(
            id: "${documentId}_${chunkCounter++}",
            documentId: documentId,
            courseId: courseId,
            documentTitle: documentTitle,
            content: chunkText,
            pageNumber: (w ~/ 500) + 1,
            chunkIndex: chunkCounter,
            embedding: embedding,
          ),
        );
      }
    }

    _inMemoryChunkIndex.addAll(chunks);
    return chunks;
  }

  static const Set<String> _stopWords = {
    'the', 'and', 'for', 'are', 'but', 'not', 'you', 'all', 'can', 'her',
    'was', 'one', 'our', 'out', 'has', 'had', 'his', 'how', 'what', 'when',
    'where', 'who', 'why', 'will', 'with', 'this', 'that', 'from', 'they',
    'have', 'been', 'more', 'into', 'than', 'them', 'then', 'some', 'such',
    'about', 'could', 'would', 'should', 'there', 'their', 'which', 'these',
    'those', 'does', 'did', 'doing', 'explain', 'tell', 'describe', 'please',
    'define', 'meaning', 'notes', 'topic', 'course',
  };

  /// Perform Hybrid Semantic Cosine Similarity search over chunks.
  /// When [requireRelevantMatch] is true (e.g. strict Beginner Mode), unrelated
  /// low-signal chunks without keyword or strong semantic match are excluded.
  Future<List<RAGChunk>> retrieveRelevantChunks({
    required String query,
    String? courseId,
    int topK = 4,
    bool requireRelevantMatch = false,
  }) async {
    final queryEmbedding = await _geminiService.generateEmbedding(query);
    final List<String> queryKeywords = query
        .toLowerCase()
        .split(RegExp(r'\W+'))
        .where((w) => w.length > 2 && !_stopWords.contains(w))
        .toList();

    final List<RAGChunk> candidateChunks = courseId != null
        ? _inMemoryChunkIndex.where((c) => c.courseId == courseId).toList()
        : List.from(_inMemoryChunkIndex);

    if (candidateChunks.isEmpty) {
      return [];
    }

    final ScoredChunkList scoredList = [];

    for (final chunk in candidateChunks) {
      final similarity = _cosineSimilarity(queryEmbedding, chunk.embedding);

      // Keyword boost across both chunk body and source document title
      int keywordHits = 0;
      final searchableLower =
          '${chunk.documentTitle.toLowerCase()} ${chunk.content.toLowerCase()}';
      for (final kw in queryKeywords) {
        if (searchableLower.contains(kw)) {
          keywordHits++;
        }
      }

      if (requireRelevantMatch) {
        final hasLexicalMatch = keywordHits > 0;
        final hasStrongSemanticMatch =
            queryKeywords.isEmpty ? similarity >= 0.45 : similarity >= 0.42;
        if (!hasLexicalMatch && !hasStrongSemanticMatch) {
          continue;
        }
      }

      final keywordBoost = min(keywordHits * 0.08, 0.32);
      final finalScore = similarity + keywordBoost;
      scoredList.add(ScoredChunk(chunk: chunk, score: finalScore));
    }

    scoredList.sort((a, b) => b.score.compareTo(a.score));

    return scoredList.take(topK).map((s) => s.chunk).toList();
  }

  double _cosineSimilarity(List<double> v1, List<double> v2) {
    if (v1.length != v2.length || v1.isEmpty) return 0.0;
    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;
    for (int i = 0; i < v1.length; i++) {
      dotProduct += v1[i] * v2[i];
      normA += v1[i] * v1[i];
      normB += v2[i] * v2[i];
    }
    if (normA == 0 || normB == 0) return 0.0;
    return dotProduct / (sqrt(normA) * sqrt(normB));
  }
}

typedef ScoredChunkList = List<ScoredChunk>;

class ScoredChunk {
  final RAGChunk chunk;
  final double score;

  ScoredChunk({required this.chunk, required this.score});
}
