import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/user.dart';

const _userSnapshotKey = 'transfa_user_snapshot';

Future<void> writeUserSnapshot(AppUser user) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_userSnapshotKey, jsonEncode(user.toJson()));
}

Future<AppUser?> readUserSnapshot() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_userSnapshotKey);
  if (raw == null) return null;
  try {
    return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
}

Future<void> clearUserSnapshot() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_userSnapshotKey);
}
