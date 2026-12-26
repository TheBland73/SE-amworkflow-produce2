/// 词书模型。
class Book {
  const Book({
    required this.bookId,
    required this.bookName,
    required this.level,
    required this.version,
    this.wordCount = 0,
  });

  final String bookId;
  final String bookName;
  final String level;
  final String version;
  final int wordCount;

  Map<String, Object?> toMap() => <String, Object?>{
        'book_id': bookId,
        'book_name': bookName,
        'level': level,
        'version': version,
        'word_count': wordCount,
      };

  factory Book.fromMap(Map<String, Object?> map) => Book(
        bookId: (map['book_id'] as String?) ?? '',
        bookName: (map['book_name'] as String?) ?? '',
        level: (map['level'] as String?) ?? '',
        version: (map['version'] as String?) ?? '',
        wordCount: (map['word_count'] as num?)?.toInt() ?? 0,
      );

  Book copyWith({
    String? bookId,
    String? bookName,
    String? level,
    String? version,
    int? wordCount,
  }) =>
      Book(
        bookId: bookId ?? this.bookId,
        bookName: bookName ?? this.bookName,
        level: level ?? this.level,
        version: version ?? this.version,
        wordCount: wordCount ?? this.wordCount,
      );
}
