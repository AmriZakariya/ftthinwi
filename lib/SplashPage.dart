import 'dart:convert';
import 'package:telcabo/custome/response_get_list_users.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telcabo/DemandeList.dart';
import 'package:telcabo/LoginWidget.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/ui/brand.dart';

class SplashPage extends StatefulWidget {
  final Color backgroundColor = Colors.white;
  final TextStyle styleTextUnderTheLoader = TextStyle(
      fontSize: 18.0, fontWeight: FontWeight.bold, color: Colors.black);

  @override
  _SplashPageState createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  String versionNameString = 'V1.0.0';
  // final splashDelay = 3700;
  // Was a fixed 3.5 s; start-up work no longer blocks, a short brand
  // moment is enough.
  final splashDelay = 900;

  @override
  void initState() {
    super.initState();

    _loadWidget();
  }

  Timer? _timer;

  void _loadWidget() {
    _timer = Timer(Duration(milliseconds: splashDelay), navigationPage);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void navigationPage() {
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (BuildContext context) => HomePage()));
    // Navigator.pushReplacement(context, MaterialPageRoute(builder: (BuildContext context) => HomePageFuturBuilder()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              const BrandLogo(size: 96, light: true),
              const SizedBox(height: 40),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    strokeWidth: 2.6, color: Colors.white),
              ),
              const Spacer(flex: 4),
              FutureBuilder<String>(
                future: getVersionName(),
                builder: (context, snapshot) => Text(
                  snapshot.data ?? "",
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 12, letterSpacing: 1),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<String> getVersionName() async {
    // String appName = "", packageName  = "", version  = "", buildNumber  = "";

    PackageInfo packageInfo = await PackageInfo.fromPlatform();

    String appName = packageInfo.appName;
    String packageName = packageInfo.packageName;
    String version = packageInfo.version;
    String buildNumber = packageInfo.buildNumber;

    // return "${appName} ${packageName} ${version}  ${buildNumber}" ;
    return "Version $version ($buildNumber)";
  }
}

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Future<bool> _loggedIn = _checkLogin();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
        future: _loggedIn,
        builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data == true) return DemandeList();
          return LoginForm();
        });
  }

  Future<bool> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();

    Tools.userId = prefs.getString('userId') ?? "";
    Tools.userName = prefs.getString('userName') ?? "";
    Tools.userEmail = prefs.getString('userEmail') ?? "";
    Tools.roleId = prefs.getString('role_id') ?? "";
    // Restore the admin affectation list (previously only filled at login).
    final savedUsers = prefs.getString('userList');
    if (savedUsers != null && savedUsers.isNotEmpty) {
      try {
        Tools.userList = (jsonDecode(savedUsers) as List)
            .map((u) => User.fromJson(u))
            .toList();
      } catch (_) {}
    }

    return prefs.getBool('isOnline') ?? false;
  }
}
