# Ocarina — Longshot V4, installation et lancement Windows

Un petit lanceur pour retrouver une installation **Longshot 4.1.0**, en français, avec un profil graphique et des commandes déjà configurés. Double-cliquer sur **JOUER.vbs** prépare le jeu au premier démarrage, puis le lance directement les fois suivantes, sans console supplémentaire.

Ce projet ne contient **ni jeu, ni exécutable recompilé du jeu, ni clés, ni sauvegardes**. Chaque personne sélectionne sa propre copie compatible. Le constructeur officiel est téléchargé séparément et vérifié par SHA256 avant son exécution.

## Pour jouer

1. Télécharger le ZIP du projet depuis GitHub, puis **extraire tout le dossier** dans un emplacement normal de Windows. Ne pas lancer le fichier depuis l'intérieur du ZIP.
2. Double-cliquer sur **JOUER.vbs**, ou **JOUER.cmd** si VBScript n'est pas disponible sur ce Windows. Les deux utilisent le même lanceur et le même profil.
3. Au premier lancement, choisir un dossier contenant `exefs` et `romfs`, ou un fichier `.nup` / `.nx` compatible. Le constructeur vérifie le contenu avant de compiler.
4. Attendre la préparation native et celle des shaders. La première installation peut prendre plusieurs dizaines de minutes et demande Internet et plusieurs dizaines de Go libres. Ensuite, le même fichier **JOUER.vbs** ouvre directement le jeu.

Si Windows empêche l'exécution, consulter son message et vérifier la provenance du projet. Aucune désactivation de l'antivirus et aucun droit administrateur ne sont demandés par ce lanceur.

## Copie du jeu attendue

Le remake Ocarina of Time pour Switch 2, programme `0400486024DEC000`, mise à jour `v131072`, build **e0f3ccfa**. Un NSP/XCI du jeu Nintendo 64 ou 3DS ne convient pas. Le lanceur ne recherche et ne télécharge aucun fichier du jeu et n'ajoute pas d'outil de déchiffrement.

Le chemin choisi est utilisé directement : le lanceur ne crée pas une copie supplémentaire du fichier source. Longshot génère les données nécessaires à son installation. Laisser les données sources disponibles pour les reconstructions futures ; ne pas déplacer leur dossier sans passer par **CONFIGURER.cmd**. Le lanceur ne supprime jamais les fichiers de jeu de l'utilisateur.

## Ce qui est repris

- Longshot **4.1.0 fixé**, sans mise à jour automatique vers une autre version.
- Français, sortie 1920 × 1080, FSR 3.1, résolution interne et distances/détails du profil d'origine.
- Réglages de fluidité, plein écran et commandes du profil d'origine, dont **Tabulation / Entrée pour Pause**.
- Un seul cache local persistant ; aucune purge à chaque lancement.
- Sauvegardes propres à chaque utilisateur, conservées entre les lancements et les reconfigurations.

Les identifiants de carte graphique, casque et microphone de l'ordinateur d'origine ont été retirés : chaque PC doit sélectionner ses propres périphériques. Les options DLSS/FSR 4/XeSS facultatives ne sont pas téléchargées automatiquement ; le réglage FSR 3.1 du profil n'en dépend pas. Les performances et la compatibilité dépendent du matériel et des pilotes. Le profil reste modifiable dans le menu du jeu **F1**.

Le jeu se lance dans sa fenêtre native, avec le plein écran choisi dans ses réglages. **Cartouche n'est pas nécessaire et n'est pas inclus.** L'habillage et le mélangeur audio propres à Cartouche ne font donc pas partie de ce dépôt ; sur un autre PC, le jeu utilise normalement le mélangeur audio Windows.

## Où vont les fichiers ?

Tout ce qui est téléchargé ou généré reste en dehors du dépôt, dans :

```text
%LOCALAPPDATA%\OotLongshot41\
  engine\Longshot.exe              constructeur officiel vérifié
  profile\settings\settings.toml  réglages personnels
  profile\saves\                  sauvegardes réelles
  builds\                         jeu construit localement
  cache\                          outils, objets et shaders réutilisables
  logs\                           journaux de diagnostic
  launcher.json                   chemin local des données du jeu
```

**SAUVEGARDES.vbs** ouvre le dossier de progression. **CONFIGURER.cmd** change le chemin source ou reprend une installation interrompue, sans écraser un fichier de réglages déjà présent ni effacer les sauvegardes. **DIAGNOSTIC.cmd** produit et ouvre un rapport du constructeur officiel.

Réinstaller ou remplacer le ZIP du projet ne supprime pas les données de `%LOCALAPPDATA%`. Pour désinstaller, sauvegarder d'abord `profile/saves`, puis supprimer manuellement `OotLongshot41` et ce dossier de lanceur. Ne pas purger les caches pour résoudre un simple ralentissement : le démarrage suivant les reconstruirait.

## Publier ce projet sur GitHub

Créer un dépôt vide, puis y envoyer uniquement le contenu de ce dossier. Le fichier `.gitignore` et la vérification automatique écartent les données du jeu, les clés, les sauvegardes et les exécutables.

```powershell
git init
git add .
git commit -m "Lanceur Windows Longshot 4.1.0"
git branch -M main
git remote add origin https://github.com/VOTRE-COMPTE/oot-longshot-v4-partage.git
git push -u origin main
```

Les proches pourront utiliser **Code → Download ZIP**. Aucun accès à l'ordinateur de l'auteur ni chemin personnel n'est nécessaire.

## Vérification et limites

```powershell
powershell -NoProfile -File tests/Test.ps1
powershell -NoProfile -File scripts/Check-Public.ps1
```

Les tests du dépôt ne nécessitent ni ROM ni lancement du jeu. Ils contrôlent les arguments, les chemins avec espaces, les options de construction, le profil et l'absence de données privées dans le partage. Le profil vient d'une installation Longshot 4.1.0 testée en jeu ; cela ne valide pas cette première installation sur toutes les machines. Un gel ou une anomalie graphique du moteur peut encore survenir : joindre le journal pertinent pour diagnostiquer.

## Sources et licences

- [Longshot officiel](https://longshot.magicbean.dev/)
- [Version 4.1.0 et fichiers officiels](https://git.magicbean.dev/MagicBeanDev/Longshot/releases/tag/v4.1.0)
- [Code source de Longshot](https://git.magicbean.dev/MagicBeanDev/Longshot)

Le code original de ce petit lanceur est sous licence MIT (voir LICENSE). Longshot reste un projet séparé, avec sa propre licence et ses auteurs. Ce dépôt n'est ni un fork du moteur ni un portage développé ici. Aucune affiliation avec Nintendo.
