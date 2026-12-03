import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ChatbotService {
  static const String _baseUrl = 'https://siyaj-98qg.onrender.com';

  Future<String> sendMessage(String question) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/chat'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'question': question.trim(),
            }),
          )
          .timeout(const Duration(seconds: 90));

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        final answer = data['answer'];

        if (answer is String && answer.isNotEmpty) {
          return answer;
        }

        throw Exception('لم تصل إجابة صالحة من المساعد.');
      }

      if (response.statusCode == 503) {
        throw Exception('المساعد غير متاح حاليًا، يرجى المحاولة لاحقًا.');
      }

      if (response.statusCode == 400) {
        throw Exception(data['detail'] ?? 'يرجى التحقق من السؤال.');
      }

      throw Exception('حدث خطأ أثناء التواصل مع المساعد.');
    } on TimeoutException {
      throw Exception('استغرق الرد وقتًا طويلًا، يرجى المحاولة مجددًا.');
    } on http.ClientException {
      throw Exception('تعذر الاتصال بالخادم، تحقق من اتصال الإنترنت.');
    } on FormatException {
      throw Exception('تعذر قراءة استجابة المساعد.');
    }
  }
}