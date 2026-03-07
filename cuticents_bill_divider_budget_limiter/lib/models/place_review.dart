class PlaceReview {
  final String authorName;
  final String? authorPhotoUrl;
  final double rating;
  final String text;
  final String relativeTime;

  PlaceReview({
    required this.authorName,
    this.authorPhotoUrl,
    required this.rating,
    required this.text,
    required this.relativeTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'authorName': authorName,
      'authorPhotoUrl': authorPhotoUrl,
      'rating': rating,
      'text': text,
      'relativeTime': relativeTime,
    };
  }

  factory PlaceReview.fromMap(Map<String, dynamic> map) {
    return PlaceReview(
      authorName: map['author_name'] ?? map['authorName'] ?? '',
      authorPhotoUrl: map['profile_photo_url'] ?? map['authorPhotoUrl'],
      rating: (map['rating'] ?? 0).toDouble(),
      text: map['text'] ?? '',
      relativeTime: map['relative_time_description'] ?? map['relativeTime'] ?? '',
    );
  }
}
