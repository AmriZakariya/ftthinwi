import 'dart:async';
import 'dart:developer';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cool_alert/cool_alert.dart';
import 'package:dartx/dartx.dart';
import 'package:expand_widget/expand_widget.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_bloc/flutter_form_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:telcabo/Annulation.dart';
import 'package:telcabo/DetailIntervention.dart';
import 'package:telcabo/Intervention.dart';
import 'package:telcabo/Intervention_blockage.dart';
import 'package:telcabo/NotificationExample.dart';
import 'package:telcabo/Planification.dart';
import 'package:telcabo/Tools.dart';
import 'package:telcabo/ui/brand.dart';
import 'package:telcabo/ui/demande_card.dart';
import 'package:telcabo/custome/connectivity_check.dart';
import 'package:telcabo/custome/response_get_list_users.dart';
import 'package:telcabo/models/response_get_demandes.dart';
import 'package:telcabo/ui/DrawerWidget.dart';
import 'package:telcabo/ui/InterventionHeaderInfoWidget.dart';
import 'package:telcabo/ui/LoadingDialog.dart';
import 'package:url_launcher/url_launcher.dart';

final GlobalKey<ScaffoldState> scaffoldKey = new GlobalKey<ScaffoldState>();
final GlobalKey<_DemandeListState> demandeListKey =
    GlobalKey<_DemandeListState>();

class DemandeList extends StatefulWidget {
  DemandeList({Key? key}) : super(key: demandeListKey);

  @override
  State<DemandeList> createState() => _DemandeListState();
}

class _DemandeListState extends State<DemandeList> with WidgetsBindingObserver {
  final _scrollController = ScrollController();

  // late ResponseGetDemandesList demandesList;
  final _formKey = GlobalKey<FormBuilderState>();

  GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();
  ResponseGetDemandesList? demandesList;
  Future<void>? _initDemandesData;

  TextEditingController _searchController = TextEditingController();

  late NavigatorState navigator;

