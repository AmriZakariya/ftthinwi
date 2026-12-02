import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/demo/demo_mode.dart';

/// Kind of offline submission (also the legacy `data_source` value).
class QueueSource {
  static const intervention = "INTERVENTION";
  static const blockage = "BLOCkAGE"; // legacy spelling kept for old files
  static const planification = "PLANIFICATION";
  static const annulation = "ANNULATION";

  static String label(String source) {
    switch (source) {
      case intervention:
        return "Rapport d'intervention";
      case blockage:
        return "Rapport de blocage";
      case planification:
        return "Planification";
      case annulation:
        return "Annulation";
      default:
        return source;
    }
  }
}

/// One pending submission.
class QueueItem {
  QueueItem({
    required this.id,
    required this.source,
    required this.created,
    required this.payload,
    this.attempts = 0,
    this.lastError,
  });

  final String id;
  final String source;
  final DateTime created;
  final Map<String, dynamic> payload;
  int attempts;
  String? lastError;

  String get demandeId => payload["demande_id"]?.toString() ?? "";

  Map<String, dynamic> toJson() => {
        "id": id,
        "source": source,
        "created": created.toIso8601String(),
        "attempts": attempts,
        "lastError": lastError,
        "payload": payload,
      };

  factory QueueItem.fromJson(Map<String, dynamic> j) => QueueItem(
        id: j["id"] as String,
        source: j["source"] as String,
        created: DateTime.tryParse(j["created"] ?? "") ?? DateTime.now(),
        attempts: (j["attempts"] as num?)?.toInt() ?? 0,
        lastError: j["lastError"] as String?,
        payload: Map<String, dynamic>.from(j["payload"] as Map),
      );
}

class SyncResult {
  const SyncResult(this.sent, this.failed, {this.skipped = false});
  final int sent;
  final int failed;
  final bool skipped;
}

/// Durable offline queue for form submissions.
///
/// * Single file, every read-modify-write runs under one lock, so a save
///   made during a sync can no longer be overwritten.
/// * Photos/signature are copied into app storage (the picker writes to the
///   temp/cache dir, which Android may purge before the sync).
/// * Each item carries a unique `client_ref` the backend can use to ignore
///   duplicates if a reply is lost after the server saved the item.
class OfflineQueue {
  OfflineQueue._();

  /// Number of pending items (drives the badge in the list header).
  static final ValueNotifier<int> pending = ValueNotifier(0);

  /// Demande ids that have a pending item (drives the "en attente" chip).
  static final ValueNotifier<Set<String>> pendingDemandes = ValueNotifier({});

  /// Items that failed this many times are flagged in the UI.
  static const int warnAfterAttempts = 3;

  static Future<void> _tail = Future.value();
  static bool _syncing = false;

  static Future<T> _locked<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  static Future<Directory> _dir() async =>
      await getApplicationDocumentsDirectory();

  static Future<File> _file() async =>
      File("${(await _dir()).path}/fileTraitementList.json");

