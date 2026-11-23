import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/unity_score_file.dart';

/// Unity 게임이 저장한 점수 파일([UnityScoreFile])을 읽어 점수를 돌려준다.
///
/// Unity의 Application.persistentDataPath 위치 (Unity가 앱 안에서 실행되므로 우리 앱의 폴더)
/// - 안드로이드: 보통 외부 앱 폴더(/storage/emulated/0/Android/data/<패키지>/files)
///   → path_provider의 getExternalStorageDirectory()와 같은 곳
///   (외부 저장소를 쓸 수 없는 기기는 내부 앱 폴더 files → getApplicationSupportDirectory())
/// - iOS: 앱의 Documents 폴더 → getApplicationDocumentsDirectory()
/// 그래서 이 세 곳을 차례로 찾아본다.
class UnityScoreFileReader {
  UnityScoreFileReader._();

  /// 점수를 읽는다. 파일이 없거나 형식이 맞지 않으면 null (예외를 던지지 않는다.)
  static Future<int?> read(UnityScoreFile scoreFile) async {
    for (final dir in await _candidateDirs()) {
      final file = File('${dir.path}/${scoreFile.fileName}');
      try {
        if (!await file.exists()) continue;
        final data = jsonDecode(await file.readAsString());
        if (data is! Map) continue;
        final value = data[scoreFile.key];
        if (value is num && value >= 0) return value.floor(); // 소수점은 버림
      } catch (e) {
        debugPrint('점수 파일 읽기 실패 (${file.path}): $e');
      }
    }
    debugPrint('점수 파일을 찾지 못함: ${scoreFile.fileName}');
    return null;
  }

  static Future<List<Directory>> _candidateDirs() async {
    final dirs = <Directory>[];
    Future<void> add(Future<Directory?> Function() get) async {
      try {
        final dir = await get();
        if (dir != null) dirs.add(dir);
      } catch (_) {
        // 이 플랫폼에서 지원하지 않는 위치는 건너뛴다.
      }
    }

    if (Platform.isAndroid) await add(getExternalStorageDirectory);
    await add(getApplicationSupportDirectory);
    await add(getApplicationDocumentsDirectory);
    return dirs;
  }
}
