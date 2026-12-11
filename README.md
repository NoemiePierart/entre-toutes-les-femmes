# Entre toutes les femmes

Site de la lettre hebdomadaire *Entre toutes les femmes* : https://entretouteslesfemmes.fr

Les lettres sont rédigées et envoyées depuis Brevo. Le site les reçoit automatiquement, les découpe en articles classés par rubrique et les publie. L'administratrice peut ensuite corriger ou ajouter des articles depuis le site.

Ce document s'adresse à la personne qui développe ou maintient le site. Le guide de l'administratrice est à part.

## En bref

| | |
|---|---|
| Application | Rails 8.1, Ruby 3.3.14, PostgreSQL, Hotwire, Bootstrap 5.3 |
| Serveur | VPS OVH `51.75.71.151` (Ubuntu, utilisateur `ubuntu`), déployé avec Kamal |
| Base de données | PostgreSQL installé sur le serveur, hors Docker (`127.0.0.1:5432`) |
| Images | Cloudinary (Active Storage), y compris en développement |
| E-mails, liste d'abonnées, lettres | Brevo |
| Titres des articles importés | API Anthropic (Claude Haiku 4.5) |
| Domaine et boîte `bonjour@` | OVH |

## Installer en local

```bash
bin/setup        # dépendances et base de données
bin/dev          # http://localhost:3000
```

`.env` (non versionné) contient les clés de production et sert aussi au déploiement. Il faut à côté un `.env.development`, lui aussi non versionné, pour que le développement n'utilise pas la base de production :

```
DATABASE_URL=postgresql://localhost/entre_toutes_les_femmes_development
```

Pour travailler sur une copie des vraies données : `bin/pull-from-prod` (remplace la base locale).

Les images s'affichent depuis Cloudinary d'après la clé du fichier, même en local. Une image jointe en local n'existe pas chez Cloudinary et apparaît cassée. Pour changer l'image d'une rubrique, passer par la production ou réutiliser une image existante (`bin/rails themes:set_image[theme_id,post_id]`).

## Vérifier avant de livrer

```bash
bin/ci   # rubocop, bundler-audit, importmap audit, brakeman, tests, tests système, seeds
```

Il n'y a pas d'intégration continue sur GitHub : `bin/ci` se lance à la main avant chaque déploiement.

## Déployer

```bash
bin/kamal deploy
```

L'image est construite en local (Docker doit tourner), envoyée par SSH puis démarrée sur le serveur. Kamal Proxy gère HTTPS (Let's Encrypt, renouvellement automatique) pour `entretouteslesfemmes.fr` et `www.`, qui redirige vers l'adresse principale.

Commandes utiles :

```bash
bin/kamal logs       # journaux en direct
bin/kamal console    # console Rails de production
bin/kamal app details
```

### Secrets

Les valeurs se trouvent uniquement dans `.env` et `config/master.key`, tous deux non versionnés. `.kamal/secrets` se contente de les y lire et ne contient aucune valeur.

