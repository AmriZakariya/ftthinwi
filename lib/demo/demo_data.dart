import 'package:intl/intl.dart';

/// Fake reference data and demandes used by demo mode.
///
/// All people, phone numbers, IDs and serial numbers below are fictional.
/// Dates are generated relative to "now" so the demo always looks current.
class DemoData {
  static final DateFormat _fmt = DateFormat('yyyy-MM-dd HH:mm:ss');

  static String date(DateTime d) => _fmt.format(d);

  static String daysFromNow(int days, {int hour = 10, int minute = 0}) {
    final now = DateTime.now();
    return date(DateTime(now.year, now.month, now.day + days, hour, minute));
  }

  // ---------------------------------------------------------------------------
  // Users / login
  // ---------------------------------------------------------------------------

  /// Demo accounts. Password for every account: "demo".
  static const List<Map<String, String>> users = [
    {"id": "1", "name": "Superviseur Démo", "email": "admin", "role": "1"},
    {"id": "2", "name": "Karim Alaoui", "email": "technicien", "role": "2"},
    {"id": "3", "name": "Sara Idrissi", "email": "technicien2", "role": "2"},
    {"id": "4", "name": "Omar Tazi", "email": "technicien3", "role": "2"},
  ];

  static const String password = "demo";

  // ---------------------------------------------------------------------------
  // Etats (ids must match the constants in Tools)
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> etats() => {
        "etat": [
          {"id": 1, "name": "Demandes en cours"},
          {"id": 2, "name": "Annulation client"},
          {
            "id": 3,
            "name": "Attente retour client",
            "sousEtat": [
              {"id": 31, "name": "Client en déplacement"},
              {"id": 32, "name": "Client demande un report"},
            ]
          },
          {
            "id": 4,
            "name": "Client injoignable",
            "sousEtat": [
              {"id": 41, "name": "Ne répond pas"},
              {"id": 42, "name": "Téléphone éteint"},
              {"id": 43, "name": "Messagerie pleine"},
            ]
          },
          {"id": 5, "name": "Contact erroné"},
          {"id": 6, "name": "Doublon"},
          {
            "id": 7,
            "name": "Attente activation",
            "sousEtat": [
              {"id": 71, "name": "En attente provisioning"},
            ]
          },
          {"id": 8, "name": "Fin installation"},
          {
            "id": 9,
            "name": "Intervention bloquée",
            "sousEtat": [
              {"id": 91, "name": "Accès immeuble refusé"},
              {"id": 92, "name": "Travaux en cours chez le client"},
            ]
          },
          {"id": 10, "name": "Installation en cours"},
          {"id": 11, "name": "Planifiée"},
          {"id": 12, "name": "Blocage installation"},
        ]
      };

  static String etatName(String id) {
    for (final e in etats()["etat"] as List) {
      if (e["id"].toString() == id) return e["name"] as String;
    }
    return "";
  }

  // ---------------------------------------------------------------------------
  // Dropdown options (traitements/getFieldsOptions)
  // ---------------------------------------------------------------------------

  static List<Map<String, dynamic>> fieldOptions() => [
        {
          "key": "offre",
          "label": "Offre",
          "options": [
            {"id": 1, "name": "Fibre 100 Méga"},
            {"id": 2, "name": "Fibre 200 Méga"},
            {"id": 3, "name": "Fibre 500 Méga"},
            {"id": 4, "name": "Fibre 1 Giga"},
          ]
        },
        {
          "key": "article",
          "label": "Article (routeur)",
          "options": [
            {"id": 1, "name": "Routeur ZTE F6600"},
            {"id": 2, "name": "Routeur Huawei HG8145X6"},
            {"id": 3, "name": "Routeur Nokia G-2425G-A"},
            {"id": 4, "name": "ONT Huawei EG8145V5"},
          ]
        },
        {
          "key": "boite_type",
          "label": "Type de boîte",
          "options": [
            {"id": 1, "name": "FAT"},
            {"id": 2, "name": "Boîtier BB"},
            {"id": 3, "name": "Slimbox"},
            {"id": 4, "name": "PBO façade"},
          ]
        },
        {
          "key": "position",
          "label": "Position",
          "options": [
            {"id": 1, "name": "Façade"},
            {"id": 2, "name": "Chambre"},
            {"id": 3, "name": "Poteau"},
            {"id": 4, "name": "Gaine technique"},
          ]
        },
        {
          "key": "etat_provisioning",
          "label": "État provisioning",
          "options": [
            {
              "id": 1,
              "name": "Provisionné",
              "couleur": {"couleur": "#20c997"}
            },
            {
              "id": 2,
              "name": "En attente",
              "couleur": {"couleur": "#f4c22b"}
            },
            {
              "id": 3,
              "name": "Échec provisioning",
              "couleur": {"couleur": "#dc3545"}
            },
          ]
        },
        {
          "key": "plaque",
          "label": "Plaque",
          "options": [
            {"id": 1, "name": "Casa-Maârif-P01"},
            {"id": 2, "name": "Casa-Gauthier-P02"},
            {"id": 3, "name": "Casa-Sidi Maârouf-P03"},
            {"id": 4, "name": "Rabat-Agdal-P01"},
            {"id": 5, "name": "Rabat-Hay Riad-P02"},
          ]
        },
        {
          "key": "substatut",
          "label": "Motif de blocage",
          "options": [
            {"id": 1, "name": "Absence de génie civil"},
            {"id": 2, "name": "Gaine bouchée"},
            {"id": 3, "name": "Refus syndic / voisin"},
            {"id": 4, "name": "FAT saturée"},
            {"id": 5, "name": "Câble endommagé"},
            {"id": 6, "name": "Distance hors norme"},
          ]
        },
      ];

