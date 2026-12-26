/// 词条模型。
class Word {
  const Word({
    this.id,
    required this.bookId,
    required this.word,
    this.phonetic = '',
    required this.meaning,
    this.sentence = '',
  });

  final int? id;
  final String bookId;
  final String word;
  final String phonetic;
  final String meaning;
  final String sentence;

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'book_id': bookId,
        'word': word,
        'phonetic': phonetic,
        'meaning': meaning,
        'sentence': sentence,
      };

  factory Word.fromMap(Map<String, Object?> map) => Word(
        id: (map['id'] as num?)?.toInt(),
        bookId: (map['book_id'] as String?) ?? '',
        word: (map['word'] as String?) ?? '',
        phonetic: (map['phonetic'] as String?) ?? '',
        meaning: (map['meaning'] as String?) ?? '',
        sentence: (map['sentence'] as String?) ?? '',
      );

  Word copyWith({
    int? id,
    String? bookId,
    String? word,
    String? phonetic,
    String? meaning,
    String? sentence,
  }) =>
      Word(
        id: id ?? this.id,
        bookId: bookId ?? this.bookId,
        word: word ?? this.word,
        phonetic: phonetic ?? this.phonetic,
        meaning: meaning ?? this.meaning,
        sentence: sentence ?? this.sentence,
      );
}
