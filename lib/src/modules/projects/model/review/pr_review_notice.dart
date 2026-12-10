/// What Keel told a session about its pull request: how many new review
/// comments it sent and when. The thread shows it until the owner closes it.
class PrReviewNotice {
  const PrReviewNotice({
    required this.number,
    required this.count,
    required this.sentAt,
  });

  final int number;
  final int count;
  final DateTime sentAt;

  factory PrReviewNotice.fromJson(Map<String, dynamic> json) => PrReviewNotice(
    number: json['number'] as int,
    count: json['count'] as int,
    sentAt: DateTime.parse(json['sentAt'] as String),
  );

  Map<String, dynamic> toJson() => {
    'number': number,
    'count': count,
    'sentAt': sentAt.toIso8601String(),
  };

  PrReviewNotice copyWith({int? number, int? count, DateTime? sentAt}) =>
      PrReviewNotice(
        number: number ?? this.number,
        count: count ?? this.count,
        sentAt: sentAt ?? this.sentAt,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrReviewNotice &&
          number == other.number &&
          count == other.count &&
          sentAt == other.sentAt;

  @override
  int get hashCode => Object.hash(number, count, sentAt);
}