| Variable | Rôle |
|---|---|
| `RAILS_MASTER_KEY` | `config/master.key` |
| `DATABASE_URL` | base de production |
| `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | stockage des images |
| `BREVO_API_KEY` | API Brevo : abonnements, import des lettres |
| `BREVO_LIST_ID` | liste où sont inscrites les nouvelles abonnées (actuellement 2) |
| `BREVO_WEBHOOK_SECRET` | jeton attendu par `/webhooks/brevo` |
| `ANTHROPIC_API_KEY` | génération des titres d'articles à l'import |

Après avoir changé une valeur dans `.env` : `bin/kamal env push` puis `bin/kamal app boot`, ou bien un nouveau déploiement.

## Brevo

Le site parle à Brevo uniquement par son API, avec `BREVO_API_KEY`.

- **Inscription à la lettre** : le formulaire du site ajoute l'adresse à la liste `BREVO_LIST_ID` (`SubscriptionsController`, limité en nombre de tentatives).
- **E-mails du site** : il n'y en a plus. L'envoi par l'API transactionnelle (`lib/brevo_mail_delivery.rb`, expéditeur `bonjour@entretouteslesfemmes.fr`) reste configuré, au cas où il en faudrait un jour.
- **Import des lettres** : quand une campagne est envoyée, Brevo appelle `POST /webhooks/brevo?token=…`. Le site lance alors `BrevoSyncJob`, qui récupère le HTML de la campagne, crée la lettre et ses articles, récupère les vignettes et génère les titres avec Claude. Seules les campagnes dont le nom contient « Lettre N » sont importées, et une lettre déjà présente n'est pas réimportée. La lettre 60 est volontairement ignorée (`SKIP_LETTERS`).

⚠️ **Le compte Brevo filtre les adresses IP.** Seule l'IP du serveur (`51.75.71.151`) est autorisée à utiliser la clé. Un appel depuis un autre poste est refusé : lancer les vérifications et les tâches depuis le serveur avec `bin/kamal app exec`. Autoriser une nouvelle IP demande un code envoyé à la titulaire du compte Brevo.

Tâches utiles (à lancer sur le serveur) :

```bash
bin/kamal app exec "bin/rails brevo:list"            # campagnes envoyées
bin/kamal app exec "bin/rails brevo:list_webhooks"   # webhook enregistré
bin/kamal app exec "bin/rails brevo:lists"           # listes de contacts
bin/kamal app exec "bin/rails brevo:dry_run"         # ce qu'un import ferait, sans rien écrire
bin/kamal app exec "bin/rails brevo:full_import"     # importe les lettres manquantes
```

Les tâches de fond tournent dans le processus web (`queue_adapter = :async`). Il n'y a ni Solid Queue ni processus dédié en production. Une tâche en cours est perdue si l'application redémarre. Un import raté sera retenté à la prochaine notification de Brevo, ou à la main avec `brevo:full_import`.

### Modèle Claude

Les titres sont générés avec `claude-haiku-4-5-20251001` (`app/jobs/brevo_sync_job.rb` et `lib/tasks/generate_titles.rake`). Le jour où ce modèle sera retiré, passer à `claude-haiku-5-5` ne se limitera pas à changer son nom. Sur ce modèle, la réflexion est activée par défaut et la réponse peut commencer par un bloc de réflexion : il faut lire le premier bloc de type `text` au lieu de `content[0]`, et relever `max_tokens`. Si l'appel échoue, l'article garde son titre provisoire (« Rubrique — Lettre N »), qu'on peut corriger à la main.

## Sauvegardes

- **Base de données** : une sauvegarde chaque nuit à 3h15 sur le serveur (`/var/backups/etlf`), conservée 3 mois. Installation : `bin/setup-db-backups`.
- **Copie hors du serveur** : `bin/fetch-db-backups` copie les sauvegardes dans `~/Sauvegardes/entre-toutes-les-femmes`. À lancer régulièrement, car si le serveur est perdu, ses sauvegardes le sont aussi.
- **Images** : stockées chez Cloudinary, en dehors du serveur.
- **Lettres d'origine** : le HTML des campagnes Brevo est archivé dans `backup/brevo/` (`brevo:import_from_backup` sait reconstruire les lettres à partir de cette archive).

Restaurer une sauvegarde : `pg_restore --clean --no-owner -d entre_toutes_les_femmes_production etlf-AAAA-MM-JJ.dump` (sur le serveur, en tant que `postgres`).

## Compte administrateur

Il n'existe qu'un compte, celui de la cliente. Le site ne permet que de se connecter et de se déconnecter : pas d'inscription, pas de page « Mon compte », pas de « Mot de passe oublié ». Changer l'adresse e-mail ou le mot de passe, y compris quand la cliente l'a oublié, se fait en console :

```ruby
# bin/kamal console
User.find_by!(admin: true).update!(password: "…", password_confirmation: "…")
```

Aucun e-mail n'est envoyé : communiquer le nouveau mot de passe à la cliente de vive voix ou par un canal sûr. Les colonnes `reset_password_token` et `reset_password_sent_at` de la table `users` ne servent plus.

## Serveur

- Seuls SSH (par clé uniquement), HTTP et HTTPS sont ouverts sur Internet. PostgreSQL n'écoute que localement et sur le réseau Docker.
- Les mises à jour de sécurité d'Ubuntu s'installent automatiquement. Certaines demandent un redémarrage (`/var/run/reboot-required`) : `sudo reboot`, environ une minute de coupure.
- Dependabot ouvre chaque semaine des propositions de mise à jour des gems sur GitHub.
