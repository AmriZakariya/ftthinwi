
import 'package:flutter/material.dart';
import 'package:flutter_form_bloc/flutter_form_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telcabo/DemandeList.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/ui/brand.dart';
import 'package:telcabo/demo/demo_mode.dart';
import 'package:telcabo/ui/LoadingDialog.dart';

class LoginFormBloc extends FormBloc<String, String> {
  final loginTextFieldBloc = TextFieldBloc(
    // Demo accounts are documented in README.md (password: "demo").
    initialValue: DemoMode.enabled ? "admin" : "",
    validators: [
      FieldBlocValidators.required,
      // FieldBlocValidators.email,
    ],
  );

  final passwordTextFieldBloc = TextFieldBloc(
    initialValue: DemoMode.enabled ? "demo" : "",
    validators: [
      FieldBlocValidators.required,
    ],
  );

  final rememberMeBoolenFieldBloc = BooleanFieldBloc();

  // final stayConnectedFieldBloc = BooleanFieldBloc();

  LoginFormBloc() : super(isLoading: true) {
    addFieldBlocs(
      fieldBlocs: [
        loginTextFieldBloc,
        passwordTextFieldBloc,
        rememberMeBoolenFieldBloc,
        // stayConnectedFieldBloc,
      ],
    );
  }

  @override
  void onLoading() async {
    print("LoginWidget onLoading");

    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool('rememberMe') ?? false) {
      rememberMeBoolenFieldBloc.updateValue(true);
      loginTextFieldBloc.updateValue(prefs.getString('userEmail') ?? "");
    }

    emitLoaded();
  }

  @override
  void onSubmitting() async {
    print(loginTextFieldBloc.value);
    print(passwordTextFieldBloc.value);
    print(rememberMeBoolenFieldBloc.value);
    // print(stayConnectedFieldBloc.value);

    Map<String, dynamic> loginMap = {
      "username": loginTextFieldBloc.value,
      "password": passwordTextFieldBloc.value
    };

    try {
      var callWsLogin = await Tools.callWsLogin(loginMap);

      if (callWsLogin) {
        final prefs = await SharedPreferences.getInstance();

        await prefs.setBool('rememberMe', rememberMeBoolenFieldBloc.value);

        emitSuccess();
      } else {
        // Tell "server down" apart from "wrong password".
        final reachable = await Tools.tryConnection();
        emitFailure(
            failureResponse: reachable
                ? 'Identifiant ou mot de passe incorrect'
                : 'Serveur injoignable. Vérifiez la connexion ou activez le mode démonstration.');
      }
    } catch (e) {
      print("exception login ${e}");
      emitFailure(failureResponse: "Erreur de connexion au serveur");
      // emitFailure(failureResponse: "eeee");
    }
  }
}

class LoginForm extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginFormBloc(),
      child: Builder(
        builder: (context) {
          final loginFormBloc = context.read<LoginFormBloc>();
          final height = MediaQuery.of(context).size.height;

          return Scaffold(
            backgroundColor: AppColors.background,
            body: FormBlocListener<LoginFormBloc, String, String>(
              onSubmitting: (context, state) {
                LoadingDialog.show(context);
              },
              onSubmissionFailed: (context, state) {
                LoadingDialog.hide(context);
              },
              onSubmissionCancelled: (context, state) {
                LoadingDialog.hide(context);
              },
              onSuccess: (context, state) {
                LoadingDialog.hide(context);
                Navigator.of(context).pushReplacement(MaterialPageRoute(
                  builder: (_) => DemandeList(),
                ));
              },
              onFailure: (context, state) {
                LoadingDialog.hide(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(
                        state.failureResponse ?? "Une erreur est survenue")));
              },
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Stack(
                  children: [
                    // Brand header
                    Container(
                      height: height * 0.42,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(36),
                          bottomRight: Radius.circular(36),
                        ),
                      ),
                      child: SafeArea(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 40),
                            child: const BrandLogo(size: 76, light: true),
                          ),
                        ),
                      ),
                    ),
                    // Login card
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, height * 0.34, 20, 24),
                      child: Card(
                        elevation: 6,
                        shadowColor: Colors.black26,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                const Text(
                                  "Connexion",
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  "Accédez à vos demandes de raccordement",
                                  style: TextStyle(color: AppColors.muted),
                                ),
                                const SizedBox(height: 22),
                                TextFieldBlocBuilder(
                                  textFieldBloc:
                                      loginFormBloc.loginTextFieldBloc,
                                  keyboardType: TextInputType.text,
                                  autofillHints: const [
                                    AutofillHints.username,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Identifiant',
                                    prefixIcon:
                                        Icon(Icons.person_outline_rounded),
                                  ),
                                ),
                                TextFieldBlocBuilder(
                                  textFieldBloc:
                                      loginFormBloc.passwordTextFieldBloc,
                                  suffixButton: SuffixButton.obscureText,
                                  autofillHints: const [
                                    AutofillHints.password
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Mot de passe',
                                    prefixIcon:
                                        Icon(Icons.lock_outline_rounded),
                                  ),
                                ),
                                CheckboxFieldBlocBuilder(
                                  booleanFieldBloc:
                                      loginFormBloc.rememberMeBoolenFieldBloc,
                                  body: const Text('Se souvenir de moi'),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: () => loginFormBloc.submit(),
                                  icon: const Icon(Icons.login_rounded),
                                  label: const Text("Se connecter"),
                                ),
                                const SizedBox(height: 16),
                                const Divider(height: 1),
                                const SizedBox(height: 6),
                                _DemoModeSwitch(formBloc: loginFormBloc),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}


/// "Mode démonstration" switch: uses the built-in fake data instead of the
/// server. The choice is saved between launches.
class _DemoModeSwitch extends StatefulWidget {
  const _DemoModeSwitch({required this.formBloc});

  final LoginFormBloc formBloc;

  @override
  State<_DemoModeSwitch> createState() => _DemoModeSwitchState();
}

class _DemoModeSwitchState extends State<_DemoModeSwitch> {
  bool _busy = false;

  Future<void> _toggle(bool value) async {
    setState(() => _busy = true);
    await DemoMode.set(value);
    if (!mounted) return;
    setState(() => _busy = false);
    // Pre-fill the demo account, or clear it when going back to real data.
    widget.formBloc.loginTextFieldBloc.updateInitialValue(value ? "admin" : "");
    widget.formBloc.passwordTextFieldBloc.updateInitialValue(value ? "demo" : "");
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(value
          ? "Mode démonstration activé : données fictives, aucun serveur requis"
          : "Mode démonstration désactivé : connexion au serveur"),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(Icons.science_outlined,
          color: DemoMode.enabled ? AppColors.accent : AppColors.muted),
      title: const Text("Mode démonstration",
          style: TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        DemoMode.enabled
            ? "Données fictives · comptes admin / technicien, mot de passe demo"
            : "Désactivé : données du serveur",
        style: const TextStyle(fontSize: 12.5),
      ),
      value: DemoMode.enabled,
      onChanged: _busy ? null : _toggle,
    );
  }
}
