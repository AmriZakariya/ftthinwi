import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import 'demo_data.dart';
import 'demo_mode.dart';

/// In-memory fake backend used in demo mode.
///
/// It mirrors the real PHP API contract (multipart form fields in, JSON
/// strings or the "000" success code out) and keeps state for the session,
/// so a submitted intervention/planification/annulation really changes the
/// demande's state in the list.
class DemoBackend {
  DemoBackend._();

  static final DemoBackend instance = DemoBackend._();

  final List<Map<String, dynamic>> _demandes = DemoData.demandes();

  Map<String, String>? _user(String id) {
    for (final u in DemoData.users) {
      if (u["id"] == id) return u;
    }
    return null;
  }

  Map<String, dynamic>? _demande(String? id) {
    for (final d in _demandes) {
      if (d["id"] == id) return d;
    }
    return null;
  }

  /// Returns the response body for [path], or null for an unknown endpoint.
  Object? handle(String path, Map<String, String> fields,
      Map<String, MultipartFile> files) {
    debugPrint("[DemoBackend] $path ${fields.keys.toList()}");

    if (path.endsWith("/users/login_android")) return _login(fields);
    if (path.endsWith("/etats/liste_etats")) return jsonEncode(DemoData.etats());
    if (path.endsWith("/traitements/getFieldsOptions")) {
      return jsonEncode(DemoData.fieldOptions());
    }
    if (path.endsWith("/demandes/get_demandes")) return _list(fields["user_id"]);
    if (path.endsWith("/demandes/get_demandes_byid")) {
      final d = _demande(fields["demande_id"]);
      return jsonEncode({"demandes": d == null ? [] : [d]});
    }
    if (path.endsWith("/traitements/add_mobile")) {
      return _traitement(fields, files, prefix: "Traitement");
    }
    if (path.endsWith("/traitements/blockage_mobile")) {
      return _traitement(fields, files, prefix: "Blockage", forceEtat: "12");
    }
    if (path.endsWith("/demandes/planifier_mobile")) return _planifier(fields);
    if (path.endsWith("/demandes/annuler_mobile")) return _annuler(fields);
    if (path.endsWith("/traitements/send_mail")) return "000";
    if (path.endsWith("/affectations/affecter_mobile")) return _affecter(fields);
    return null;
  }

  String _login(Map<String, String> fields) {
    final username = (fields["username"] ?? "").trim().toLowerCase();
    final password = fields["password"] ?? "";
    Map<String, String>? user;
    for (final u in DemoData.users) {
      if (u["email"] == username) user = u;
    }
    if (user == null || password != DemoData.password) {
      return jsonEncode({"id": 0, "name": ""});
    }
    return jsonEncode({
      "id": user["id"],
      "name": user["name"],
      "role_id": user["role"],
      "user_list": DemoData.users,
    });
  }

  String _list(String? userId) {
    final isAdmin = _user(userId ?? "")?["role"] == "1";
    final list = isAdmin
        ? _demandes
        : _demandes.where((d) => d["user_id"] == userId).toList();
    return jsonEncode({"demandes": list});
  }

  void _addComment(Map<String, dynamic> d, String userId, String text) {
    if (text.trim().isEmpty) return;
    final comments = (d["commentaires"] as List);
    comments.add({
      "id": "${d["id"]}9${comments.length}",
      "user_id": userId,
      "demande_id": d["id"],
      "commentaire": text.trim(),
      "created": DemoData.date(DateTime.now()),
    });
  }

  void _setEtat(Map<String, dynamic> d, String etatId) {
    d["etat_id"] = etatId;
    d["etat_name"] = DemoData.etatName(etatId);
  }

  String _traitement(
    Map<String, String> fields,
    Map<String, MultipartFile> files, {
    required String prefix,
    String? forceEtat,
  }) {
    final d = _demande(fields["demande_id"]);
    if (d == null) return "Demande introuvable";

    final re = RegExp(r'^(?:Traitement|Blockage)\[(.+)\]$');
    for (final e in fields.entries) {
      final m = re.firstMatch(e.key);
      if (m == null) continue;
      final key = m.group(1)!;
      if (key == "commentaire") {
        _addComment(d, fields["user_id"] ?? "", e.value);
      }
      if (d.containsKey(key)) d[key] = e.value;
    }
    // Uploaded photos are replaced by the bundled placeholder for that field.
    for (final key in files.keys) {
      if (d.containsKey(key)) d[key] = DemoData.photoFile(key);
    }
    final etat = forceEtat ?? fields["Traitement[etat_id]"];
    if (etat != null && etat.isNotEmpty) _setEtat(d, etat);
    if (etat == "8" || etat == "7") {
      d["date_resolution"] = DemoData.date(DateTime.now());
    }
    return "000";
  }

  String _planifier(Map<String, String> fields) {
    final d = _demande(fields["demande_id"]);
    if (d == null) return "Demande introuvable";
    final rdv = _normalizeDate(fields["date_rdv"]);
    d["date_rdv"] = rdv;
    _setEtat(d, "11");
    _addComment(d, fields["user_id"] ?? "",
        "Planifiée pour le $rdv. ${fields["commentaire"] ?? ""}");
    return "000";
  }

  String _annuler(Map<String, String> fields) {
    final d = _demande(fields["demande_id"]);
    if (d == null) return "Demande introuvable";
    _setEtat(d, "2");
    _addComment(d, fields["user_id"] ?? "",
        "Annulation : ${fields["commentaire"] ?? ""}");
    return "000";
  }

  String _affecter(Map<String, String> fields) {
    final d = _demande(fields["Demande[id]"]);
    if (d == null || _user(fields["User[id]"] ?? "") == null) return "001";
    d["user_id"] = fields["User[id]"];
    return "000";
  }

  String _normalizeDate(String? raw) {
    if (raw == null || raw.isEmpty) return DemoData.date(DateTime.now());
    try {
      return DemoData.date(DateFormat('yyyy-MM-dd HH:mm:ss').parseLoose(raw));
    } catch (_) {
      return raw;
    }
  }
}

/// Dio interceptor that answers every request from [DemoBackend].
class DemoInterceptor extends Interceptor {
  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final fields = <String, String>{};
    final files = <String, MultipartFile>{};
    final data = options.data;
    if (data is FormData) {
      for (final f in data.fields) {
        fields[f.key] = f.value;
      }
      for (final f in data.files) {
        files[f.key] = f.value;
      }
    } else if (data is Map) {
      data.forEach((k, v) => fields[k.toString()] = v?.toString() ?? "");
    }

    await Future.delayed(DemoMode.latency);

    Object? body;
    try {
      body = DemoBackend.instance.handle(options.path, fields, files);
    } catch (e, st) {
      debugPrint("[DemoBackend] error: $e\n$st");
      handler.reject(DioError(requestOptions: options, error: e));
      return;
    }
    if (body == null) {
      handler.reject(DioError(
        requestOptions: options,
        error: "Demo mode: endpoint non simulé ${options.path}",
      ));
      return;
    }
    handler.resolve(Response(
      requestOptions: options,
      statusCode: 200,
      data: body,
    ));
  }
}
