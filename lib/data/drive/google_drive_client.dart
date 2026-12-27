import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'drive_client.dart';
import 'drive_prefs.dart';

/// Live Google Drive client: Google Sign-In for an access token with the
/// narrow `drive.file` scope, then Drive REST v3 for a visible `Reelback`
/// folder containing the latest `reelback-backup.json`.
///
/// `drive.file` only lets Reelback see files it created itself — never the
/// rest of the user's Drive.
class GoogleDriveClient implements DriveClient {
  GoogleDriveClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
              responseType: ResponseType.json,
            ),
          );

  static const String _driveBase = 'https://www.googleapis.com/drive/v3';
  static const String _uploadBase =
      'https://www.googleapis.com/upload/drive/v3';
  static const List<String> _scopes = <String>[
    'https://www.googleapis.com/auth/drive.file',
  ];

  static const String folderName = 'Reelback';
  static const String backupFileName = 'reelback-backup.json';
  static const String _folderMime = 'application/vnd.google-apps.folder';

  final Dio _dio;
  bool _initialized = false;
  String? _initializedClientId;
  GoogleSignInAccount? _account;

  Future<void> _ensureInitialized(String clientId) async {
    final trimmed = clientId.trim();
    if (trimmed.isEmpty) {
      throw const DriveException.notConfigured();
    }
    if (_initialized) {
      if (_initializedClientId != trimmed) {
        throw const DriveException(
          'Google sign-in is already configured with another client ID. Restart Reelback to use the new one.',
          kind: DriveErrorKind.configuration,
        );
      }
      return;
    }
    try {
      await GoogleSignIn.instance.initialize(serverClientId: trimmed);
      _initialized = true;
      _initializedClientId = trimmed;
    } on GoogleSignInException catch (e) {
      throw _mapSignInException(e);
    }
  }

  @override
  Future<DriveAccount> connect(String clientId) async {
    await _ensureInitialized(clientId);
    final signIn = GoogleSignIn.instance;
    try {
      // Start from a clean session so the account picker can switch accounts
      // instead of hitting userMismatch.
      try {
        await signIn.signOut();
      } catch (_) {
        // No active session to clear.
      }
      final account = await signIn.authenticate(scopeHint: _scopes);
      var authorization = await account.authorizationClient
          .authorizationForScopes(_scopes);
      authorization ??= await account.authorizationClient.authorizeScopes(
        _scopes,
      );
      _account = account;
      return DriveAccount(
        email: account.email,
        displayName: account.displayName,
        photoUrl: account.photoUrl,
      );
    } on GoogleSignInException catch (e) {
      throw _mapSignInException(e);
    }
  }

  @override
  Future<void> disconnect(String clientId) async {
    _account = null;
    if (!_initialized) {
      if (clientId.trim().isEmpty) return;
      await _ensureInitialized(clientId);
    }
    try {
      await GoogleSignIn.instance.disconnect();
    } on GoogleSignInException {
      // The local connection is cleared even if revoking online fails.
    } catch (_) {
      // Same: disconnect must not trap the user in a connected state.
    }
  }

  @override
  Future<DriveBackupFile?> latestBackup(
    String clientId, {
    bool interactive = false,
  }) {
    return _withAccess(clientId, interactive, (token) async {
      final folderId = await _findFolder(token);
      if (folderId == null) return null;
      return _findBackupFile(token, folderId);
    });
  }

  @override
  Future<DriveBackupFile> uploadBackup(
    String clientId,
    String json, {
    bool interactive = false,
  }) {
    return _withAccess(clientId, interactive, (token) async {
      final folderId = await _findOrCreateFolder(token);
      final existing = await _findBackupFile(token, folderId);
      if (existing == null) {
        return _createBackupFile(token, folderId, json);
      }
      return _updateBackupFileMedia(token, existing.id, json);
    });
  }

  @override
  Future<String> downloadBackup(
    String clientId,
    String fileId, {
    bool interactive = false,
  }) {
    return _withAccess(clientId, interactive, (token) async {
      final response = await _dio.get<dynamic>(
        '$_driveBase/files/$fileId',
        queryParameters: <String, dynamic>{'alt': 'media'},
        options: _authOptions(token, responseType: ResponseType.plain),
      );
      final data = response.data;
      if (data is String) return data;
      if (data is List<int>) return utf8.decode(data, allowMalformed: true);
      return jsonEncode(data);
    });
  }

  Future<String> _accessToken(
    String clientId, {
    required bool interactive,
  }) async {
    await _ensureInitialized(clientId);
    final signIn = GoogleSignIn.instance;

    GoogleSignInAccount? account = _account;
    if (account == null) {
      try {
        account = await signIn.attemptLightweightAuthentication();
      } on GoogleSignInException catch (e) {
        if (!interactive &&
            (e.code == GoogleSignInExceptionCode.canceled ||
                e.code == GoogleSignInExceptionCode.interrupted ||
                e.code == GoogleSignInExceptionCode.uiUnavailable)) {
          account = null;
        } else {
          throw _mapSignInException(e);
        }
      }
      _account = account;
    }

    GoogleSignInClientAuthorization? authorization;
    if (account != null) {
      try {
        authorization = await account.authorizationClient
            .authorizationForScopes(_scopes);
      } on GoogleSignInException {
        authorization = null;
      }
      if (authorization == null && interactive) {
        try {
          authorization = await account.authorizationClient.authorizeScopes(
            _scopes,
          );
        } on GoogleSignInException catch (e) {
          throw _mapSignInException(e);
        }
      }
    }

    if (authorization == null && interactive) {
      try {
        account = await signIn.authenticate(scopeHint: _scopes);
        _account = account;
        authorization =
            await account.authorizationClient.authorizationForScopes(_scopes) ??
            await account.authorizationClient.authorizeScopes(_scopes);
      } on GoogleSignInException catch (e) {
        throw _mapSignInException(e);
      }
    }

    if (authorization == null) {
      throw const DriveException.authRequired();
    }
    return authorization.accessToken;
  }

  Future<T> _withAccess<T>(
    String clientId,
    bool interactive,
    Future<T> Function(String token) action,
  ) async {
    try {
      final token = await _accessToken(clientId, interactive: interactive);
      try {
        return await action(token);
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) rethrow;
        try {
          await GoogleSignIn.instance.authorizationClient
              .clearAuthorizationToken(accessToken: token);
        } catch (_) {
          // Best effort: a fresh authorization request still follows.
        }
        final fresh = await _accessToken(clientId, interactive: interactive);
        if (fresh == token) {
          throw const DriveException.authRequired();
        }
        return await action(fresh);
      }
    } on DriveException {
      rethrow;
    } on GoogleSignInException catch (e) {
      throw _mapSignInException(e);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (_) {
      throw const DriveException(
        'Something went wrong talking to Google Drive. Try again.',
      );
    }
  }

  Future<String?> _findFolder(String token) async {
    final response = await _dio.get<dynamic>(
      '$_driveBase/files',
      queryParameters: <String, dynamic>{
        'q':
            "name = '$folderName' and mimeType = '$_folderMime' and trashed = false",
        'spaces': 'drive',
        'fields': 'files(id,name,modifiedTime)',
        'pageSize': 10,
      },
      options: _authOptions(token),
    );
    final files = _fileList(response.data);
    if (files.isEmpty) return null;
    return files.first['id']?.toString();
  }

  Future<String> _findOrCreateFolder(String token) async {
    final existing = await _findFolder(token);
    if (existing != null && existing.isNotEmpty) return existing;
    final response = await _dio.post<dynamic>(
      '$_driveBase/files',
      queryParameters: <String, dynamic>{'fields': 'id'},
      data: <String, dynamic>{'name': folderName, 'mimeType': _folderMime},
      options: _authOptions(token),
    );
    final id = (response.data is Map)
        ? (response.data as Map)['id']?.toString()
        : null;
    if (id == null || id.isEmpty) {
      throw const DriveException(
        'Could not create the Reelback folder in Google Drive.',
        kind: DriveErrorKind.server,
      );
    }
    return id;
  }

  Future<DriveBackupFile?> _findBackupFile(
    String token,
    String folderId,
  ) async {
    final response = await _dio.get<dynamic>(
      '$_driveBase/files',
      queryParameters: <String, dynamic>{
        'q':
            "'$folderId' in parents and name = '$backupFileName' and trashed = false",
        'spaces': 'drive',
        'fields': 'files(id,name,modifiedTime,size)',
        'orderBy': 'modifiedTime desc',
        'pageSize': 10,
      },
      options: _authOptions(token),
    );
    final files = _fileList(response.data);
    if (files.isEmpty) return null;
    return _fileFromMap(files.first);
  }

  Future<DriveBackupFile> _createBackupFile(
    String token,
    String folderId,
    String json,
  ) async {
    final created = await _dio.post<dynamic>(
      '$_driveBase/files',
      queryParameters: <String, dynamic>{'fields': 'id,name,modifiedTime,size'},
      data: <String, dynamic>{
        'name': backupFileName,
        'mimeType': 'application/json',
        'parents': <String>[folderId],
      },
      options: _authOptions(token),
    );
    final id = (created.data is Map)
        ? (created.data as Map)['id']?.toString()
        : null;
    if (id == null || id.isEmpty) {
      throw const DriveException(
        'Could not create the backup file in Google Drive.',
        kind: DriveErrorKind.server,
      );
    }
    return _updateBackupFileMedia(token, id, json);
  }

  Future<DriveBackupFile> _updateBackupFileMedia(
    String token,
    String fileId,
    String json,
  ) async {
    final response = await _dio.patch<dynamic>(
      '$_uploadBase/files/$fileId',
      queryParameters: <String, dynamic>{
        'uploadType': 'media',
        'fields': 'id,name,modifiedTime,size',
      },
      data: utf8.encode(json),
      options: _authOptions(
        token,
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ),
    );
    return _fileFromResponse(response);
  }

  DriveBackupFile _fileFromResponse(Response<dynamic> response) {
    final data = response.data;
    if (data is! Map) {
      throw const DriveException(
        'Google Drive returned an unexpected response.',
        kind: DriveErrorKind.server,
      );
    }
    return _fileFromMap(Map<String, dynamic>.from(data));
  }

  DriveBackupFile _fileFromMap(Map<dynamic, dynamic> map) {
    final id = map['id']?.toString() ?? '';
    if (id.isEmpty) {
      throw const DriveException(
        'Google Drive returned a file without an id.',
        kind: DriveErrorKind.server,
      );
    }
    final modifiedRaw = map['modifiedTime']?.toString();
    final modified =
        DateTime.tryParse(modifiedRaw ?? '')?.toUtc() ?? DateTime.now().toUtc();
    final sizeRaw = map['size'];
    final size = sizeRaw is num
        ? sizeRaw.toInt()
        : int.tryParse(sizeRaw?.toString() ?? '');
    return DriveBackupFile(
      id: id,
      name: map['name']?.toString() ?? backupFileName,
      modifiedTime: modified,
      sizeBytes: size,
    );
  }

  List<Map<dynamic, dynamic>> _fileList(Object? data) {
    if (data is! Map) return const <Map<dynamic, dynamic>>[];
    final files = data['files'];
    if (files is! List) return const <Map<dynamic, dynamic>>[];
    return files
        .whereType<Map>()
        .map((f) => Map<dynamic, dynamic>.from(f))
        .toList();
  }

  Options _authOptions(
    String token, {
    String? contentType,
    ResponseType? responseType,
  }) {
    return Options(
      headers: <String, dynamic>{
        'Authorization': 'Bearer $token',
        'Content-Type': ?contentType,
      },
      responseType: responseType,
    );
  }

  DriveException _mapSignInException(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return const DriveException.canceled();
      case GoogleSignInExceptionCode.interrupted:
        return const DriveException(
          'Google sign-in was interrupted. Try again.',
        );
      case GoogleSignInExceptionCode.uiUnavailable:
        return const DriveException(
          'Couldn’t open Google sign-in. Try again from the app.',
        );
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return const DriveException(
          'Google Drive isn’t configured correctly for this app. Check the OAuth client ID and Android SHA-1 in Google Cloud Console.',
          kind: DriveErrorKind.configuration,
        );
      case GoogleSignInExceptionCode.userMismatch:
        return const DriveException(
          'That Google account doesn’t match the connected account. Disconnect and try again.',
        );
      case GoogleSignInExceptionCode.unknownError:
        return DriveException(
          e.description ?? 'Couldn’t connect to Google Drive. Try again.',
        );
    }
  }

  DriveException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return const DriveException.network();
      case DioExceptionType.badCertificate:
        return const DriveException(
          'Couldn’t verify the secure connection to Google Drive.',
          kind: DriveErrorKind.network,
        );
      case DioExceptionType.cancel:
        return const DriveException(
          'The Google Drive request was canceled.',
          kind: DriveErrorKind.canceled,
        );
      case DioExceptionType.badResponse:
        return _mapDioResponse(e.response);
      case DioExceptionType.unknown:
        if (e.error is Exception && e.response == null) {
          return const DriveException.network();
        }
        return _mapDioResponse(e.response);
    }
  }

  DriveException _mapDioResponse(Response<dynamic>? response) {
    final status = response?.statusCode;
    final detail = _responseErrorText(response?.data);
    final lower = detail.toLowerCase();
    if (status == 401) return const DriveException.authRequired();
    if (status == 403) {
      if (lower.contains('has not been used') ||
          lower.contains('accessnotconfigured') ||
          lower.contains('api is not enabled') ||
          lower.contains('drive api') ||
          lower.contains('service_disabled')) {
        return const DriveException(
          'Google Drive API isn’t enabled for this app’s Google Cloud project. Enable it in Google Cloud Console and try again.',
          kind: DriveErrorKind.configuration,
          statusCode: 403,
        );
      }
      if (lower.contains('insufficient') ||
          lower.contains('permission') ||
          lower.contains('scope')) {
        return const DriveException.authRequired();
      }
      return DriveException(
        'Google Drive refused the request${detail.isEmpty ? '' : ': $detail'}',
        statusCode: 403,
        kind: DriveErrorKind.server,
      );
    }
    if (status == 404) return const DriveException.notFound();
    if (status != null && status >= 500) {
      return DriveException(
        'Google Drive had a problem. Try again in a moment.',
        statusCode: status,
        kind: DriveErrorKind.server,
      );
    }
    if (status != null) {
      return DriveException(
        'Google Drive request failed${detail.isEmpty ? '' : ': $detail'}',
        statusCode: status,
        kind: DriveErrorKind.server,
      );
    }
    return const DriveException.network();
  }

  String _responseErrorText(Object? data) {
    if (data is Map) {
      final error = data['error'];
      if (error is Map) {
        final message = error['message']?.toString() ?? '';
        final errors = error['errors'];
        final reason =
            errors is List && errors.isNotEmpty && errors.first is Map
            ? (errors.first as Map)['reason']?.toString() ?? ''
            : '';
        return '$reason $message'.trim();
      }
      return error?.toString() ?? '';
    }
    if (data is String) return data;
    return '';
  }
}