  static String optionName(String key, String id) {
    for (final g in fieldOptions()) {
      if (g["key"] == key) {
        for (final o in g["options"] as List) {
          if (o["id"].toString() == id) return o["name"] as String;
        }
      }
    }
    return "";
  }

  // ---------------------------------------------------------------------------
  // Photos (bundled under assets/demo/photos/<field>.jpg)
  // ---------------------------------------------------------------------------

  static const List<String> interventionPhotos = [
    "p_routeur_allume",
    "p_test_signal_via_pm",
    "p_prise_avant",
    "p_prise_apres",
    "p_passage_cable_avant",
    "p_passage_cable_apres",
    "p_cassette_recto",
    "p_cassette_verso",
    "p_speed_test",
    "p_dos_routeur_cin",
    "p_nap_fat_bb_ouvert",
    "p_nap_fat_bb_ferme",
    "p_slimbox_ouvert",
    "p_slimbox_ferme",
  ];

  static const List<String> blockagePhotos = [
    "p_trace_avant_1",
    "p_trace_avant_2",
    "p_trace_avant_3",
    "p_trace_avant_4",
    "p_trace_apres_1",
    "p_trace_apres_2",
    "p_trace_apres_3",
    "p_trace_apres_4",
    "p_position_plan_1",
    "p_position_plan_2",
  ];

  static String photoFile(String field) => "$field.jpg";

  static Map<String, String> _photos(List<String> fields) =>
      {for (final f in fields) f: photoFile(f)};

  // ---------------------------------------------------------------------------
  // Demandes
  // ---------------------------------------------------------------------------

  static const List<String> _keys = [
    "id", "user_id", "numero", "parent", "numero_ligne", "plaque_id",
    "groupe_affectation", "id_commande", "consommateur", "tel_mobile",
    "created_source", "adresse_complement1", "ftth_sn", "sn_routeur",
    "adresse_mac", "ref_routeur", "description", "num_identification",
    "fournisseur", "date_resolution", "etat_id", "sub_statut_id", "date_rdv",
    "longitude", "latitude", "offre_id", "article_id", "cable_fibre",
    "boite_type_id", "num_fat", "num_splitter", "num_slimbox", "position_id",
    "speed_upload", "speed_download", "etat_provisioning_id", "commentaire",
    "cable", "boitier", "tube", "gc_trad", "gc_existe", "gc", "b_pr", "pa",
    "fixation", "signature", "archive_id", "created", "etat_name",
    "plaque_name",
    ...interventionPhotos,
    ...blockagePhotos,
  ];

  static int _seq = 0;

