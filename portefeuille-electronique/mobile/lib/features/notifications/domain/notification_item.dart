import 'package:equatable/equatable.dart';

class NotificationItem extends Equatable {
  const NotificationItem({
    required this.id,
    required this.kind,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.transactionId,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final tx = json['transaction'];
    return NotificationItem(
      id: (json['id'] ?? '').toString(),
      kind: (json['kind'] ?? 'transaction').toString(),
      message: (json['message'] ?? '').toString(),
      isRead: json['is_read'] == true,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      transactionId: tx?.toString(),
    );
  }

  final String id;

  /// "transaction" ou "security".
  final String kind;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? transactionId;

  bool get isSecurity => kind == 'security';

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      kind: kind,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      transactionId: transactionId,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[id, kind, message, isRead, createdAt, transactionId];
}
