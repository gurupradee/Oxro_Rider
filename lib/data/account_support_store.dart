import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local-only outbox. A production adapter must authenticate the rider, send
/// requests to support and obtain review status from the server. No rider-side
/// support operation changes the registered phone or marks a request approved.
/// Legacy phone-change tickets remain readable; new changes use Edit Profile.
class AccountSupportTicket {
  const AccountSupportTicket({required this.id, required this.category,
    required this.subject, required this.message, required this.createdAt,
    this.orderId = '', this.requestedPhone = ''});
  final String id, category, subject, message, orderId, requestedPhone;
  final DateTime createdAt;
  bool get isPhoneChange => requestedPhone.isNotEmpty;
  factory AccountSupportTicket.fromJson(Map<String, dynamic> json) => AccountSupportTicket(
    id: json['id'] as String, category: json['category'] as String,
    subject: json['subject'] as String, message: json['message'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    orderId: json['orderId'] as String? ?? '', requestedPhone: json['requestedPhone'] as String? ?? '',
  );
  Map<String, dynamic> toJson() => {'id': id, 'category': category, 'subject': subject,
    'message': message, 'createdAt': createdAt.toIso8601String(), 'orderId': orderId,
    'requestedPhone': requestedPhone};
}

class AccountSupportStore {
  AccountSupportStore(String riderPhone, {SharedPreferencesAsync? preferences})
      : _key = 'oxro-account-support-v1-${riderPhone.isEmpty ? 'demo' : riderPhone}',
        _prefs = preferences ?? SharedPreferencesAsync();
  final String _key;
  final SharedPreferencesAsync _prefs;

  Future<List<AccountSupportTicket>> load() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => AccountSupportTicket.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }
  Future<AccountSupportTicket> save({required String category, required String subject,
    required String message, String orderId = '', String requestedPhone = ''}) async {
    final title = subject.trim(), detail = message.trim(), phone = requestedPhone.trim();
    if (title.isEmpty || title.length > 100 || detail.length < 10 || detail.length > 1500 || orderId.length > 80) {
      throw const FormatException('Check the subject and message.');
    }
    final tickets = await load();
    if (phone.isNotEmpty) {
      if (!RegExp(r'^\d{10}$').hasMatch(phone) || _key == 'oxro-account-support-v1-$phone') {
        throw const FormatException('Enter a different 10-digit mobile number.');
      }
      if (tickets.any((t) => t.isPhoneChange)) {
        throw const FormatException('A mobile change request already exists. Withdraw it before creating another.');
      }
    }
    final now = DateTime.now();
    final ticket = AccountSupportTicket(id: 'OX-${now.microsecondsSinceEpoch}', category: category,
      subject: title, message: detail, createdAt: now, orderId: orderId.trim(), requestedPhone: phone);
    await _prefs.setString(_key, jsonEncode([ticket, ...tickets].map((t) => t.toJson()).toList()));
    return ticket;
  }
  Future<void> withdraw(String id) async {
    final tickets = await load();
    await _prefs.setString(_key, jsonEncode(tickets.where((t) => t.id != id).map((t) => t.toJson()).toList()));
  }
}
