import 'dart:convert';

import 'package:http/http.dart' as http;

enum DeletionRequestState { pending, completed, unconfirmed, noRequest }

class AccountDeletionClient {
  const AccountDeletionClient(this.endpoint, {this.createClient});
  final Uri endpoint;
  final http.Client Function()? createClient;

  static Uri? get configuredEndpoint {
    final candidate = Uri.tryParse(
      const String.fromEnvironment('BALNADU_ACCOUNT_DELETION_URL'),
    );
    if (candidate == null ||
        candidate.scheme != 'https' ||
        candidate.host.isEmpty ||
        candidate.userInfo.isNotEmpty) {
      return null;
    }
    return candidate;
  }

  Future<DeletionRequestState> request(String token, {String? receipt}) =>
      _send({'confirm': true, 'receipt': ?receipt}, token: token);

  Future<DeletionRequestState> status(String receipt) =>
      _send({'receipt': receipt});

  Future<DeletionRequestState> recover(String token) =>
      _send({'recover': true}, token: token);

  Future<DeletionRequestState> _send(
    Map<String, Object> body, {
    String? token,
  }) async {
    final client = createClient?.call() ?? http.Client();
    try {
      final request = http.Request('POST', endpoint)
        ..followRedirects = false
        ..headers.addAll({
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        })
        ..body = jsonEncode(body);
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      final payload = jsonDecode(response.body);
      if (body['recover'] == true &&
          response.statusCode == 200 &&
          payload is Map &&
          payload['state'] == 'no-request') {
        return DeletionRequestState.noRequest;
      }
      if (payload is Map &&
          response.statusCode == 202 &&
          payload['state'] == 'pending') {
        return DeletionRequestState.pending;
      }
      if (payload is Map &&
          response.statusCode == 200 &&
          payload['state'] == 'completed') {
        return DeletionRequestState.completed;
      }
      return DeletionRequestState.unconfirmed;
    } on Exception {
      return DeletionRequestState.unconfirmed;
    } finally {
      client.close();
    }
  }
}
