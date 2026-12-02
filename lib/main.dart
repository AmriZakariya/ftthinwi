import 'dart:async';

import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_bloc/flutter_form_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:telcabo/SplashPage.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/ui/brand.dart';
import 'package:telcabo/demo/demo_mode.dart';
import 'package:telcabo/offline/offline_queue.dart';
import 'package:flutter/foundation.dart';

import 'firebase_options.dart';


void main() {
  // Silence print/debugPrint in release builds: the app logged full API
  // responses and cached files, which costs time on every request.
  runZoned(_main,
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) {
          if (kDebugMode) parent.print(zone, line);
        },
      ));
}

Future<void> _main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode) debugPrint = (String? message, {int? wrapWidth}) {};

  // Never let an unexpected error kill the session: log it and continue.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint("Uncaught error: $error\n$stack");
    return true;
  };

  // Low-RAM phones: the default image cache (100 MB / 1000 images) is too
  // large; photos are already decoded at display size.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20;
  PaintingBinding.instance.imageCache.maximumSize = 100;

  // Only fast, local work before the first frame. Network calls, Firebase
  // and permissions used to run here and could block start-up for ~30 s on
  // a slow network.
  await EasyLocalization.ensureInitialized();
  await Tools.initFiles();
  await DemoMode.load();

  // Accepting any TLS certificate is only tolerated in debug builds.
  if (kDebugMode) HttpOverrides.global = MyHttpOverrides();

  runApp(
    EasyLocalization(
      supportedLocales: [Locale('fr')],
      path: 'assets/translations', // <-- change the path of the translation files
      fallbackLocale: Locale('fr'),
      startLocale: Locale('fr'),
      saveLocale: false,
      // child: NotificationMessagesApp(),
      child: MyApp(),


    ),
  );

  unawaited(_initInBackground());
}



/// Start-up work that must not delay the first screen. Camera and location
/// permissions are now asked when first needed (photo, scan, GPS).
Future<void> _initInBackground() async {
  // Each step is independent: one failure must not skip the others.
  for (final step in <Future<void> Function()>[
    Tools.ensureFirebase,
    OfflineQueue.init,
    Tools.refreshReferenceData,
  ]) {
    try {
      await step();
    } catch (e) {
      debugPrint("Background init step failed: $e");
    }
  }
}

class MyApp extends StatefulWidget {

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {


  /// FCM registration token (sent at login). getToken() throws offline
  /// (SERVICE_NOT_AVAILABLE): keep going without it.
  void getDeviceToken() async {
    if (DemoMode.enabled) return;
    try {
      await Tools.ensureFirebase();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      final token = await FirebaseMessaging.instance.getToken();
      Tools.deviceToken = token ?? "";
      Tools.fcmToken = Tools.deviceToken;
    } catch (e) {
      debugPrint("FCM token unavailable: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    Tools.languageCode = context.locale.languageCode ;

    List<LocalizationsDelegate<dynamic>> localizationsDelegatesList = context.localizationDelegates;
    localizationsDelegatesList.addAll([
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ]);

    FieldBlocBuilder.defaultErrorBuilder =
        (BuildContext context,
        Object error,
        FieldBloc fieldBloc,
        ) {
      switch (error) {
        case FieldBlocValidatorsErrors.required:
          // return "required".tr();
          return "Ce champ est obligatoire" ;

        default:
          return error.toString();
      }
    };



    return OverlaySupport(
      child: MaterialApp(
          localizationsDelegates: localizationsDelegatesList,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          debugShowCheckedModeBanner: false,
          title: AppBrand.name,
          // theme: ThemeData.dark().copyWith(
            // appBarTheme:AppBarTheme(
            //   backgroundColor: Color(0xff0a0e21),
            //
            // ),
            // scaffoldBackgroundColor: Color(0xff0a0e21),
            // primaryColor: Tools.colorPrimary
          // ),
          // home: HomePage()
          theme: AppTheme.light(),
          // home: WizardForm(),
          // home: InterventionFormStep1(),
          home: SplashPage(),
          // home: FutureBuilder<bool>(
          //     future: _checkLogin(),
          //     builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
          //       switch (snapshot.connectionState) {
          //         case ConnectionState.waiting:
          //           return Center(child: const CircularProgressIndicator());
          //         default:
          //           if (snapshot.hasError) {
          //             return Text('Error: ${snapshot.error}');
          //           } else {
          //             if(snapshot.data == true){
          //               return DemandeList();
          //             }else{
          //               return LoginWidget();
          //             }
          //           }
          //       }
          //     }),
          routes: {

          },
      ),
    );

  }


  @override
  void initState() {
    super.initState();
    getDeviceToken();
    checkInternet();


    // checkForInitialMessage();
  }
  void checkInternet() async {
    List<ConnectivityResult> results = await Connectivity().checkConnectivity();

    if (results.isNotEmpty) {
      Tools.connectivityResult = results.first;  // Assign first result
    } else {
      Tools.connectivityResult = ConnectivityResult.none;  // Fallback if empty
    }
  }
}



class MyHttpOverrides extends HttpOverrides{
  @override
  HttpClient createHttpClient(SecurityContext? context){
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port)=> true;
  }
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized

  if (Firebase.apps.isEmpty) {
    await Tools.ensureFirebase();
  }

  // Handle background message here
  print('Handling background message: ${message.messageId}');
}
