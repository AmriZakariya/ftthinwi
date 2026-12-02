import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:telcabo/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_form_bloc/flutter_form_bloc.dart';
import 'package:http/http.dart' as http;
import 'dart:developer' as developer;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:dio/adapter.dart';
import 'package:dio_logger/dio_logger.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image/image.dart' as imagePlugin;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telcabo/DemandeList.dart';
import 'package:telcabo/custome/connectivity_check.dart';
import 'package:telcabo/models/response_get_demandes.dart';
import 'package:telcabo/models/response_get_list_field_options.dart';
import 'package:telcabo/models/response_get_liste_etats.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:telcabo/demo/demo_backend.dart';
import 'package:telcabo/demo/demo_mode.dart';
import 'package:telcabo/ui/brand.dart';
import 'package:telcabo/offline/offline_queue.dart';
import 'custome/response_get_list_users.dart';

/// Utility class for network calls, file handling, and data caching.
class Tools {
  static String baseUrl = "https://ftthinwi.castlit.com";
  static bool localWatermark = false;

  // Selected demande and cached data
  static Demande? selectedDemande;
  static ResponseGetDemandesList? demandesListSaved;

  // Common fields
  static int currentStep = 1;
  static String selectedBlockageEtatId = "12";
  static Map? searchFilter = {};
  static String currentDemandesEtatFilter = "";
  static String deviceToken = "";
  static String fcmToken = "";
  static String userId = "";
  static String userName = "";
  static String userEmail = "";
  static String roleId = "";

  // Demand states
  static const String EN_COURS = "1";
  static const String ANNULATION_CLIENT = "2";
  static const String ATTENTE_RETOUR_CLIENT = "3";
  static const String CLIENT_INJOIGNABLE = "4";
  static const String CONTACT_ERRONE = "5";
  static const String DOUBLON = "6";
  static const String ATTENTE_ACTIVATION = "7";
  static const String FIN_INSTALLATION = "8";
  static const String INTERVENTION_BLOQUEE = "9";
  static const String INSTALLATION_EN_COURS = "10";
  static const String PLANIFIEE = "11";
  static const String BLOCAGE_INSTALLATION = "12";

  static const List<Map<String, String>> etats = [
    {"title": "Demandes en cours", "etat": Tools.EN_COURS},
    {"title": "Annulation client", "etat": Tools.ANNULATION_CLIENT},
    {"title": "Attente retour client", "etat": Tools.ATTENTE_RETOUR_CLIENT},
    {"title": "Client injoignable", "etat": Tools.CLIENT_INJOIGNABLE},
    {"title": "Contact erroné", "etat": Tools.CONTACT_ERRONE},
    {"title": "Doublon", "etat": Tools.DOUBLON},
    {"title": "Attente activation", "etat": Tools.ATTENTE_ACTIVATION},
    {"title": "Fin installation", "etat": Tools.FIN_INSTALLATION},
    {"title": "Intervention bloquée", "etat": Tools.INTERVENTION_BLOQUEE},
    {"title": "Installation en cours", "etat": Tools.INSTALLATION_EN_COURS},
    {"title": "Planifiée", "etat": Tools.PLANIFIEE},
    {"title": "Blocage installation", "etat": Tools.BLOCAGE_INSTALLATION},
  ];


  // Language and colors
  static String languageCode = "ar";
  static final Color colorPrimary = AppColors.primary;
  static final Color colorSecondary = AppColors.primaryDark;
  static final Color colorBackground = AppColors.background;

  // Local files
  static File filePannesList = File("");
  static File fileEtatsList = File("");
  static File fileFieldOptions = File("");
  static File fileDemandesList = File("");
  static File fileTraitementList = File("");

  // Connectivity
  static ConnectivityResult? connectivityResult;

  /// Unified logging method for easier log filtering.
  static void _log(String message) {
    print("[Tools] $message");
  }

  /// Unified error logging method.
  static void _logError(String message,
      [dynamic error, StackTrace? stackTrace]) {
    print("[Tools:ERROR] $message");
    if (error != null) print("[Tools:ERROR] Error: $error");
    if (stackTrace != null) print("[Tools:ERROR] StackTrace: $stackTrace");
  }

