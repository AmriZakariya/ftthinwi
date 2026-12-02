import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/demo/demo_mode.dart';

enum ConnectivityStatus { initial, connected, disconnected }

class ConnectivityCubit extends Cubit<ConnectivityStatus> {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription? _connectivitySubscription;
  Timer? _periodicCheckTimer;

  /// Single app-wide instance. Screens use `BlocProvider.value` so it is
  /// never closed; it used to be created per screen, which multiplied the
  /// google.com probes, the notices and the offline-queue syncs.
  static final ConnectivityCubit shared = ConnectivityCubit._();

  ConnectivityCubit._() : super(ConnectivityStatus.initial) {
    developer.log('ConnectivityCubit initialized', name: 'ConnectivityCubit');
    _init();
    _startPeriodicCheck();
  }

  Future<void> _init() async {
    developer.log('Initializing connectivity check', name: 'ConnectivityCubit');

    // Listen to connectivity changes
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((result) async {
      // connectivity_plus >= 6 returns a List; comparing it to `none` was always false.
      if (result.contains(ConnectivityResult.none)) {
        developer.log('No network connection', name: 'ConnectivityCubit');
        _safeEmit(ConnectivityStatus.disconnected);
      } else {
        // Check if there is actual internet access
        final hasInternet = await _checkInternetAccess();
        if (hasInternet) {
          developer.log('Internet connected', name: 'ConnectivityCubit');
          _safeEmit(ConnectivityStatus.connected);
        } else {
          developer.log('No internet access (e.g., data exhausted)', name: 'ConnectivityCubit');
          _safeEmit(ConnectivityStatus.disconnected);
        }
      }
    });

    // Check the initial connectivity status
    final initialResult = await _connectivity.checkConnectivity();
    if (initialResult.contains(ConnectivityResult.none)) {
      developer.log('Initial state: No network connection', name: 'ConnectivityCubit');
      _safeEmit(ConnectivityStatus.disconnected);
    } else {
      final hasInternet = await _checkInternetAccess();
      if (hasInternet) {
        developer.log('Initial state: Internet connected', name: 'ConnectivityCubit');
        _safeEmit(ConnectivityStatus.connected);
      } else {
        developer.log('Initial state: No internet access', name: 'ConnectivityCubit');
        _safeEmit(ConnectivityStatus.disconnected);
      }
    }
  }

  Future<bool> _checkInternetAccess() async {
    if (DemoMode.enabled) return true;
    try {
      // Make a request to a reliable server (e.g., Google) with a timeout of 5 seconds
      final response = await http
          .get(Uri.parse('https://www.google.com'))
          .timeout(Duration(seconds: 5)); // Set a timeout of 5 seconds

      return response.statusCode == 200; // If the request is successful, there is internet access
    } on TimeoutException {
      developer.log('Internet check timed out', name: 'ConnectivityCubit');
      return false; // No internet access if the request times out
    } catch (e) {
      developer.log('Error checking internet access: $e', name: 'ConnectivityCubit');
      return false; // No internet access if there's an error
    }
  }

  void _startPeriodicCheck() {
    // Check internet access every 10 seconds
    _periodicCheckTimer = Timer.periodic(Duration(seconds: 30), (timer) async {
      developer.log('Running periodic internet check', name: 'ConnectivityCubit');
      final hasInternet = await _checkInternetAccess();
      developer.log("hasInternet: ${hasInternet}", name: 'ConnectivityCubit');
      if (hasInternet) {
        _safeEmit(ConnectivityStatus.connected);
      } else {
        _safeEmit(ConnectivityStatus.disconnected);
      }
    });
  }

  /// Emits only real changes; on a change after start-up, notifies the user
  /// and replays the offline queue when the connection comes back.
  void _safeEmit(ConnectivityStatus status) {
    if (isClosed || status == state) return;
    final previous = state;
    emit(status);
    if (previous == ConnectivityStatus.initial) return;
    if (status == ConnectivityStatus.connected) {
      showSimpleNotification(
        const Text("En ligne : synchronisation en cours"),
        background: Colors.green,
        duration: const Duration(seconds: 4),
        position: NotificationPosition.bottom,
      );
      Tools.readFileTraitementList();
    } else if (status == ConnectivityStatus.disconnected) {
      showSimpleNotification(
        const Text("Hors ligne : les saisies seront envoyées plus tard"),
        background: Colors.red,
        duration: const Duration(seconds: 4),
        position: NotificationPosition.bottom,
      );
    }
  }

  @override
  Future<void> close() {
    developer.log('ConnectivityCubit closed', name: 'ConnectivityCubit');
    _connectivitySubscription?.cancel();
    _periodicCheckTimer?.cancel();
    return super.close();
  }
}