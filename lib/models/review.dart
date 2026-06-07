// lib/models/review.dart

class Review {
  final String id;
  final int cafeId;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final String? photoBase64;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.cafeId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.photoBase64,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id']?.toString() ?? '',
      cafeId: (json['cafes_id'] as num?)?.toInt() ?? 0,
      userId: json['user_id']?.toString() ?? '',
      userName: json['user_name']?.toString() ?? 'User',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment']?.toString() ?? '',
      photoBase64: json['photo_base64']?.toString(),
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'].toString()) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cafes_id': cafeId,
      'user_id': userId,
      'user_name': userName,
      'rating': rating,
      'comment': comment,
      if (photoBase64 != null) 'photo_base64': photoBase64,
    };
  }
}