  /// Single factory for every HTTP client in the app.
  /// Adds timeouts (the app used to hang forever on a dead backend) and,
  /// in demo mode, the [DemoInterceptor] that serves fake data.
  ///
  /// All clients share one connection pool (keep-alive): a new client per
  /// request meant a new TCP + TLS handshake every time. Request/response
  /// logging is debug-only.
  static Dio createDio() {
    final dio = Dio(BaseOptions(
      connectTimeout: 8000,
      receiveTimeout: 30000,
      sendTimeout: 120000, // photo uploads on slow networks
    ));
    dio.httpClientAdapter = _sharedAdapter;
    if (DemoMode.enabled) dio.interceptors.add(DemoInterceptor());
    if (kDebugMode) dio.interceptors.add(dioLoggerInterceptor);
    return dio;
  }

  static final HttpClientAdapter _sharedAdapter = DefaultHttpClientAdapter();

  /// URL of a demande photo stored on the backend.
  static String demandeImageUrl(String fileName) =>
      "$baseUrl/img/demandes/$fileName";

  /// Image provider for a backend photo URL. In demo mode the bundled
  /// placeholder from assets/demo/photos/ is used instead.
  ///
  /// [decodeWidth] decodes the image at display size (thumbnails used to
  /// decode full-resolution photos, costing memory and frames).
  static ImageProvider demandeImageProvider(String url, {int? decodeWidth}) {
    final ImageProvider provider;
    if (DemoMode.enabled) {
      provider = AssetImage("assets/demo/photos/${url.split('/').last}");
    } else {
      provider = CachedNetworkImageProvider(url);
    }
    return decodeWidth == null
        ? provider
        : ResizeImage(provider, width: decodeWidth, allowUpscaling: false);
  }

  /// Opens the dialer for a client (keeps the existing call-routing prefix).
  /// Never throws: tablets without telephony just do nothing.
  static Future<void> callClient(String? phone) async {
    if (phone == null || phone.trim().isEmpty) return;
    try {
      await launchUrl(Uri(scheme: 'tel', path: '0665501780,${phone.trim()}'));
    } catch (e) {
      _logError("callClient failed", e);
    }
  }