  @override
  void didChangeDependencies() {
    navigator = Navigator.of(context);
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    // WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    print("didChangeAppLifecycleState state ==> ${state}");
    // if (state == AppLifecycleState.resumed) {
    //   filterListByMap();
    // }
  }
  ConnectivityStatus? _previousState; // Track the previous state

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppColors.primaryDark,
      drawer: DrawerWidget(),
      endDrawer: EndDrawerFilterWidget(),
      onEndDrawerChanged: (isOpened) {
        if (!isOpened) {
          filterListByMap();
        }
      },
      onDrawerChanged: (isOpened) {
        if (!isOpened) {
          filterByType();
        }
      },
      body: MultiBlocProvider(
        providers: [
          BlocProvider<InterventionFormBLoc>(
            create: (BuildContext context) => InterventionFormBLoc(),
          ),
          BlocProvider<PlanificationFormBloc>(
            create: (BuildContext context) => PlanificationFormBloc(),
          ),
          BlocProvider<ConnectivityCubit>(
            create: (BuildContext context) =>
                ConnectivityCubit(),
          ),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<ConnectivityCubit, ConnectivityStatus>(
              listener: (context, state) async {
                // Skip the first state (initial state)
                if (_previousState != null && _previousState != state) {
                  if (state == ConnectivityStatus.connected) {
                    log('Showing toast: Internet Connected', name: 'ConnectivityScreen');
                    showSimpleNotification(
                      Text("Status : En ligne, synchronisation en cours"),
                      background: Colors.green,
                      duration: Duration(seconds: 5),
                      position: NotificationPosition.bottom,
                    );

                    await Tools.readFileTraitementList(); // Your custom logic
                  } else if (state == ConnectivityStatus.disconnected) {
                    log('Showing toast: No Internet Connection', name: 'ConnectivityScreen');
                    showSimpleNotification(
                      Text("Status : Hors ligne"),
                      background: Colors.red,
                      duration: Duration(seconds: 5),
                      position: NotificationPosition.bottom,
                    );
                  }
                }

                // Update the previous state
                _previousState = state;
              },
            ),
          ],
          child: Stack(
            children: [
              // Remove the top-level SingleChildScrollView and rely on ListView for performance.
              Column(
                children: <Widget>[
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 18),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.menu_rounded,
                                color: Colors.white, size: 28),
                            onPressed: () =>
                                scaffoldKey.currentState!.openDrawer(),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  AppBrand.name,
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 12.5),
                                ),
                                Text(
                                  getTitleText(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 20.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: "Résumé",
                            icon: const Icon(Icons.insights_rounded,
                                color: Colors.white),
                            onPressed: () => showDemandesDialog(context),
                          ),
                          IconButton(
                            tooltip: "Rechercher",
                            icon: const Icon(Icons.search_rounded,
                                color: Colors.white, size: 26),
                            onPressed: () =>
                                scaffoldKey.currentState?.openEndDrawer(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                        child: FutureBuilder(
                          future: _initDemandesData,
                          builder:
                              (BuildContext context, AsyncSnapshot snapshot) {
                            if (snapshot.connectionState ==
                                    ConnectionState.waiting ||
                                snapshot.connectionState ==
                                    ConnectionState.active) {
                              return LoadingWidget();
                            }

                            return RefreshIndicator(
                              key: _refreshIndicatorKey,
                              onRefresh: _refreshList,
                              child: Scrollbar(
                                controller: _scrollController,
                                child: ListView.builder(
                                  controller: _scrollController,
                                  itemCount:
                                      demandesList?.demandes?.length ?? 0,
                                  itemBuilder:
                                      (BuildContext context, int index) {
                                    final demande =
                                        demandesList?.demandes?[index];
                                    if (demande == null)
                                      return SizedBox.shrink();

                                    void select() {
                                      Tools.selectedDemande = demande;
                                      Tools.currentStep =
                                          (demande.etape ?? 1) - 1;
                                      currentStepValueNotifier.value =
                                          Tools.currentStep;
                                    }

                                    return DemandeCard(
                                      demande: demande,
                                      onView: () {
                                        select();
                                        navigator.push(MaterialPageRoute(
                                            builder: (_) =>
                                                DetailIntervention()));
                                      },
                                      onIntervention: () {
                                        select();
                                        navigator.push(MaterialPageRoute(
                                            builder: (_) => InterventionForm(
                                                isFromBlocage: false)));
                                      },
                                      onPlanifier: () {
                                        select();
                                        navigator.push(MaterialPageRoute(
                                            builder: (_) =>
                                                PlanificationForm()));
                                      },
                                      onAnnuler: () {
                                        select();
                                        navigator.push(MaterialPageRoute(
                                            builder: (_) => AnnulationForm()));
                                      },
                                      onCall: () => launch(
                                          "tel://0665501780,${demande.telMobile}"),
                                      adminSection: Tools.roleId == "1"
                                          ? AdminUserAffectation(
                                              demande: demande,
                                              currentUser: demande.userId,
                                              userList: Tools.userList,
                                            )
                                          : null,
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              BlocBuilder<ConnectivityCubit, ConnectivityStatus>(
                builder: (context, state) {
                  return buildConnectivityStatus(state, context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  late final FirebaseMessaging _messaging;
  PushNotification? _notificationInfo;

  void registerNotification() async {
    await Firebase.initializeApp();
    _messaging = FirebaseMessaging.instance;

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        print(
            'Message title: ${message.notification?.title}, body: ${message.notification?.body}, data: ${message.data}');

        final items = await Tools.getDemandes();

        setState(() {
          Tools.demandesListSaved = items;
          demandesList = items;
        });

        if (_notificationInfo != null) {
          // For displaying the notification as an overlay
          showSimpleNotification(
            Text(_notificationInfo!.title!),
            leading: NotificationBadge(totalNotifications: 100),
            subtitle: Text(_notificationInfo!.body!),
            background: Colors.cyan.shade700,
            duration: Duration(seconds: 2),
          );
        }
      });
    } else {
      print('User declined or has not accepted permission');
    }
  }

  // For handling notification when the app is in terminated state
  checkForInitialMessage() async {
    await Firebase.initializeApp();
    RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      print("*** FirebaseMessaging.instance.getInitialMessage() ***");

      PushNotification notification = PushNotification(
        title: initialMessage.notification?.title,
        body: initialMessage.notification?.body,
        dataTitle: initialMessage.data['title'],
        dataBody: initialMessage.data['body'],
      );

      // Tools.getDemandes();

      final items = await Tools.getDemandes();

      setState(() {
        Tools.demandesListSaved = items;
        demandesList = items;
      });
    }

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
      print("*** onMessageOpenedApp ***");

      PushNotification notification = PushNotification(
        title: message.notification?.title,
        body: message.notification?.body,
        dataTitle: message.data['title'],
        dataBody: message.data['body'],
      );

      // Tools.getDemandes();
      final items = await Tools.getDemandes();

      setState(() {
        Tools.demandesListSaved = items;
        demandesList = items;
      });
    });
  }

  @override
  void initState() {
    // WidgetsBinding.instance.addObserver(this);
    super.initState();
    Tools.getDemandes();

    _initDemandesData = _initList();

    registerNotification();
    checkForInitialMessage();

    Tools.readFileTraitementList();

    // Tools.signInWithGoogle();
  }

  Future<void> _initList() async {
    final items = await Tools.getListDemandeFromLocalAndINternet();
    setState(() {
      Tools.demandesListSaved = items;
      demandesList = items;
    });
  }

  Future<void> _refreshList() async {
    var items = await Tools.getListDemandeFromLocalAndINternet();
    Tools.demandesListSaved = items;

    if (Tools.currentDemandesEtatFilter.isNotEmpty) {
      items = ResponseGetDemandesList(
          demandes: Tools.demandesListSaved?.demandes?.where((element) {
        return element.etatId == Tools.currentDemandesEtatFilter;
      }).toList());
    }
    filterListByMap();

    await Tools.callWSGetEtats();
    await Tools.callWSGetFieldOptions();
  }

  Future<void> filterListByCLient(String client) async {
    final items = ResponseGetDemandesList(
        demandes: Tools.demandesListSaved?.demandes?.where((element) {
      print("check ${element.consommateur}");
      return element.consommateur
              ?.toLowerCase()
              .contains(client.toLowerCase()) ??
          false;
    }).toList());
    setState(() {
      demandesList = items;
    });
  }

  Future<void> filterListByMap() async {
    print("call function filterListByMap()");
    String filter_client = Tools.searchFilter?["client"] ?? "";
    String filter_etatDemande =
        Tools.searchFilter?["etatDemande"] ?? "";
    String filter_contactClient = Tools.searchFilter?["contactClient"] ?? "";

    final items = ResponseGetDemandesList(
        demandes: Tools.demandesListSaved?.demandes?.where((element) {
      print("check ${element.consommateur}");

      bool shouldAdd = true;

      if (Tools.currentDemandesEtatFilter.isNotEmpty) {
        shouldAdd = (Tools.currentDemandesEtatFilter == element.etatId);
      }

      if (filter_client.isNotNullOrEmpty) {
        if (element.consommateur
                ?.toLowerCase()
                .contains(filter_client.toLowerCase()) ??
            false) {
        } else {
          shouldAdd = false;
        }
      }

      if (filter_etatDemande.isNotNullOrEmpty) {
        if (element.etatName
                .toLowerCase()
                .contains(filter_etatDemande.toLowerCase()) ??
            false) {
        } else {
          shouldAdd = false;
        }
      }

      if (filter_contactClient.isNotNullOrEmpty) {
        if (element.telMobile
                ?.toLowerCase()
                .contains(filter_contactClient.toLowerCase()) ??
            false) {
        } else {
          shouldAdd = false;
        }
      }

      return shouldAdd;
    }).toList());

    setState(() {
      demandesList = items;
    });
  }

  Future<void> filterByType() async {
    final items = ResponseGetDemandesList(
        demandes: Tools.demandesListSaved?.demandes?.where((element) {
      if (Tools.currentDemandesEtatFilter.isNotEmpty) {
        return (Tools.currentDemandesEtatFilter == element.etatId);
      } else {
        return true;
      }
    }).toList());

    // setState(() {
    //   demandesList = items;
    // });

    filterListByMap();
  }

  String getTitleText() {
    // Count what is actually displayed (state filter + search), not the
    // whole cached list.
    final count = demandesList?.demandes?.length ??
        Tools.demandesListSaved?.demandes?.length ??
        0;
    if (Tools.currentDemandesEtatFilter.isNotEmpty) {
      final name = Tools.etats.firstWhere(
            (etat) => etat["etat"] == Tools.currentDemandesEtatFilter,
            orElse: () => {"title": ""},
          )["title"] ??
          "";
      return "$name ($count)";
    }
    return "Mes demandes ($count)";
  }

  /// Dashboard bottom sheet: KPIs and per-state distribution.
  void showDemandesDialog(BuildContext context) {
    final all = Tools.demandesListSaved?.demandes ?? [];
    int count(List<String> ids) =>
        all.where((d) => ids.contains(d.etatId)).length;
    final kpis = [
      ("Total", all.length, AppColors.primary, Icons.inbox_rounded),
      ("Planifiées", count([Tools.PLANIFIEE]), Tools.getColorByEtatId(Tools.PLANIFIEE), Icons.event_rounded),
      ("Terminées", count([Tools.FIN_INSTALLATION, Tools.ATTENTE_ACTIVATION]), Tools.getColorByEtatId(Tools.FIN_INSTALLATION), Icons.task_alt_rounded),
      ("Bloquées", count([Tools.BLOCAGE_INSTALLATION, Tools.INTERVENTION_BLOQUEE]), Tools.getColorByEtatId(Tools.BLOCAGE_INSTALLATION), Icons.block_rounded),
    ];
    final maxCount = Tools.etats
        .map((e) => count([e["etat"]!]))
        .fold<int>(1, (m, c) => c > m ? c : m);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 16),
            const Text("Tableau de bord",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text)),
            const SizedBox(height: 4),
            Text("Situation de ${Tools.userName}",
                style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                for (final k in kpis)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(k.$4, color: k.$3),
                        Text("${k.$2}",
                            style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text)),
                        Text(k.$1,
                            style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const Text("Répartition par état",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  for (final e in Tools.etats)
                    _buildInfoRow(
                      title: e["title"]!,
                      value: count([e["etat"]!]),
                      max: maxCount,
                      color: Tools.getColorByEtatId(e["etat"]),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required String title,
    required int value,
    required int max,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.text)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: value / max,
                minHeight: 10,
                color: color,
                backgroundColor: color.withValues(alpha: 0.10),
              ),
            ),
          ),
          SizedBox(
            width: 32,
            child: Text("$value",
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.text)),
          ),
        ],
      ),
    );
  }
}

class AdminUserAffectation extends StatefulWidget {
  final Demande demande;
  final String currentUser;
  final List<User> userList;

