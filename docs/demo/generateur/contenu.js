// Contenu du guide de démonstration (français).
// Utilisé par generer.js pour produire le .docx et le .pdf.

module.exports = {
  titre: "Raccordement App",
  sousTitre: "Guide de démonstration",
  accroche: "Application mobile de gestion des raccordements fibre (FTTH) pour les équipes terrain",
  version: "Version 1.0.6 · Décembre 2026",

  sections: [
    {
      titre: "1. Présentation",
      paragraphes: [
        "Raccordement App est une application mobile Android et iOS destinée aux techniciens et superviseurs chargés de l'installation de la fibre optique chez les particuliers. Elle centralise toutes les demandes de raccordement, guide le technicien pas à pas lors de l'intervention et transmet en temps réel le compte rendu (photos, mesures, signature du client) au système central.",
      ],
      puces: [
        "Une liste de demandes claire, colorée par état, avec recherche et filtres.",
        "Un rapport d'intervention guidé : équipement, réseau, géolocalisation, photos obligatoires, signature du client.",
        "La planification des rendez-vous, l'annulation et le signalement des blocages en quelques gestes.",
        "Un tableau de bord et l'affectation des demandes pour les superviseurs.",
        "Un fonctionnement hors ligne : les saisies sont conservées et synchronisées dès le retour du réseau.",
      ],
    },
    {
      titre: "2. Profils utilisateurs",
      tableau: {
        entetes: ["Profil", "Rôle", "Fonctionnalités principales"],
        lignes: [
          ["Technicien", "Réalise les interventions chez le client", "Voit uniquement ses demandes · rapport d'intervention · planification · annulation · blocage · appel client"],
          ["Superviseur", "Pilote l'activité de l'équipe", "Voit toutes les demandes · tableau de bord · affectation des demandes aux techniciens · mêmes actions que le technicien"],
        ],
        largeurs: [20, 30, 50],
      },
    },
    {
      titre: "3. Préparer la démonstration",
      paragraphes: [
        "L'application dispose d'un mode démonstration autonome : elle fonctionne sans serveur ni connexion internet, avec un jeu de 26 demandes fictives couvrant tous les cas métier. Les actions réalisées pendant la démonstration (planification, annulation, intervention, affectation) modifient réellement les demandes jusqu'au redémarrage de l'application.",
      ],
      tableau: {
        entetes: ["Identifiant", "Mot de passe", "Profil", "Demandes visibles"],
        lignes: [
          ["admin", "demo", "Superviseur", "Toutes (26)"],
          ["technicien", "demo", "Technicien (Karim Alaoui)", "13"],
          ["technicien2", "demo", "Technicien (Sara Idrissi)", "7"],
          ["technicien3", "demo", "Technicien (Omar Tazi)", "4"],
        ],
        largeurs: [22, 18, 35, 25],
      },
      note: "Toutes les personnes, adresses, numéros de téléphone et références présentés dans ce document sont fictifs.",
    },
    {
      titre: "4. Fonctionnalités en images",
      sousSections: [
        {
          titre: "4.1 Démarrage et connexion",
          paragraphes: [
            "Au lancement, l'écran d'accueil affiche l'identité de l'application et sa version. L'utilisateur se connecte avec son identifiant et son mot de passe ; l'option « Se souvenir de moi » pré-remplit l'identifiant à la prochaine ouverture. En cas d'erreur, un message clair s'affiche.",
          ],
          captures: [
            ["01_ecran_demarrage", "Écran de démarrage"],
            ["02_connexion", "Connexion"],
            ["03_connexion_erreur", "Identifiants incorrects"],
          ],
        },
        {
          titre: "4.2 Liste des demandes",
          paragraphes: [
            "La page d'accueil présente les demandes sous forme de cartes. Chaque carte affiche l'état (pastille colorée), le client, la référence, l'adresse, l'offre souscrite et, si un rendez-vous est fixé, sa date. Un rendez-vous dépassé est signalé en rouge « en retard ». Les boutons « Voir » et « Intervention » donnent un accès direct aux actions principales ; la flèche déplie le détail de la demande.",
          ],
          captures: [
            ["04_liste_demandes", "Liste des demandes"],
            ["05_carte_detaillee", "Carte dépliée : détail et actions"],
            ["45_liste_planifiees", "Rendez-vous fixés et retards"],
          ],
        },
        {
          titre: "4.3 Affectation des demandes (superviseur)",
          paragraphes: [
            "Le superviseur réaffecte une demande à un autre technicien directement depuis la carte. La demande apparaît immédiatement dans la liste du technicien choisi. En cas d'échec de l'envoi, l'affectation précédente est rétablie.",
          ],
          captures: [["06_affectation_technicien", "Choix du technicien"]],
        },
        {
          titre: "4.4 Menu et filtres par état",
          paragraphes: [
            "Le menu latéral rappelle l'utilisateur connecté et son profil, et liste les 12 états du cycle de vie avec le nombre de demandes dans chacun. Un appui sur un état filtre la liste.",
          ],
          captures: [
            ["07_menu_etats", "Menu : compteurs par état"],
            ["11_filtre_par_etat", "Liste filtrée « Fin installation »"],
          ],
        },
        {
          titre: "4.5 Tableau de bord",
          paragraphes: [
            "Le tableau de bord donne une vue d'ensemble de l'activité : nombre total de demandes, rendez-vous planifiés, installations terminées et demandes bloquées, ainsi que la répartition détaillée par état.",
          ],
          captures: [["08_tableau_de_bord", "Tableau de bord"]],
        },
        {
          titre: "4.6 Recherche",
          paragraphes: [
            "La recherche filtre les demandes par nom du client, état ou numéro de téléphone. Le titre de la liste indique le nombre de résultats. Dans l'exemple, la recherche fait aussi ressortir un doublon de la même demande.",
          ],
          captures: [
            ["09_recherche", "Critères de recherche"],
            ["10_resultat_recherche", "Résultats"],
          ],
        },
        {
          titre: "4.7 Fiche détaillée d'une demande",
          paragraphes: [
            "La fiche « Voir » regroupe toutes les informations en sections dépliables : coordonnées du client (avec appel direct), informations de la commande et de l'équipement installé, photos et commentaires.",
          ],
          captures: [
            ["12_detail", "Fiche détaillée"],
            ["13_detail_client", "Coordonnées du client"],
            ["14_detail_commande", "Commande et équipement"],
          ],
        },
        {
          titre: "4.8 Photos et historique",
          paragraphes: [
            "Les photos prises lors de l'installation se consultent sous forme de galerie, avec affichage plein écran et zoom. L'historique des commentaires présente chronologiquement chaque échange (ici, trois tentatives d'appel avant escalade).",
          ],
          captures: [
            ["15_detail_photos", "Galerie de photos"],
            ["15b_photo_plein_ecran", "Photo en plein écran"],
            ["16_detail_commentaires", "Historique des commentaires"],
          ],
        },
        {
          titre: "4.9 Rapport d'intervention",
          paragraphes: [
            "Le rapport d'intervention guide le technicien tout au long de l'installation. Les champs déjà connus sont pré-remplis. Le technicien renseigne l'heure de début et de fin, l'état de la demande, l'offre, l'équipement, le type de boîte et les informations réseau (FAT, splitter, débits mesurés).",
          ],
          captures: [
            ["20_intervention", "En-tête et horaires"],
            ["21_intervention_etat_equipement", "État, offre et équipement"],
            ["22_intervention_reseau_gps", "Réseau et géolocalisation"],
          ],
        },
        {
          titre: "",
          paragraphes: [
            "La position GPS est capturée en un geste. L'adresse MAC, le numéro de série et la référence du routeur peuvent être saisis ou scannés via QR code ou code-barres. Lorsque l'état « Fin installation » est choisi, le champ « État provisioning » apparaît automatiquement.",
          ],
          captures: [
            ["26_liste_etats", "Choix de l'état"],
            ["27_etat_provisioning", "État provisioning"],
            ["28_saisie_routeur", "Informations du routeur"],
          ],
        },
        {
          titre: "",
          paragraphes: [
            "Jusqu'à 14 photos sont demandées (routeur allumé, test du signal, prise avant/après, passage du câble, cassette, test de débit, boîtiers…). Chaque photo se prend avec l'appareil photo ou se choisit dans la galerie. L'intervention se termine par la signature du client sur l'écran.",
          ],
          captures: [
            ["29_scanner_code_barre", "Scan QR code / code-barres"],
            ["23_intervention_photos", "Photos de l'installation"],
            ["25_choix_photo", "Appareil photo ou galerie"],
          ],
        },
        {
          titre: "",
          paragraphes: [
            "Avant l'envoi, l'application vérifie que les champs et photos obligatoires sont complétés et indique précisément ce qui manque. Une fois le rapport validé, un écran de confirmation s'affiche et la demande est mise à jour.",
          ],
          captures: [
            ["24_intervention_signature", "Commentaire et signature"],
            ["30_controle_photos_obligatoires", "Contrôle des éléments manquants"],
            ["31_succes_intervention", "Confirmation d'envoi"],
          ],
        },
        {
          titre: "4.10 Signalement d'un blocage",
          paragraphes: [
            "Lorsque l'installation ne peut pas aboutir, le technicien renseigne un rapport de blocage : motif (absence de génie civil, gaine bouchée, refus du syndic, FAT saturée…), caractéristiques du câble et du boîtier, liste de contrôle des travaux nécessaires, et photos du tracé et de la position sur plan.",
          ],
          captures: [
            ["32_blocage_formulaire", "Rapport de blocage"],
            ["33_motifs_blocage", "Motifs de blocage"],
            ["34_blocage_checklist", "Liste de contrôle"],
          ],
        },
        {
          titre: "",
          paragraphes: [],
          captures: [["35_blocage_photos", "Photos du tracé et du plan"]],
        },
        {
          titre: "4.11 Planification d'un rendez-vous",
          paragraphes: [
            "Le technicien fixe la date et l'heure du rendez-vous avec le client et ajoute un commentaire. La demande passe à l'état « Planifiée », le commentaire est ajouté à l'historique et le rendez-vous apparaît sur la carte.",
          ],
          captures: [
            ["40_planification", "Formulaire de planification"],
            ["41_choix_date", "Choix de la date"],
            ["42_choix_heure", "Choix de l'heure"],
          ],
        },
        {
          titre: "",
          paragraphes: [],
          captures: [
            ["43_planification_saisie", "Rendez-vous et commentaire"],
            ["44_planification_succes", "Confirmation"],
          ],
        },
        {
          titre: "4.12 Annulation d'une demande",
          paragraphes: [
            "En cas de désistement du client, la demande est annulée avec un motif. Elle passe à l'état « Annulation client » et le motif est conservé dans l'historique.",
          ],
          captures: [
            ["46_annulation", "Motif d'annulation"],
            ["47_annulation_succes", "Confirmation"],
          ],
        },
        {
          titre: "4.13 Vue technicien",
          paragraphes: [
            "Connecté en tant que technicien, l'utilisateur ne voit que les demandes qui lui sont affectées. Les compteurs du menu reflètent son propre portefeuille, et l'affectation n'est pas proposée.",
          ],
          captures: [
            ["50_liste_technicien", "Demandes du technicien"],
            ["51_menu_technicien", "Menu du technicien"],
          ],
        },
        {
          titre: "4.14 Fonctionnement hors ligne",
          paragraphes: [
            "Sur le terrain, la couverture réseau est souvent incomplète (sous-sols, gaines techniques). L'application en tient compte :",
          ],
          puces: [
            "les demandes et listes de référence sont conservées sur le téléphone et restent consultables sans réseau ;",
            "un rapport, une planification, une annulation ou un blocage saisi hors ligne est enregistré localement, photos comprises ;",
            "dès le retour du réseau, les éléments en attente sont envoyés automatiquement et l'utilisateur en est informé ;",
            "un bandeau en bas de l'écran indique en permanence l'état de la connexion.",
          ],
        },
      ],
    },
    {
      titre: "5. Cycle de vie d'une demande",
      paragraphes: [
        "Chaque demande suit un cycle de vie à 12 états, identifiés par une couleur cohérente dans toute l'application.",
      ],
      etats: [
        ["Demandes en cours", "#64748B", "Nouvelle demande à traiter"],
        ["Planifiée", "#6366F1", "Rendez-vous fixé avec le client"],
        ["Installation en cours", "#0D9488", "Intervention démarrée, rapport partiel"],
        ["Attente activation", "#0EA5E9", "Installation terminée, en attente d'activation réseau"],
        ["Fin installation", "#16A34A", "Raccordement terminé et validé"],
        ["Attente retour client", "#F59E0B", "Le client doit rappeler ou confirmer"],
        ["Client injoignable", "#F97316", "Tentatives d'appel sans réponse"],
        ["Contact erroné", "#E11D48", "Coordonnées incorrectes"],
        ["Doublon", "#9333EA", "Demande déjà existante"],
        ["Intervention bloquée", "#DC2626", "Obstacle ponctuel (accès, travaux…)"],
        ["Blocage installation", "#B91C1C", "Obstacle technique nécessitant des travaux"],
        ["Annulation client", "#E5484D", "Le client renonce au raccordement"],
      ],
    },
    {
      titre: "6. Scénario de démonstration conseillé (5 minutes)",
      etapes: [
        "Se connecter avec « admin / demo ». Montrer la liste colorée, puis ouvrir le menu pour présenter les compteurs par état.",
        "Ouvrir le tableau de bord (icône graphique en haut à droite).",
        "Déplier la carte de Youssef Benali : coordonnées, appel direct, et réaffectation à Sara Idrissi.",
        "Appuyer sur « Planifier », choisir une date et une heure puis enregistrer : la demande passe à « Planifiée ».",
        "Menu > Fin installation > « Voir » : présenter la galerie photo, le plein écran et l'historique.",
        "Menu > Installation en cours > « Intervention » : dérouler le rapport guidé (scan, GPS, photos, signature) et montrer le contrôle des éléments manquants.",
        "Menu > Blocage installation : présenter le rapport de blocage.",
        "Se déconnecter et se reconnecter avec « technicien / demo » pour montrer la vue limitée du technicien.",
      ],
    },
    {
      titre: "7. Points forts",
      puces: [
        "Interface moderne et lisible, pensée pour un usage d'une main sur le terrain.",
        "Qualité des données : champs et photos obligatoires, scan des numéros de série, géolocalisation automatique.",
        "Traçabilité complète : horaires, photos, signature et historique des commentaires pour chaque demande.",
        "Continuité de service grâce au mode hors ligne et à la synchronisation automatique.",
        "Pilotage en temps réel pour les superviseurs : tableau de bord, filtres et affectation.",
        "Application en marque blanche : nom, logo, couleurs et serveur se personnalisent pour chaque client.",
      ],
    },
  ],
};
