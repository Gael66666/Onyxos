<p align="center">
  <img src="assets/onyxos-logo.svg" alt="Logo OnyxOS : anneau O violet" width="128">
</p>

<h1 align="center">OnyxOS</h1>

<p align="center">
  <strong>Un bureau Linux soigné, stable et prêt pour le quotidien.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Version-3.2-8B5CF6" alt="Version 3.2">
  <img src="https://img.shields.io/badge/Base-Fedora%2045%20%2F%20KDE%20Plasma%206-8B5CF6" alt="Fedora 45 et KDE Plasma 6">
  <a href="LICENSE"><img src="https://img.shields.io/badge/Licence-GPL--3.0-8B5CF6.svg" alt="Licence GPL-3.0"></a>
</p>

<p align="center">
  <a href="https://gael66666.github.io/Onyxos/">Site officiel</a>
  ·
  <a href="https://huggingface.co/datasets/gael1234/OnyxOS">Télécharger l'ISO complète</a>
  ·
  <a href="https://github.com/Gael66666/Onyxos">Code source</a>
</p>

## Présentation

OnyxOS 3.2 est une distribution Linux basée sur Fedora 45 et KDE Plasma 6, conçue pour offrir un environnement de bureau cohérent sans sacrifier les fonctions essentielles du système. La session utilise Wayland et une identité visuelle sombre Obsidian Matte, rehaussée de violet électrique.

La priorité est donnée à des réglages simples et réversibles : les protections du noyau, les services indispensables et les fonctions de récupération restent préservés.

## Fonctionnalités

- **Bureau Plasma 6** : thème sombre net, sans flou KWin, icônes Papirus-Dark teintées en violet et logo vectoriel « anneau O ».
- **Compatibilité Windows** : Wine 32 et 64 bits est fourni pour exécuter des applications `.exe` compatibles. Avant le lancement, une boîte de dialogue propose d'ouvrir Discover pour chercher une version native Linux ou de continuer avec Wine. Une alternative native, lorsqu'elle existe, est généralement préférable pour l'intégration et les mises à jour; la compatibilité dépend de chaque application.
- **Mémoire et stockage** : zram compressée en Zstd et règles de sélection d'ordonnanceur appliquées uniquement lorsque le matériel et le noyau les prennent en charge.
- **Confidentialité** : préférences de télémétrie désactivées ; aucun service vital n'est retiré pour économiser de la mémoire.
- **Détection matérielle** : inventaire des GPU PCI AMD, Intel et NVIDIA (y compris les configurations hybrides présentes au démarrage), des environnements virtuels, de l'alimentation, du Bluetooth et du stockage. La pile Mesa est vérifiée; le pilote propriétaire NVIDIA `akmod-nvidia` n'est proposé pour les modèles reconnus de génération récente que si Secure Boot est explicitement désactivé. Les anciens modèles ou Secure Boot activé/indéterminé ne déclenchent aucune installation propriétaire automatique. CUDA n'est pas installé automatiquement.
- **Mises à jour** : mises à jour Fedora via DNF5 et commande `onyxos-update`.
- **Outils du quotidien** : KDE Connect, Spectacle, Ark, Timeshift, codecs multimédias et prise en charge Vulkan.

Le détail des GPU détectés et des décisions du service est consultable avec `sudo journalctl -u onyxos-hw-detect -b`.

## Aperçu du démarrage

<p align="center">
  <img src="screenshots/grub-boot.png" alt="Écran GRUB au démarrage d'OnyxOS">
</p>



## Raccourcis clavier

| Raccourci | Action |
|---|---|
| `Super+E` | Ouvrir Dolphin |
| `Super+V` | Ouvrir l'historique du presse-papiers |
| `Super+Shift+S` | Effectuer une capture avec Spectacle |

## Télécharger et vérifier

Téléchargez l'image complète depuis le [dépôt OnyxOS sur Hugging Face](https://huggingface.co/datasets/gael1234/OnyxOS). Le [site officiel](https://gael66666.github.io/Onyxos/) propose également le lien de téléchargement de la version la plus récente.

Le fichier `.sha256` publié à côté de l'image permet d'en vérifier l'intégrité. Sous Linux :

```bash
sha256sum -c OnyxOS-3.2-live-x86_64.iso.sha256
```

Sous Windows, calculez le SHA-256 avec PowerShell puis comparez-le à la valeur du fichier `.sha256` :

```powershell
Get-FileHash .\OnyxOS-3.2-live-x86_64.iso -Algorithm SHA256
```

## Créer une clé USB et installer

1. Sauvegardez les données présentes sur une clé USB d'au moins **8 Go** : son contenu sera effacé.
2. Flashez le fichier ISO avec un outil tel que Rufus, balenaEtcher ou Fedora Media Writer.
3. Redémarrez l'ordinateur depuis la clé USB et testez OnyxOS en session live.
4. Depuis la session live, ouvrez l'installateur et suivez ses étapes pour installer le système sur le disque choisi.

Vérifiez soigneusement le disque cible dans l'installateur avant de confirmer l'installation. Les options de partitionnement peuvent effacer des données.

## Mettre à jour OnyxOS

Dans Konsole, lancez :

```bash
onyxos-update
```

La commande actualise les métadonnées des dépôts puis applique les mises à jour disponibles. KDE Discover reste également utilisable.

## Construction de l'image

L'ISO de la version stable actuelle est construite dans GitHub Actions à partir de l'image Fedora KDE Live 45 officielle. **Ne lancez pas la construction de l'ISO sur un poste local** : le processus demande beaucoup d'espace disque et est réservé au runner cloud du projet.

Le script `rebuild-live-iso.sh` prépare l'image, et le workflow `.github/workflows/build-onyxos-iso.yml` publie l'ISO et son empreinte SHA-256. Le paquet de mise à jour est construit par `scripts/build-update-rpm.sh`.

### Refonte légère en expérimentation

Une nouvelle méthode est en préparation : composer une image live KDE depuis les dépôts Fedora 45 avec Kickstart et `livemedia-creator`, au lieu de modifier l'image Fedora KDE Live complète. L'ISO netinstall Fedora sert uniquement d'environnement d'installation pendant la construction; les paquets sélectionnés sont assemblés depuis les dépôts.

Le candidat conserve Plasma, les groupes de support matériel, l'impression, les services essentiels, Wine et les icônes créées pour le projet. Il écarte uniquement quelques applications KDE facultatives — Digikam, K3b, KIPI Plugins, Krusader, KTorrent et Media Writer — sans supprimer les paquets d'identité Fedora nécessaires à `releasever=45`. Il n'a pas encore de numéro de version publié. La taille de l'image candidate n'a pas été mesurée; l'objectif est de réduire l'image, pas de promettre un gain de performances.

Le workflow manuel `.github/workflows/build-onyxos-refonte-light.yml` produit un artefact nommé `OnyxOS-refonte-legere-candidate-live-x86_64.iso`, sans publication sur Hugging Face ni GitHub Releases. La version stable reste OnyxOS 3.2 avec son constructeur actuel jusqu'à ce que le candidat ait été vérifié dans GitHub Actions et testé au démarrage sur matériel réel.

## Licence

OnyxOS est distribué sous licence [GNU GPL version 3](LICENSE).
