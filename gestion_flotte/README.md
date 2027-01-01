# Gestion de flotte

Application mobile développée avec Flutter dans le cadre du projet d'examen de développement mobile.

## Présentation

L'application permet de gérer une flotte de véhicules, les conducteurs, les stations-service et les bons de carburant.

## Technologies utilisées

- Flutter et Dart
- SQLite
- Firebase
- Google ML Kit (reconnaissance de texte OCR)

## Fonctionnalités principales

- Authentification des utilisateurs
- Gestion des véhicules et des conducteurs
- Gestion des stations-service
- Enregistrement et suivi des bons de carburant
- Scan des tickets de carburant
- Tableau de bord et statistiques
- Synchronisation automatique à la connexion ou au retour du réseau

La synchronisation automatique envoie les modifications locales en attente.
Le Gestionnaire synchronise les données de gestion ; le Conducteur n’envoie que
sa fiche et ses propres bons. La synchronisation manuelle reste disponible dans
le tableau de bord. Une connexion Wi-Fi ou mobile ne garantit pas à elle seule
l’accès à Firebase : les refus réseau ou de règles sont signalés dans l’app.

## Comptes et rôles

L’inscription depuis l’application crée uniquement un compte **Conducteur**.
Le profil (sans mot de passe) est conservé dans SQLite et dans
`users/{firebaseUid}` sur Cloud Firestore. Le conducteur est associé à ce profil
par `user_id` et ne voit que ses propres bons. Lorsqu’il crée un bon, son
identité est préremplie, seuls ses véhicules activement affectés sont proposés
et le bon est soumis « en attente de validation ». Le gestionnaire conserve les
actions de modification et de validation.

Les comptes **Gestionnaire** doivent être créés dans Firebase Authentication,
puis provisionnés dans Cloud Firestore avec un document `users/{firebaseUid}`
contenant au minimum :

```json
{
  "sync_id": "identifiant-unique",
  "firebase_uid": "UID Firebase Authentication",
  "nom": "Nom",
  "prenom": "Prénom",
  "telephone": "Téléphone",
  "email": "adresse@example.com",
  "role": "gestionnaire"
}
```

Ne stockez jamais le mot de passe dans Firestore. Les règles Firestore doivent
autoriser un utilisateur à lire son propre document et à créer uniquement un
profil avec le rôle `conducteur`. L’attribution du rôle `gestionnaire` doit
rester réservée à une opération de confiance (par exemple depuis la console
Firebase). À intégrer à vos règles existantes pour la collection `users` :

```text
match /users/{uid} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow create: if request.auth != null
    && request.auth.uid == uid
    && request.resource.data.firebase_uid == uid
    && request.resource.data.email == request.auth.token.email
    && request.resource.data.role == "conducteur";
  allow update: if request.auth != null
    && request.auth.uid == uid
    && request.resource.data.role == resource.data.role;
  allow delete: if false;
}
```

Cette règle ne remplace pas les autorisations requises par les autres collections
Firestore utilisées par la synchronisation.

Pour l’envoi automatique par un Conducteur, les règles doivent aussi autoriser
son propre document conducteur et ses propres bons, sans lui donner accès à
ceux des autres. Exemple à adapter aux règles existantes :

```text
function profilCourant() {
  return get(
    /databases/(default)/documents/users/$(request.auth.uid)
  ).data;
}

function estGestionnaire() {
  return request.auth != null && profilCourant().role == "gestionnaire";
}

function estConducteur(syncId) {
  return request.auth != null
    && profilCourant().role == "conducteur"
    && profilCourant().conducteur_sync_id == syncId;
}

match /conducteurs/{syncId} {
  allow read, create, update: if estGestionnaire() || estConducteur(syncId);
  allow delete: if estGestionnaire();
}

match /bons_carburant/{bonId} {
  allow read: if estGestionnaire()
    || estConducteur(resource.data.conducteur_sync_id);
  allow create: if estGestionnaire()
    || estConducteur(request.resource.data.conducteur_sync_id);
  allow update: if estGestionnaire()
    || (estConducteur(resource.data.conducteur_sync_id)
      && request.resource.data.conducteur_sync_id
        == resource.data.conducteur_sync_id);
  allow delete: if estGestionnaire();
}
```

### Photos des bons (Firebase Storage)

La synchronisation téléverse les photos dans
`bons/{conducteurSyncId}/{bonSyncId}`. Les règles Storage doivent autoriser le
conducteur propriétaire et les gestionnaires, et limiter la taille et le type
des fichiers. À intégrer à vos règles Storage existantes :

```text
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    function profil() {
      return firestore.get(
        /databases/(default)/documents/users/$(request.auth.uid)
      ).data;
    }

    function peutAccederAuBon(conducteurSyncId) {
      return request.auth != null
        && (profil().role == "gestionnaire"
          || profil().conducteur_sync_id == conducteurSyncId);
    }

    match /bons/{conducteurSyncId}/{bonSyncId} {
      allow read: if peutAccederAuBon(conducteurSyncId);
      allow create, update: if peutAccederAuBon(conducteurSyncId)
        && request.resource.size <= 10 * 1024 * 1024
        && request.resource.contentType.matches(
          "image/(jpeg|png|webp|heic|heif)"
        );
      allow delete: if request.auth != null
        && profil().role == "gestionnaire";
    }
  }
}
```

Sans ces règles Storage, le téléversement sera refusé par Firebase. La photo
distante est affichée depuis son URL dans le détail du bon ; le chemin local
SQLite n’est jamais utilisé comme chemin partagé.