  static Map<String, dynamic> _demande({
    required String etat,
    required String client,
    required String phone,
    required String address,
    required int plaque,
    String userId = "2",
    int createdDaysAgo = 3,
    Map<String, dynamic> extra = const {},
    List<String> comments = const [],
  }) {
    _seq++;
    final id = (1000 + _seq).toString();
    final city = plaque >= 4 ? "Rabat" : "Casablanca";
    final lat = plaque >= 4 ? 34.0 + _seq * 0.0021 : 33.57 + _seq * 0.0017;
    final lng = plaque >= 4 ? -6.84 - _seq * 0.0013 : -7.62 - _seq * 0.0011;

    final m = <String, dynamic>{for (final k in _keys) k: ""};
    m.addAll({
      "id": id,
      "user_id": userId,
      "numero": "CMD-2026-${(4300 + _seq).toString().padLeft(5, '0')}",
      "parent": "CASE-${780000 + _seq * 37}",
      "numero_ligne": "05${city == "Rabat" ? "37" : "22"}00${(1000 + _seq).toString()}",
      "plaque_id": plaque.toString(),
      "plaque_name": optionName("plaque", plaque.toString()),
      "groupe_affectation": city == "Rabat" ? "Équipe Rabat" : "Équipe Casa Ouest",
      "id_commande": "RAC-${560000 + _seq * 113}",
      "consommateur": client,
      "tel_mobile": phone,
      "created_source": _seq.isEven ? "CRM" : "Boutique",
      "adresse_complement1": "$address, $city",
      "description": "Raccordement FTTH résidentiel",
      "fournisseur": "Opérateur FTTH",
      "num_identification": "DEMO${(10000 + _seq * 7)}",
      "etat_id": etat,
      "etat_name": etatName(etat),
      "offre_id": ((_seq % 4) + 1).toString(),
      "latitude": lat.toStringAsFixed(6),
      "longitude": lng.toStringAsFixed(6),
      "created": daysFromNow(-createdDaysAgo, hour: 9, minute: 15),
    });
    m.addAll(extra);
    m["commentaires"] = <Map<String, dynamic>>[
      for (var i = 0; i < comments.length; i++)
        {
          "id": "${id}0$i",
          "user_id": userId.isEmpty ? "1" : userId,
          "demande_id": id,
          "commentaire": comments[i],
          "created": daysFromNow(-createdDaysAgo + i, hour: 11 + i, minute: 5),
        }
    ];
    return m;
  }

  static Map<String, dynamic> _installed({bool withProvisioning = true}) => {
        ..._photos(interventionPhotos),
        "signature": photoFile("signature"),
        "article_id": "1",
        "boite_type_id": "1",
        "position_id": "1",
        "cable_fibre": "45",
        "num_fat": "FAT-12",
        "num_splitter": "3",
        "num_slimbox": "SB-0042",
        "speed_upload": "198",
        "speed_download": "487",
        "ftth_sn": "ZTEGDEMO${_seq + 100}",
        "sn_routeur": "ZTE-DEMO-${_seq + 5000}",
        "adresse_mac": "02:00:5E:10:${(_seq + 16).toRadixString(16).padLeft(2, '0').toUpperCase()}:01",
        "ref_routeur": "F6600",
        if (withProvisioning) "etat_provisioning_id": "1",
      };

