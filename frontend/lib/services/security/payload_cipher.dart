import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';

class SealedRequest {
  const SealedRequest({required this.headers, required this.body});

  final Map<String, String> headers;
  final Map<String, String>? body;
}

class PayloadCipher {
  PayloadCipher(this._handshakeDio);

  final Dio _handshakeDio;
  final X25519 _x25519 = X25519();
  final Hkdf _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  final AesGcm _aes = AesGcm.with256bits(nonceLength: 12);
  static final List<int> _info = utf8.encode('vegham-payload-v1');

  SecretKey? _sessionKey;
  String? _clientPublicKey;
  String? _keyId;
  Future<void>? _pendingHandshake;

  String get keyId => _keyId ?? '';

  void reset() {
    _sessionKey = null;
    _clientPublicKey = null;
    _keyId = null;
    _pendingHandshake = null;
  }

  Future<void> ensureSession() {
    if (_sessionKey != null) return Future<void>.value();
    return _pendingHandshake ??= _handshake().whenComplete(() {
      _pendingHandshake = null;
    });
  }

  Future<void> _handshake() async {
    final response = await _handshakeDio.get<Map<String, dynamic>>(
      '/security/handshake',
    );
    final data = response.data!['data'] as Map<String, dynamic>;
    final serverPublic = base64Url.decode(
      base64Url.normalize(data['publicKey'] as String),
    );
    final keyPair = await _x25519.newKeyPair();
    final clientPublic = (await keyPair.extractPublicKey()).bytes;
    final shared = await _x25519.sharedSecretKey(
      keyPair: keyPair,
      remotePublicKey: SimplePublicKey(serverPublic, type: KeyPairType.x25519),
    );
    _sessionKey = await _hkdf.deriveKey(
      secretKey: shared,
      nonce: [...clientPublic, ...serverPublic],
      info: _info,
    );
    _clientPublicKey = _encodeBase64Url(clientPublic);
    _keyId = data['keyId'] as String;
  }

  Future<SealedRequest> seal({
    required String method,
    required String path,
    Object? body,
    String? token,
  }) async {
    await ensureSession();
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final headers = <String, String>{
      'X-Client-Key': _clientPublicKey!,
      'X-Key-Id': _keyId!,
      'X-Timestamp': timestamp,
    };
    if (token != null && token.isNotEmpty) {
      final sealedToken = await _encrypt(token, '$timestamp|auth');
      headers['X-Auth-Token'] = '${sealedToken['n']}.${sealedToken['c']}';
    }
    Map<String, String>? sealedBody;
    if (method != 'GET' && method != 'HEAD' && method != 'DELETE') {
      sealedBody = await _encrypt(
        jsonEncode(body ?? <String, dynamic>{}),
        '$method|$path|$timestamp|req',
      );
    }
    return SealedRequest(headers: headers, body: sealedBody);
  }

  Future<Map<String, dynamic>> open({
    required Map<dynamic, dynamic> envelope,
    required String timestamp,
  }) async {
    final nonce = base64Url.decode(
      base64Url.normalize(envelope['n'] as String),
    );
    final sealed = base64Url.decode(
      base64Url.normalize(envelope['c'] as String),
    );
    final macStart = sealed.length - 16;
    final box = SecretBox(
      sealed.sublist(0, macStart),
      nonce: nonce,
      mac: Mac(sealed.sublist(macStart)),
    );
    final clear = await _aes.decrypt(
      box,
      secretKey: _sessionKey!,
      aad: utf8.encode('$timestamp|res'),
    );
    return jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
  }

  Future<Map<String, String>> _encrypt(String plaintext, String aad) async {
    final box = await _aes.encrypt(
      utf8.encode(plaintext),
      secretKey: _sessionKey!,
      aad: utf8.encode(aad),
    );
    return {
      'n': _encodeBase64Url(box.nonce),
      'c': _encodeBase64Url([...box.cipherText, ...box.mac.bytes]),
    };
  }

  static String _encodeBase64Url(List<int> bytes) =>
      base64Url.encode(Uint8List.fromList(bytes)).replaceAll('=', '');
}