  const AdminUserAffectation({
    Key? key,
    required this.demande,
    required this.currentUser,
    required this.userList,
  }) : super(key: key);

  @override
  _AdminUserAffectationState createState() => _AdminUserAffectationState();
}

class _AdminUserAffectationState extends State<AdminUserAffectation> {
  String? _selectedUser;

  @override
  void initState() {
    super.initState();
    _selectedUser = widget.demande.userId?.isNotEmpty == true
        ? widget.demande.userId
        : widget.currentUser;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Technicien affecté",
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            // The value must be one of the items, otherwise Flutter asserts
            // (unassigned demande, or user list not loaded).
            value: widget.userList.any((u) => u.id == _selectedUser)
                ? _selectedUser
                : null,
            hint: const Text("Non affectée"),
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(Icons.engineering_outlined),
            ),
            onChanged: (String? newValue) async {
              if (newValue == null) return;
              final previousUser = _selectedUser;
              final previousDemandeUser = widget.demande.userId;
              setState(() {
                _selectedUser = newValue;
                widget.demande.userId = newValue;
              });

              // Call the API when the user is changed
              bool isSuccess =
                  await Tools.callAffectUserAPI(newValue, widget.demande.id);
              if (!mounted) return;
              if (!isSuccess) {
                // Roll back the optimistic update.
                setState(() {
                  _selectedUser = previousUser;
                  widget.demande.userId = previousDemandeUser;
                });
              }

              // Display a snackbar based on the result
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isSuccess
                      ? "Demande affectée avec succès"
                      : "Échec de l'affectation"),
                  backgroundColor: isSuccess ? Colors.green : Colors.red,
                ),
              );
            },
            items: widget.userList.map<DropdownMenuItem<String>>((User user) {
              return DropdownMenuItem<String>(
                value: user.id,
                child: Text(user.name ?? "Utilisateur inconnu"),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class DemandeBottomActionButton extends StatelessWidget {
  const DemandeBottomActionButton({
    Key? key,
    required this.text,
    required this.icon,
    required this.onPressed,
    required this.backgroundColor,
  }) : super(key: key);

  final String text;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(text),
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ElevatedButton(
          child: Center(child: Icon(icon, size: 20)),
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            fixedSize: const Size(10, 10),
            shape: const CircleBorder(),
          ),
        ),
        Text(text)
      ],
    );
  }
}

