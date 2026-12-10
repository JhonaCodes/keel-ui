/// A review comment found on a pull request: a line comment, a review with
/// findings or a conversation comment, from a bot or a person.
///
/// [id] carries its source (`line:`, `review:`, `issue:`) because the three
/// GitHub lists number their items independently.
class PrReviewComment {
  const PrReviewComment({
    required this.id,
    required this.author,
    required this.url,
    required this.excerpt,
    required this.createdAt,
  });

  final String id;
  final String author;
  final String url;
  final String excerpt;
  final DateTime createdAt;

  static const lineSource = 'line';
  static const reviewSource = 'review';
  static const issueSource = 'issue';

  static const _excerptLength = 140;

  /// The first line of [body], short enough to list in a message.
  static String excerptOf(String body) {
    final line = body
        .split('\n')
        .map((part) => part.trim())
        .firstWhere((part) => part.isNotEmpty, orElse: () => '');
    return line.length <= _excerptLength
        ? line
        : '${line.substring(0, _excerptLength)}…';
  }

  PrReviewComment copyWith({
    String? id,
    String? author,
    String? url,
    String? excerpt,
    DateTime? createdAt,
  }) => PrReviewComment(
    id: id ?? this.id,
    author: author ?? this.author,
    url: url ?? this.url,
    excerpt: excerpt ?? this.excerpt,
    createdAt: createdAt ?? this.createdAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrReviewComment &&
          id == other.id &&
          author == other.author &&
          url == other.url &&
          excerpt == other.excerpt &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(id, author, url, excerpt, createdAt);
}