  /// Gets a human-readable language name.
  static String getLanguageName() {
    switch (languageCode) {
      case "ar":
        return "العربية";
      case "fr":
        return "Français";
      default:
        return languageCode;
    }
  }

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'https://www.googleapis.com/auth/userinfo.profile',
    ],
  );

  // static List<User> user

  static List<User> userList = [];
  /// Initialize local files used for caching.
  /// Must be awaited before any download: the first downloads used to run
  /// before the file paths were set and were silently not cached.
  static Future<void> initFiles() {
    _log("initFiles started");
    return getApplicationDocumentsDirectory().then((Directory directory) {
      filePannesList = File("${directory.path}/filePannesList.json");
      fileEtatsList = File("${directory.path}/fileEtatsList.json");
      fileFieldOptions = File("${directory.path}/fileFieldOptions.json");
      fileDemandesList = File("${directory.path}/fileDemandesList.json");
      fileTraitementList = File("${directory.path}/fileTraitementList.json");

      if (!filePannesList.existsSync()) filePannesList.createSync();
      if (!fileEtatsList.existsSync()) fileEtatsList.createSync();
      if (!fileFieldOptions.existsSync()) fileFieldOptions.createSync();
      if (!fileDemandesList.existsSync()) fileDemandesList.createSync();
      if (!fileTraitementList.existsSync()) fileTraitementList.createSync();
    }).catchError((e) {
      _logError("initFiles exception", e);
    });
  }

  /// Attempts a network call and on failure returns fallback data.
  static Future<T> _callApiWithFallback<T>({
    required Future<T> Function() apiCall,
    required T Function() fallback,
    String apiName = "",
  }) async {
    _log("$apiName: API call started");
    try {
      return await apiCall();
    } catch (e) {
      _logError("$apiName: Exception caught", e);
      _log("$apiName: Falling back to local data");
      return fallback();
    }
  }

  /// Generic method to decode response data (assumes `response.data` is a JSON string).
  static dynamic _decodeResponseData(Response response, String apiName) {
    if (response.statusCode == 200 &&
        response.data != null &&
        response.data.toString().isNotEmpty) {
      try {
        return jsonDecode(response.data);
      } catch (e) {
        _logError("$apiName: JSON decode error", e);
        return null;
      }
    } else {
      _logError("$apiName: Empty or invalid response");
      return null;
    }
  }

  static Future<ResponseGetListEtats> callWSGetEtats() async {
    Dio dio = createDio();
    return _callApiWithFallback<ResponseGetListEtats>(
      apiCall: () async {
        _log("callWSGetEtats: calling API");
        final response = await dio.get("$baseUrl/etats/liste_etats");
        final decoded = _decodeResponseData(response, "callWSGetEtats");
        if (decoded != null) {
          writeToFileEtatsList(decoded);
          return ResponseGetListEtats.fromJson(decoded);
        }
        throw Exception("Invalid response from server");
      },
      fallback: readfileEtatsList,
      apiName: "callWSGetEtats",
    );
  }

  static Future<ResponseGetFieldOptions> callWSGetFieldOptions() async {
    Dio dio = createDio();
    return _callApiWithFallback<ResponseGetFieldOptions>(
      apiCall: () async {
        _log("callWSGetFieldOptions: calling API");
        final response = await dio.get("$baseUrl/traitements/getFieldsOptions");
        final decoded = _decodeResponseData(response, "callWSGetFieldOptions");
        if (decoded != null && decoded is List) {
          writeToFileFieldOptions(decoded);
          return ResponseGetFieldOptions.fromJson(decoded);
        }
        throw Exception("Invalid response from server");
      },
      fallback: readfileFieldOptions,
      apiName: "callWSGetFieldOptions",
    );
  }

  /// Fetches the demandes list; falls back to the local cache on failure.
  /// JSON is decoded on a background isolate and the raw response is cached
  /// as-is (it used to be decoded, re-encoded and written on the UI thread).
  static Future<ResponseGetDemandesList> getDemandes() async {
    try {
      final response = await createDio().post(
        "$baseUrl/demandes/get_demandes",
        data: FormData.fromMap({"user_id": userId}),
        options: Options(headers: {
          'Content-Type': 'multipart/form-data;charset=UTF-8',
          'Accept': 'application/json',
        }),
      );
      final raw = response.data?.toString() ?? "";
      if (response.statusCode != 200 || raw.isEmpty) {
        return await readDemandesCacheAsync();
      }
      final list = await compute(_parseDemandes, raw);
      if (fileDemandesList.path.isNotEmpty) {
        unawaited(fileDemandesList.writeAsString(raw).catchError((e) {
          _logError("getDemandes: cache write failed", e);
          return fileDemandesList;
        }));
      }
      return list;
    } catch (e) {
      _logError("getDemandes failed, using cache", e);
      return await readDemandesCacheAsync();
    }
  }

  /// Reads the cached demandes without blocking the UI thread.
  static Future<ResponseGetDemandesList> readDemandesCacheAsync() async {
    try {
      if (fileDemandesList.path.isEmpty || !fileDemandesList.existsSync()) {
        return ResponseGetDemandesList(demandes: []);
      }
      final raw = await fileDemandesList.readAsString();
      if (raw.trim().isEmpty) return ResponseGetDemandesList(demandes: []);
      return await compute(_parseDemandes, raw);
    } catch (e) {
      _logError("readDemandesCacheAsync failed", e);
      return ResponseGetDemandesList(demandes: []);
    }
  }

  /// Sends an email for the selected demande.
  static Future<bool> callWSSendMail() async {
    Dio dio = createDio();
    FormData formData = FormData.fromMap({"demande_id": selectedDemande?.id});
    try {
      _log("callWSSendMail: calling API");
      Response apiRespon = await dio.post(
        "$baseUrl/traitements/send_mail",
        data: formData,
        options: Options(
          method: "POST",
          headers: {
            'Content-Type': 'multipart/form-data;charset=UTF-8',
            'Accept': 'application/json',
          },
        ),
      );
      _log(
          "callWSSendMail: Response ${apiRespon.statusCode}, body: ${apiRespon.data}");
      return (apiRespon.statusCode == 200 && apiRespon.data == "000");
    } catch (e, st) {
      _logError("callWSSendMail: Exception", e, st);
      return false;
    }
  }

  /// Write pannes list to local file
  static void writeToFilePannesList(Map jsonMapContent) {
    _log("writeToFilePannesList");
    try {
      filePannesList.writeAsStringSync(json.encode(jsonMapContent));
    } catch (e, st) {
      _logError("writeToFilePannesList exception", e, st);
    }
  }

  /// Write etats list to local file
  static void writeToFileEtatsList(Map<String, dynamic> jsonMapContent) {
    _log("writeToFileEtatsList");
    _etatsCache = null;
    try {
      fileEtatsList.writeAsStringSync(json.encode(jsonMapContent));
    } catch (e, st) {
      _logError("writeToFileEtatsList exception", e, st);
    }
  }

  static void writeToFileFieldOptions(List<dynamic> jsonContent) {
    _log("writeToFileFieldOptions");
    _fieldOptionsCache = null;
    _offreNames.clear();
    _offreNamesLoaded = false;
    try {
      fileFieldOptions.writeAsStringSync(json.encode(jsonContent));
    } catch (e, st) {
      _logError("writeToFileFieldOptions exception", e, st);
    }
  }

  /// Writes the demandes cache. Encoding runs in a background isolate and
  /// the write is async (it used to block the UI on every offline save).
  static Future<void> writeToFileDemandeList(Map jsonMapContent) async {
    try {
      final raw = await compute(_encodeJson, jsonMapContent);
      if (fileDemandesList.path.isNotEmpty) await fileDemandesList.writeAsString(raw);
    } catch (e, st) {
      _logError("writeToFileDemandeList exception", e, st);
    }
  }

  /// Reads the traitement list from local file and tries to sync it with API.
  /// Replays the offline queue (see OfflineQueue), then refreshes the list
  /// so the server state replaces the local optimistic update.
  static Future<SyncResult> readFileTraitementList() async {
    final result = await OfflineQueue.sync();
    if (result.sent > 0) {
      try {
        demandesListSaved = await getDemandes();
        demandeListKey.currentState?.filterListByMap();
      } catch (e) {
        _logError("readFileTraitementList: refresh after sync failed", e);
      }
    }
    return result;
  }

  /// Error code returned by the forms when the server can't be reached, so
  /// they can fall back to the offline queue instead of losing the input.
  static const String networkErrorCode = "__NETWORK__";

  /// True when the request never got a usable answer (no connection,
  /// timeout, or server error 5xx), as opposed to a business refusal.
  static bool isServerUnreachable(DioError e) {
    final status = e.response?.statusCode;
    return status == null || status >= 500;
  }

  /// Applies a submitted change to the local copy right away (offline save),
  /// so the list shows the new state before the server confirms it.
  static void applyLocalUpdate({
    required String demandeId,
    String? etatId,
    String? dateRdv,
  }) {
    final list = demandesListSaved?.demandes ?? [];
    for (final d in [...list, if (selectedDemande != null) selectedDemande!]) {
      if (d.id != demandeId) continue;
      if (etatId != null && etatId.isNotEmpty) {
        d.etatId = etatId;
        final etat = readfileEtatsList()
            .etats
            ?.where((e) => e.id == etatId)
            .toList();
        if (etat != null && etat.isNotEmpty) d.etatName = etat.first.name ?? d.etatName;
      }
      if (dateRdv != null && dateRdv.isNotEmpty) d.dateRdv = dateRdv;
    }
    if (demandesListSaved != null) {
      writeToFileDemandeList(demandesListSaved!.toJson());
    }
    demandeListKey.currentState?.filterListByMap();
  }

  static Future<bool> callAffectUserAPI(String userId, String demandeId) async {
    _log("callAffectUserAPI started");

    // Prepare the JSON map content
    Map<String, dynamic> jsonMapContent = {
      "User[id]": userId,
      "Demande[id]": demandeId,
      "CurrentUser[id]": Tools.userId,
    };

    // Convert to FormData
    FormData formData = FormData.fromMap(jsonMapContent);

    logFormData(formData);
    try {
      Dio dio = createDio();
      _log("callAffectUserAPI: calling API");

      // Call the API
      Response apiResponse = await dio.post(
        "$baseUrl/affectations/affecter_mobile", // Updated endpoint
        data: formData,
        options: Options(
          method: "POST",
          headers: {
            'Content-Type': 'multipart/form-data;charset=UTF-8',
          },
        ),
      );

      _log("callAffectUserAPI: Response ${apiResponse.data}");

      // Check if the response contains "000" (success indicator)
      return (apiResponse.data.contains("000"));
    } catch (e, st) {
      _logError("callAffectUserAPI: Exception", e, st);
      return false;
    }
  }

  /// Generic file reader with JSON parsing and fallback to empty response.
  static T _readFile<T>(
      File file,
      T Function(dynamic) fromJson, // Accept any JSON structure
      T emptyResponse,
      ) {
    _log("Reading file: ${file.path}");
    try {
      String fileContent = file.readAsStringSync();
      if (fileContent.isNotEmpty) {
        dynamic data = json.decode(fileContent);
        return fromJson(data); // Allow `fromJson` to handle both Map and List
      } else {
        _log("File is empty: ${file.path}");
      }
    } catch (e, st) {
      _logError("Exception while reading ${file.path}", e, st);
    }
    return emptyResponse;
  }

  /// Reads etats list from local file.
  // Parsed once and kept in memory (forms and cards used to re-read and
  // decode these files from disk on the UI thread, repeatedly).
  static ResponseGetListEtats? _etatsCache;
  static ResponseGetFieldOptions? _fieldOptionsCache;

  static ResponseGetListEtats readfileEtatsList() {
    final cached = _etatsCache;
    if (cached != null) return cached;
    final read = _readFile<ResponseGetListEtats>(
      fileEtatsList,
      (data) => ResponseGetListEtats.fromJson(data),
      ResponseGetListEtats(
          etats: []), // Default value if file is empty or fails
    );
    if ((read.etats ?? []).isNotEmpty) _etatsCache = read;
    return read;
  }

  static ResponseGetFieldOptions readfileFieldOptions() {
    final cached = _fieldOptionsCache;
    if (cached != null) return cached;
    final read = _readFile<ResponseGetFieldOptions>(
      fileFieldOptions,
      (data) => ResponseGetFieldOptions.fromJson(data as List<dynamic>),
      ResponseGetFieldOptions(fieldOptions: []),
    );
    if (read.fieldOptions.isNotEmpty) _fieldOptionsCache = read;
    return read;
  }

  /// Reads demandes list from local file.
  static ResponseGetDemandesList readfileDemandesList() {
    return _readFile<ResponseGetDemandesList>(
      fileDemandesList,
      (data) => ResponseGetDemandesList.fromJson(data),
      ResponseGetDemandesList(demandes: []),
    );
  }

  /// Gets etats list from either API or local cache.
  static Future<ResponseGetListEtats> getEtatsListFromLocalAndInternet() async {
    _log("getEtatsListFromLocalAndInternet started");
    if (await tryConnection()) {
      return callWSGetEtats();
    } else {
      return readfileEtatsList();
    }
  }

  static Future<ResponseGetFieldOptions>
      getFieldOptionsFromLocalAndInternet() async {
    _log("getFieldOptionsFromLocalAndInternet started");
    if (await tryConnection()) {
      return callWSGetFieldOptions();
    } else {
      return readfileFieldOptions();
    }
  }

  /// Checks that the backend itself answers (not just "the internet").
  static Future<bool> tryConnection() async {
    if (DemoMode.enabled) return true;
    try {
      final response = await http
          .get(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 6));
      return response.statusCode < 500;
    } on TimeoutException {
      developer.log('Backend check timed out', name: 'Tools');
      return false;
    } catch (e) {
      developer.log('Backend not reachable: $e', name: 'Tools');
      return false;
    }
  }

  /// Gets demandes list from either API or local cache.
  /// One round trip: getDemandes already falls back to the cache.
  static Future<ResponseGetDemandesList> getListDemandeFromLocalAndINternet() =>
      getDemandes();

  static Future<bool> callWsLogin(Map<String, dynamic> formDateValues) async {
    _log("callWsLogin started");

    formDateValues["registration_id"] = deviceToken;
    // The FCM OAuth token used to be minted on the device from a bundled
    // service-account key (security issue). The backend must generate it
    // server-side; the app only sends its FCM registration token.
    formDateValues["fcm_token"] = deviceToken;
    _log("Request Data: ${formDateValues.toString()}");

    final formData = FormData.fromMap(formDateValues);
    final dio = createDio();

    try {
      _log("callWsLogin: calling API");
      final response = await dio.post(
        "$baseUrl/users/login_android",
        data: formData,
        options: Options(
          headers: {
            'Content-Type': 'multipart/form-data;charset=UTF-8',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final result = json.decode(response.data);
        final uid = result["id"]?.toString() ?? "";
        final uname = result["name"]?.toString() ?? "";
        _log("Response Data: $result");

        if (uid.isNotEmpty && uid != "0") {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('isOnline', true);
          await prefs.setString('userId', uid);
          await prefs.setString('userName', uname);
          await prefs.setString('role_id', result["role_id"]?.toString() ?? "");
          await prefs.setString('userEmail', formDateValues["username"] ?? "");
          userId = uid;
          userName = uname;
          roleId = result["role_id"]?.toString() ?? "";
          userEmail = formDateValues["username"] ?? "";

          // Parse and populate the userList
          if (result.containsKey("user_list")) {
            userList = (result["user_list"] as List)
                .map((userJson) => User.fromJson(userJson))
                .toList();
            // Persisted so the admin affectation list survives a restart.
            await prefs.setString('userList',
                jsonEncode(userList.map((u) => u.toJson()).toList()));
          }
          return true;
        }
      }
    } catch (e, st) {
      _logError("callWsLogin: Exception", e, st);
    }

    return false;
  }

  /// Clears the session on logout. Keeps the login for "Se souvenir de moi"
  /// and the offline queue (unsent work must not be lost).
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in ['isOnline', 'userId', 'userName', 'role_id', 'userList']) {
      await prefs.remove(key);
    }
    userId = "";
    userName = "";
    roleId = "";
    userList = [];
    selectedDemande = null;
    demandesListSaved = null;
    searchFilter = {};
    currentDemandesEtatFilter = "";
    try {
      // The cached list belongs to the previous user.
      if (fileDemandesList.path.isNotEmpty) fileDemandesList.writeAsStringSync("");
    } catch (e) {
      _logError("logout: could not clear cached demandes", e);
    }
  }

  /// Determines the device's current position.
  static Future<Position> determinePosition() async {
    _log("determinePosition started");
    if (DemoMode.enabled) {
      return Position(
        latitude: DemoMode.latitude,
        longitude: DemoMode.longitude,
        timestamp: DateTime.now(),
        accuracy: 5,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    }
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Les services de localisation sont désactivés.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Les autorisations de localisation sont refusées');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error(
          'Les autorisations de localisation sont définitivement refusées.');
    }

    // A recent fix is good enough and instant; a fresh one is capped so a
    // submit never waits 10-30 s for GPS indoors.
    final last = await Geolocator.getLastKnownPosition();
    if (last != null &&
        DateTime.now().difference(last.timestamp) < const Duration(minutes: 2)) {
      return last;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
    } on TimeoutException {
      if (last != null) return last;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
    }
  }

  /// Refreshes the selected demande from API and updates the local cache.
  static Future<bool> refreshSelectedDemande() async {
    _log("refreshSelectedDemande started");
    FormData formData =
        FormData.fromMap({"demande_id": selectedDemande?.id ?? ""});
    try {
      Dio dio = createDio();
      Response apiRespon = await dio.post(
        "$baseUrl/demandes/get_demandes_byid",
        data: formData,
        options: Options(
          method: "POST",
          headers: {
            'Content-Type': 'multipart/form-data;charset=UTF-8',
            'Accept': 'application/json',
          },
        ),
      );

      var decoded = _decodeResponseData(apiRespon, "refreshSelectedDemande");
      if (decoded != null) {
        ResponseGetDemandesList demandesList =
            ResponseGetDemandesList.fromJson(decoded);
        selectedDemande = demandesList.demandes?.first;

        int? selectedIndex = demandesListSaved?.demandes
            ?.indexWhere((element) => element.id == selectedDemande?.id);

        if (selectedIndex != null &&
            selectedIndex >= 0 &&
            selectedDemande != null) {
          demandesListSaved?.demandes?[selectedIndex] = selectedDemande!;


          // Notify UI that the demandes list has been updated
          demandeListKey.currentState?.filterListByMap();
        }
        return true;
      }
      return false;
    } catch (e, st) {
      _logError("refreshSelectedDemande: Exception", e, st);
      return false;
    }
  }

  /// Returns an address string based on current location.
  static Future<String> getAddressFromLatLng() async {
    _log("getAddressFromLatLng started");
    Position position = await determinePosition();
    String coordinateString =
        "( latitude = ${position.latitude} longitude = ${position.longitude} )";
    if (DemoMode.enabled) return "$coordinateString ${DemoMode.address}";
    // Reverse geocoding needs network. Offline it used to throw and block the
    // whole submit (offline queue never reached); fall back to coordinates.
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
              position.latitude, position.longitude)
          .timeout(const Duration(seconds: 5));
      if (placemarks.isEmpty) return coordinateString;
      Placemark place = placemarks[0];
      String fullAddress =
          " ${place.locality}, ${place.postalCode}, ${place.country}";
      return "$coordinateString $fullAddress";
    } catch (e) {
      _logError("getAddressFromLatLng: geocoding failed, using coordinates", e);
      return coordinateString;
    }
  }

  /// Returns a color corresponding to the demande state.
  static Color getColorByEtatId(String? etatId) {
    switch (etatId) {
      case EN_COURS:
        return const Color(0xFF64748B); // slate
      case ANNULATION_CLIENT:
        return const Color(0xFFE5484D); // red
      case ATTENTE_RETOUR_CLIENT:
        return const Color(0xFFF59E0B); // amber
      case CLIENT_INJOIGNABLE:
        return const Color(0xFFF97316); // orange
      case CONTACT_ERRONE:
        return const Color(0xFFE11D48); // rose
      case DOUBLON:
        return const Color(0xFF9333EA); // purple
      case ATTENTE_ACTIVATION:
        return const Color(0xFF0EA5E9); // sky
      case FIN_INSTALLATION:
        return const Color(0xFF16A34A); // green
      case INTERVENTION_BLOQUEE:
        return const Color(0xFFDC2626); // red
      case INSTALLATION_EN_COURS:
        return const Color(0xFF0D9488); // teal
      case PLANIFIEE:
        return const Color(0xFF6366F1); // indigo
      case BLOCAGE_INSTALLATION:
        return const Color(0xFFB91C1C); // dark red
      default:
        return const Color(0xFF94A3B8);
    }
  }

  /// Offer label for an offre_id, from the cached field options.
  static Future<void>? _firebaseInit;

  /// Single Firebase initialisation shared by every caller (several screens
  /// initialised it concurrently: "FirebaseApp [DEFAULT] already exists").
  static Future<void> ensureFirebase() {
    return _firebaseInit ??= () async {
      try {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform);
        }
      } catch (e) {
        _firebaseInit = null; // allow a retry later
        _logError("Firebase init failed", e);
      }
    }();
  }

  static Future<void>? _referenceRefresh;

  /// Downloads states and field options (cached to files). Concurrent calls
  /// share the same request.
  static Future<void> refreshReferenceData() {
    return _referenceRefresh ??= Future.wait([
      callWSGetEtats(),
      callWSGetFieldOptions(),
    ]).then((_) {}).whenComplete(() => _referenceRefresh = null);
  }

  /// Makes sure reference data is available before a form uses it.
  static Future<void> ensureReferenceData() async {
    if (_referenceRefresh != null) {
      await _referenceRefresh;
      return;
    }
    if ((readfileEtatsList().etats ?? []).isEmpty ||
        readfileFieldOptions().fieldOptions.isEmpty) {
      await refreshReferenceData();
    }
  }

  /// Clears cached reference data and demandes (used when switching between
  /// demo and real data). The offline queue is kept.
  static Future<void> resetCachedData() async {
    for (final f in [fileEtatsList, fileFieldOptions, fileDemandesList]) {
      try {
        if (f.path.isNotEmpty) f.writeAsStringSync("");
      } catch (_) {}
    }
    _offreNames.clear();
    _offreNamesLoaded = false;
    _etatsCache = null;
    _fieldOptionsCache = null;
    demandesListSaved = null;
    selectedDemande = null;
  }

  static final Map<String, String> _offreNames = {};
  static bool _offreNamesLoaded = false;

  /// Called from every card build: the lookup table is built at most once
  /// (it used to re-read the options file per card while it was empty).
  static String offreName(String? id) {
    if (id == null || id.isEmpty) return "";
    if (!_offreNamesLoaded) {
      _offreNamesLoaded = true;
      for (final g in readfileFieldOptions().fieldOptions) {
        if (g.key == 'offre') {
          for (final o in g.options) {
            _offreNames[o.id] = o.name;
          }
        }
      }
    }
    return _offreNames[id] ?? id;
  }

  static String? formatTimeOfDayToDateTimeString(TimeOfDay? timeOfDay) {
    if (timeOfDay == null) return null;
    final now = DateTime.now();
    final dateTime = DateTime(now.year, now.month, now.day, timeOfDay.hour, timeOfDay.minute);
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime);
  }


  static Future<void> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // The user canceled the sign-in
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // `googleAuth.aLiscessToken` and `googleAuth.idToken` can be sent to your backend
      // to verify and create a session. You can also integrate these tokens with
      // Firebase Auth or any other auth system if needed.

      print("User signed in: ${googleUser.displayName}");
      print("User email: ${googleUser.email}");
      print("Access Token: ${googleAuth.accessToken}");
      print("ID Token: ${googleAuth.idToken}");

      // You can store user info or navigate to a new screen after successful sign-in.
    } catch (error) {
      print("Google sign-in failed: $error");
    }
  }

  static String getMsgShare(int currentStepNotifier) {
    final demande = Tools.selectedDemande;

    return '''
      REF: ${demande?.numero ?? ""}
      CASE ID: ${demande?.parent ?? ""}
      CLIENT: ${demande?.consommateur ?? ""}
      ADRESSE: ${demande?.adresseComplement1 ?? ""}
      ETAT: ${demande?.etatName ?? ""}
      ''';
  }

  static void logFormData(FormData formData) {
    debugPrint("=== FormData Content ===");

    // Log des champs texte
    for (var field in formData.fields) {
      debugPrint("Text Field - ${field.key}: ${field.value}");
    }

    // Log des fichiers
    for (var file in formData.files) {
      debugPrint("File Field - ${file.key}: ${file.value.filename}, ContentType: ${file.value.contentType}");
    }

    debugPrint("========================");
  }
}

Widget buildConnectivityStatus(ConnectivityStatus state, BuildContext context) {
  if (state == ConnectivityStatus.initial) {
    // Unknown: Display nothing
    return Container();
  }

  if (state == ConnectivityStatus.connected) {
    // Online: Display a green bar
    return Positioned(
      bottom: 0,
      child: Center(
        child: Container(
          color: Colors.green,
          width: MediaQuery.of(context).size.width,
          padding: EdgeInsets.zero,
          height: 6,
        ),
      ),
    );

  } else {
    // Offline: Display a grey bar with a message
    return Positioned(
      bottom: 0,
      child: Center(
        child: Container(
          color: Colors.grey.shade400,
          width: MediaQuery.of(context).size.width,
          padding: EdgeInsets.zero,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                "Pas d'accès internet", // Message when offline
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top-level so it can run in a background isolate (compute).
ResponseGetDemandesList _parseDemandes(String raw) =>
    ResponseGetDemandesList.fromJson(jsonDecode(raw) as Map<String, dynamic>);

String _encodeJson(Map value) => jsonEncode(value);