class EndDrawerFilterWidget extends StatelessWidget {
  const EndDrawerFilterWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Container(
          decoration: BoxDecoration(
              // image: DecorationImage(
              //   image: AssetImage("assets/bg_home.jpeg"),
              //   fit: BoxFit.cover,
              // ),
              color: AppColors.background),
          child: SingleChildScrollView(
            child: Column(
              children: [
                // Text("Filter"),
                SearchFieldFormWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SearchFIeldsFormBloc extends FormBloc<String, String> {
  final client = TextFieldBloc(
      name: "client", initialValue: Tools.searchFilter?["client"] ?? "");

  // final offre = TextFieldBloc(
  //     name: "offre", initialValue: Tools.searchFilter?["offre"] ?? "");
  final etatDemande = TextFieldBloc(
      name: "etatDemande",
      initialValue: Tools.searchFilter?["etatDemande"] ?? "");
  final contactClient = TextFieldBloc(
      name: "contactClient",
      initialValue: Tools.searchFilter?["contactClient"] ?? "");

  SearchFIeldsFormBloc() : super() {
    addFieldBlocs(fieldBlocs: [
      client,
      etatDemande,
      contactClient,
    ]);
  }

  @override
  void onSubmitting() async {
    print("onSubmitting async");

    try {
      Map<String, dynamic> jsonResult = state.toJson();
      print("jsonResult ==> ${jsonResult}");
      Tools.searchFilter = jsonResult;
      emitSuccess(canSubmitAgain: true);
    } catch (e) {
      emitFailure();
    }
  }
}

class SearchFieldFormWidget extends StatelessWidget {
  const SearchFieldFormWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: AppTheme.inputDecoration,
      ),
      child: BlocProvider(
        create: (context) => SearchFIeldsFormBloc(),
        child: Builder(
          builder: (context) {
            final formBloc = BlocProvider.of<SearchFIeldsFormBloc>(context);

            return FormBlocListener<SearchFIeldsFormBloc, String, String>(
              onSubmitting: (context, state) {
                print(" SearchFieldFormWidget onSubmitting");

                LoadingDialog.show(context);
              },
              onSuccess: (context, state) {
                print(" SearchFieldFormWidget onSuccess");

                LoadingDialog.hide(context);

                // Navigator.of(context).pushReplacement(
                //     MaterialPageRoute(builder: (_) => const SuccessScreen()));

                Navigator.of(context).pop();

                // filterListByCLient(_searchController.value.text);
              },
              onFailure: (context, state) {
                print(" SearchFieldFormWidget onFailure");

                LoadingDialog.hide(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.failureResponse ?? "Une erreur est survenue")));
              },
              onSubmissionFailed: (context, state) {
                print(" SearchFieldFormWidget onSubmissionFailed " +
                    state.toString());

                LoadingDialog.hide(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("onSubmissionFailed")));
              },
              child: ScrollableFormBlocManager(
                formBloc: formBloc,
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text("Rechercher",
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text)),
                      const SizedBox(height: 4),
                      const Text("Filtrer les demandes par critère",
                          style: TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 20),
                      TextFieldBlocBuilder(
                        textFieldBloc: formBloc.client,
                        decoration: const InputDecoration(
                          labelText: 'Client',
                          prefixIcon: Icon(Icons.person_search_outlined),
                        ),
                      ),
                      TextFieldBlocBuilder(
                        textFieldBloc: formBloc.etatDemande,
                        decoration: const InputDecoration(
                          labelText: 'État de la demande',
                          prefixIcon: Icon(Icons.label_outline_rounded),
                        ),
                      ),
                      TextFieldBlocBuilder(
                        textFieldBloc: formBloc.contactClient,
                        decoration: const InputDecoration(
                          labelText: 'Téléphone client',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.search_rounded),
                        onPressed: () => formBloc.submit(),
                        label: const Text('Rechercher'),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          formBloc.client.updateValue("");
                          formBloc.etatDemande.updateValue("");
                          formBloc.contactClient.updateValue("");
                          formBloc.submit();
                        },
                        label: const Text('Effacer les critères'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized
  await Firebase.initializeApp();

  // Handle background message here
  print('Handling background message: ${message.messageId}');
}