  /// Builds the full demo dataset (26 demandes covering every state).
  static List<Map<String, dynamic>> demandes() {
    _seq = 0;
    return [
      // --- 1. Demandes en cours ------------------------------------------
      _demande(
        etat: "1",
        client: "Youssef Benali",
        phone: "0600000101",
        address: "12 Rue Ibnou Mounir, Maârif",
        plaque: 1,
        createdDaysAgo: 1,
      ),
      _demande(
        etat: "1",
        client: "Fatima-Zahra El Mansouri Bennani",
        phone: "0600000102",
        address:
            "Résidence Les Jardins d'Anfa, Immeuble C, 4ème étage, Appartement 17, Angle Bd d'Anfa et Rue Ahmed Charci",
        plaque: 2,
        createdDaysAgo: 2,
        extra: {
          "description":
              "Client VIP — préférer un passage le matin. Accès parking sous-sol, badge à récupérer auprès du gardien.",
        },
      ),
      _demande(
        etat: "1",
        client: "Mehdi Chraibi",
        phone: "0600000103",
        address: "45 Avenue Mehdi Ben Barka, Hay Riad",
        plaque: 5,
        userId: "3",
        createdDaysAgo: 0,
      ),
      // Minimal / incomplete record: tests empty fields, no GPS, no offre.
      _demande(
        etat: "1",
        client: "Client sans informations",
        phone: "",
        address: "Adresse à confirmer",
        plaque: 3,
        userId: "",
        createdDaysAgo: 0,
        extra: {"latitude": "", "longitude": "", "offre_id": "", "description": ""},
      ),

      // --- 11. Planifiée -------------------------------------------------
      _demande(
        etat: "11",
        client: "Nadia Berrada",
        phone: "0600000111",
        address: "8 Rue Jean Jaurès, Gauthier",
        plaque: 2,
        extra: {"date_rdv": daysFromNow(0, hour: 14, minute: 30)},
        comments: ["RDV confirmé par téléphone pour cet après-midi."],
      ),
      _demande(
        etat: "11",
        client: "Hamza Lahlou",
        phone: "0600000112",
        address: "Lotissement Al Manar, Villa 22, Sidi Maârouf",
        plaque: 3,
        extra: {"date_rdv": daysFromNow(1, hour: 9)},
      ),
      _demande(
        etat: "11",
        client: "Salma Kettani",
        phone: "0600000113",
        address: "3 Rue Oued Fès, Agdal",
        plaque: 4,
        userId: "3",
        createdDaysAgo: 6,
        extra: {"date_rdv": daysFromNow(-1, hour: 16)},
        comments: ["RDV manqué : technicien retenu sur une autre intervention."],
      ),

      // --- 10. Installation en cours (partial photos) --------------------
      _demande(
        etat: "10",
        client: "Rachid Ouazzani",
        phone: "0600000121",
        address: "27 Bd Ghandi, Maârif",
        plaque: 1,
        extra: {
          "p_routeur_allume": photoFile("p_routeur_allume"),
          "p_prise_avant": photoFile("p_prise_avant"),
          "p_passage_cable_avant": photoFile("p_passage_cable_avant"),
          "article_id": "2",
          "boite_type_id": "1",
          "position_id": "2",
          "num_fat": "FAT-07",
          "num_splitter": "2",
          "date_rdv": daysFromNow(0, hour: 9),
        },
        comments: ["Câble tiré jusqu'au palier, reste raccordement PTO."],
      ),
      _demande(
        etat: "10",
        client: "Imane Saidi",
        phone: "0600000122",
        address: "Résidence Ryad Al Andalous, Hay Riad",
        plaque: 5,
        userId: "4",
        extra: {
          "p_nap_fat_bb_ouvert": photoFile("p_nap_fat_bb_ouvert"),
          "article_id": "3",
          "date_rdv": daysFromNow(0, hour: 11),
        },
      ),

      // --- 7. Attente activation -----------------------------------------
      _demande(
        etat: "7",
        client: "Anas Bennis",
        phone: "0600000131",
        address: "16 Rue Abou Kacem Zayani, Racine",
        plaque: 1,
        createdDaysAgo: 4,
        extra: {
          ..._installed(withProvisioning: false),
          "etat_provisioning_id": "2",
          "sub_statut_id": "71",
          "date_resolution": daysFromNow(-1, hour: 17),
        },
        comments: ["Installation terminée, en attente d'activation côté réseau."],
      ),
      _demande(
        etat: "7",
        client: "Leila Amrani",
        phone: "0600000132",
        address: "5 Avenue Fal Ould Oumeir, Agdal",
        plaque: 4,
        userId: "3",
        createdDaysAgo: 5,
        extra: {
          ..._installed(withProvisioning: false),
          "etat_provisioning_id": "3",
          "date_resolution": daysFromNow(-2, hour: 15),
        },
        comments: [
          "Échec du provisioning, ticket ouvert auprès du NOC.",
          "NOC : relance prévue demain matin.",
        ],
      ),

      // --- 8. Fin installation (complete, with signature) -----------------
      _demande(
        etat: "8",
        client: "Mohamed Fassi Fihri",
        phone: "0600000141",
        address: "Villa 9, Rue des Roses, Californie",
        plaque: 3,
        createdDaysAgo: 8,
        extra: {
          ..._installed(),
          "date_resolution": daysFromNow(-3, hour: 12),
          "commentaire": "Installation conforme, client satisfait.",
        },
        comments: ["Installation terminée et validée par le client."],
      ),
      _demande(
        etat: "8",
        client: "Khadija Naciri",
        phone: "0600000142",
        address: "22 Rue Patrice Lumumba, Hassan",
        plaque: 4,
        userId: "3",
        createdDaysAgo: 10,
        extra: {
          ..._installed(),
          "offre_id": "4",
          "speed_download": "934",
          "speed_upload": "412",
          "date_resolution": daysFromNow(-5, hour: 10),
        },
      ),
      _demande(
        etat: "8",
        client: "Yassine Tahiri",
        phone: "0600000143",
        address: "Immeuble 4, Hay Mohammadi",
        plaque: 2,
        userId: "4",
        createdDaysAgo: 12,
        extra: {
          ..._installed(),
          "date_resolution": daysFromNow(-7, hour: 16),
        },
      ),

      // --- 12. Blocage installation --------------------------------------
      _demande(
        etat: "12",
        client: "Abdelilah Skalli",
        phone: "0600000151",
        address: "Derb Sultan, Rue 14, N° 33",
        plaque: 2,
        createdDaysAgo: 4,
        extra: {
          ..._photos(blockagePhotos),
          "sub_statut_id": "2",
          "cable": "48",
          "boitier": "24",
          "tube": "6",
          "gc_trad": "non",
          "gc_existe": "oui",
          "gc": "non",
          "b_pr": "oui",
          "pa": "non",
          "fixation": "oui",
          "num_fat": "FAT-19",
          "num_slimbox": "SB-0107",
        },
        comments: ["Gaine bouchée entre la chambre et la façade, débouchage requis."],
      ),
      _demande(
        etat: "12",
        client: "Hajar Mernissi",
        phone: "0600000152",
        address: "Lotissement Nakhil, Villa 3, Souissi",
        plaque: 4,
        userId: "3",
        createdDaysAgo: 3,
        extra: {
          "p_trace_avant_1": photoFile("p_trace_avant_1"),
          "p_position_plan_1": photoFile("p_position_plan_1"),
          "sub_statut_id": "1",
          "gc": "oui",
          "gc_existe": "non",
        },
        comments: ["Pas de génie civil jusqu'à la villa, devis travaux demandé."],
      ),

      // --- 9. Intervention bloquée ---------------------------------------
      _demande(
        etat: "9",
        client: "Soufiane Belkadi",
        phone: "0600000161",
        address: "Résidence Al Boustane, Bloc B, Ain Sebaâ",
        plaque: 3,
        extra: {"sub_statut_id": "91"},
        comments: ["Syndic absent, accès local technique impossible."],
      ),
      _demande(
        etat: "9",
        client: "Zineb Cherkaoui",
        phone: "0600000162",
        address: "11 Rue Tanger, Océan",
        plaque: 4,
        userId: "4",
        extra: {"sub_statut_id": "92"},
      ),

      // --- 3. Attente retour client --------------------------------------
      _demande(
        etat: "3",
        client: "Adil Mouline",
        phone: "0600000171",
        address: "Bd Abdelmoumen, Immeuble 120, Appt 8",
        plaque: 1,
        extra: {"sub_statut_id": "31"},
        comments: ["Client en déplacement jusqu'à la semaine prochaine."],
      ),
      _demande(
        etat: "3",
        client: "Meryem Sqalli",
        phone: "0600000172",
        address: "Rue Ibn Sina, Agdal",
        plaque: 4,
        userId: "3",
        extra: {"sub_statut_id": "32"},
      ),

      // --- 4. Client injoignable (comment history) -----------------------
      _demande(
        etat: "4",
        client: "Tarik Benjelloun",
        phone: "0600000181",
        address: "Hay Al Fath, Rue 7, N° 54",
        plaque: 5,
        createdDaysAgo: 5,
        extra: {"sub_statut_id": "41"},
        comments: [
          "1er appel : pas de réponse.",
          "2ème appel : pas de réponse, SMS envoyé.",
          "3ème appel : toujours injoignable, escalade superviseur.",
        ],
      ),
      _demande(
        etat: "4",
        client: "Houda Filali",
        phone: "0600000182",
        address: "Rue Moulay Youssef, Centre-ville",
        plaque: 2,
        userId: "4",
        extra: {"sub_statut_id": "42"},
      ),

      // --- 5. Contact erroné ---------------------------------------------
      _demande(
        etat: "5",
        client: "Ilyas Guessous",
        phone: "0600000191",
        address: "Bd Bir Anzarane, Maârif",
        plaque: 1,
        comments: ["Numéro attribué à une autre personne."],
      ),

      // --- 6. Doublon ----------------------------------------------------
      _demande(
        etat: "6",
        client: "Youssef Benali",
        phone: "0600000101",
        address: "12 Rue Ibnou Mounir, Maârif",
        plaque: 1,
        userId: "",
        comments: ["Doublon de la commande CMD-2026-04301."],
      ),

      // --- 2. Annulation client ------------------------------------------
      _demande(
        etat: "2",
        client: "Ghita Lamrani",
        phone: "0600000201",
        address: "Résidence Yasmine, Bourgogne",
        plaque: 2,
        createdDaysAgo: 9,
        comments: ["Client a renoncé à l'abonnement (déménagement)."],
      ),
      _demande(
        etat: "2",
        client: "Reda Hajji",
        phone: "0600000202",
        address: "Avenue Annakhil, Hay Riad",
        plaque: 5,
        userId: "3",
        createdDaysAgo: 11,
        comments: ["Annulation demandée via le service client."],
      ),
    ];
  }
}