  static Future<Directory> _mediaDir() async {
    final d = Directory("${(await _dir()).path}/offline_media");
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static String _newId() {
    final r = Random.secure();
    final rand = List.generate(6, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    return "${DateTime.now().millisecondsSinceEpoch}-$rand";
  }

  /// Reads the queue; also migrates the legacy format
  /// `{"traitementList": ["<json string>", ...]}`.
  static Future<List<QueueItem>> _read() async {
    final f = await _file();
    if (!f.existsSync()) return [];
    final content = await f.readAsString();
    if (content.trim().isEmpty) return [];
    final dynamic decoded;
    try {
      decoded = json.decode(content);
    } catch (e) {
      // Keep the damaged file for support, start a fresh queue.
      debugPrint("[OfflineQueue] corrupted queue file: $e");
      await f.rename("${f.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}");
      return [];
    }
    if (decoded is Map && decoded["items"] is List) {
      return (decoded["items"] as List)
          .map((e) => QueueItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (decoded is Map && decoded["traitementList"] is List) {
      return (decoded["traitementList"] as List).map((e) {
        final map = Map<String, dynamic>.from(
            e is String ? json.decode(e) as Map : e as Map);
        return QueueItem(
          id: _newId(),
          source: map.remove("data_source")?.toString() ?? QueueSource.intervention,
          created: DateTime.now(),
          payload: map,
        );
      }).toList();
    }
    return [];
  }

  static Future<void> _write(List<QueueItem> items) async {
    final f = await _file();
    final tmp = File("${f.path}.tmp");
    await tmp.writeAsString(json.encode({
      "version": 2,
      "items": items.map((e) => e.toJson()).toList(),
    }));
    await tmp.rename(f.path); // atomic replace
    _publish(items);
  }

  static void _publish(List<QueueItem> items) {
    pending.value = items.length;
    pendingDemandes.value = items.map((e) => e.demandeId).toSet();
  }

  /// Loads the counters at start-up.
  static Future<void> init() => _locked(() async => _publish(await _read()));

  static Future<List<QueueItem>> items() => _locked(_read);

  /// Adds a submission. [payload] is the form data (non-JSON values such as
  /// MultipartFile are dropped); [files] are the photos/signature to keep.
  static Future<bool> enqueue(
    String source,
    Map<String, dynamic> payload,
    Map<String, XFile?> files,
  ) async {
    try {
      final id = _newId();
      final clean = <String, dynamic>{};
      payload.forEach((k, v) {
        if (v == null || v is String || v is num || v is bool) clean[k.toString()] = v;
      });
      final media = await _mediaDir();
      for (final entry in files.entries) {
        final x = entry.value;
        if (x == null) continue;
        final src = File(x.path);
        if (!await src.exists()) continue;
        final ext = x.path.contains('.') ? x.path.split('.').last : 'jpg';
        final target = File("${media.path}/${id}_${entry.key}.$ext");
        await src.copy(target.path); // async: up to 15 photos
        clean[entry.key] = "${target.path};;${x.name}";
      }
      clean["client_ref"] = id;
      clean["isOffline"] = "true"; // same value the old FormData sent
      await _locked(() async {
        final items = await _read();
        items.add(QueueItem(
            id: id, source: source, created: DateTime.now(), payload: clean));
        await _write(items);
      });
      return true;
    } catch (e, st) {
      debugPrint("[OfflineQueue] enqueue failed: $e\n$st");
      return false;
    }
  }

  /// Sends every pending item. Safe to call from anywhere; concurrent calls
  /// are ignored. Never sends anything while demo mode is on.
  static Future<SyncResult> sync() async {
    if (_syncing || DemoMode.enabled) return const SyncResult(0, 0, skipped: true);
    _syncing = true;
    try {
      final snapshot = await items();
      if (snapshot.isEmpty) return const SyncResult(0, 0);
      if (!await Tools.tryConnection()) {
        return SyncResult(0, snapshot.length, skipped: true);
      }
      final done = <String>{};
      final failed = <String, String>{};
      for (final item in snapshot) {
        final error = await _send(item);
        if (error == null) {
          done.add(item.id);
          _deleteMedia(item);
        } else {
          failed[item.id] = error;
        }
      }
      // Merge under the lock: keep items enqueued during the sync.
      await _locked(() async {
        final current = await _read();
        current.removeWhere((e) => done.contains(e.id));
        for (final e in current) {
          if (failed.containsKey(e.id)) {
            e.attempts++;
            e.lastError = failed[e.id];
          }
        }
        await _write(current);
      });
      return SyncResult(done.length, failed.length);
    } catch (e, st) {
      debugPrint("[OfflineQueue] sync failed: $e\n$st");
      return const SyncResult(0, 0);
    } finally {
      _syncing = false;
    }
  }

  static void _deleteMedia(QueueItem item) {
    item.payload.forEach((_, v) {
      if (v is String && v.contains(";;")) {
        final f = File(v.split(";;").first);
        if (f.path.contains("offline_media") && f.existsSync()) {
          try {
            f.deleteSync();
          } catch (_) {}
        }
      }
    });
  }

  static String _endpoint(String source) {
    switch (source) {
      case QueueSource.blockage:
        return "/traitements/blockage_mobile";
      case QueueSource.planification:
        return "/demandes/planifier_mobile";
      case QueueSource.annulation:
        return "/demandes/annuler_mobile";
      default:
        return "/traitements/add_mobile";
    }
  }

  /// Returns null on success, otherwise a short error message.
  /// No GPS/geocoding here: it used to block the sync indoors.
  static Future<String?> _send(QueueItem item) async {
    try {
      final map = <String, dynamic>{};
      for (final e in item.payload.entries) {
        final v = e.value;
        if (v is String && v.contains(";;")) {
          final parts = v.split(";;");
          final f = File(parts.first);
          if (f.existsSync()) {
            map[e.key] = MultipartFile.fromFileSync(f.path,
                filename: parts.length > 1 && parts[1].isNotEmpty
                    ? parts[1]
                    : f.uri.pathSegments.last);
          }
          // A missing file is skipped rather than blocking the whole item.
        } else if (v != null) {
          map[e.key] = v;
        }
      }
      final response = await Tools.createDio().post(
        "${Tools.baseUrl}${_endpoint(item.source)}",
        data: FormData.fromMap(map),
        options: Options(headers: {
          'Content-Type': 'multipart/form-data;charset=UTF-8',
          'Accept': 'application/json',
        }),
      );
      if (response.data.toString().contains("000")) return null;
      return "Réponse du serveur : ${response.data}".substring(
          0, min(120, "Réponse du serveur : ${response.data}".length));
    } on DioError catch (e) {
      return Tools.isServerUnreachable(e)
          ? "Serveur injoignable"
          : "Erreur ${e.response?.statusCode ?? ''}";
    } catch (e) {
      return e.toString();
    }
  }
}
