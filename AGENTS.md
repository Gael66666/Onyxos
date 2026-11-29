# AGENTS.md — OnyxOS 3.1 (Plasma Edition)

> Contexte et règles d'or du projet pour toutes les sessions.
> **À lire impérativement avant toute modification.** Dernière mise à jour : 2026-11-29
> (version de référence : v3.1 — identité Fedora 45 correcte, applet `panelspacer` Plasma 6, logo anneau O et palette violette Anaconda WebUI).
> En cas de doute technique sur Fedora 45, KDE Plasma 6, Plymouth, Anaconda WebUI ou Wine, utiliser le navigateur web / la recherche web pour vérifier la documentation officielle.

---

## 0. Règles d'or (non négociables)

1. **Ne jamais supprimer ni écraser**
   `Fedora-KDE-Desktop-Live-45-1.4.x86_64.iso` : c'est l'ISO source officielle en local.
2. **Compilation exclusive dans le cloud via GitHub Actions** :
   Le workflow `.github/workflows/build-onyxos-iso.yml` compile automatiquement
   l'ISO à chaque push sur `main` et publie la release multi-volumes.
   **Ne jamais lancer la compilation de l'ISO sur la machine locale.**
3. **Incrémentation automatique obligatoire de version, sauf échec du build CI** :
   Pour toute modification ou nouvelle fonctionnalité, l'agent **doit impérativement incrémenter**
   le numéro de version d'OnyxOS et le synchroniser dans :
   - `AGENTS.md`
   - `config/os-release`
   - `rebuild-live-iso.sh`
   - `.github/workflows/build-onyxos-iso.yml`
   - Le message de commit Git
   **NE JAMAIS incrémenter ni changer le numéro de version uniquement lorsqu'on corrige un échec du build GitHub Actions.**
   Dans ce cas précis, conserver exactement la version existante. Pour toute autre modification,
   correction ou fonctionnalité, incrémenter normalement la version.
4. **Zéro Fedora visible** dans l'interface utilisateur : GRUB, Plymouth, écran de
   login, bureau KDE, `os-release`, logos, hostname.
5. **Mises à jour DNF5 sans blocage (zéro exclude)** :
   Ne plus utiliser de directive `exclude=` sur `fedora-release*` ou `fedora-logos*` qui
   bloque les dépendances. Utiliser le hook DNF5 automatique
   `/etc/dnf/libdnf5-plugins/actions.d/onyxos-rebrand.actions` qui laisse passer
   100 % des mises à jour officielles Fedora et réapplique l'identité OnyxOS
   automatiquement après chaque transaction. Conserver `VERSION_ID=45` et
   `PLATFORM_ID="platform:f45"` afin que `$releasever` reste valide.
6. **Esthétique Obsidian Matte & Electric Violet (SANS FLOU)** :
   Zéro effet de flou KWin (`blurEnabled=false`, `contrastEnabled=false`). Thème
   sombre mat net `#0F0D18` avec fenêtres natives `Breeze` sans bordures latérales (`BorderSize=None`),
   barre unique flottante en bas (44 px), icônes `Papirus-Dark` teintées en violet
   et logo vectoriel OnyxOS « anneau O ».
7. **Fichiers Linux en LF** (surtout `.sh`, `.plymouth`, `.desktop`, `.qml`, `.yml`).
   Un CRLF dans un script ou fichier de configuration casse les services sous Linux.
8. **Scellage ISO compact & Compression rapide (EROFS Zstd multi-coeurs)** :
   `mkfs.erofs` utilise `-T0 -z zstd,6 -C 65536` et dracut `--zstd`.
   Les caches, documents, manpages et langues inutiles sont supprimés avant le scellage.
   Le rootfs temporaire décompressé est immédiatement supprimé dès que `squashfs.img`
   est généré pour garantir +15 Go d'espace libre sur le runner avant scellage.
   Scellage via `xorriso -as mkisofs` avec double boot El Torito BIOS + UEFI partition 2.
9. **Découpage des Releases < 2 Go** :
   Les assets GitHub Releases sont limités à 2 Go. L'ISO est découpée avec
   `zip -0 -s 1900m OnyxOS-3.1-live-x86_64.zip OnyxOS-3.1-live-x86_64.iso`
   (mode store -0 instantané, car déjà compressée en zstd).
10. **Ne pas bloquer `override_install_langs`** dans `dnf.conf` : les
    utilisateurs doivent pouvoir installer d'autres langues via dnf.

---

## 1. Identité du système

- **Nom** : OnyxOS 3.1
- **Édition** : Plasma Edition (KDE Plasma 6, Wayland)
- **Base** : Fedora KDE Desktop Live 45, noyau `7.2.11-300.fc45.x86_64`
- **Dépôt GitHub public** : `https://github.com/Gael66666/Onyxos`
- **Dépôt DNF GitHub** : `https://gael66666.github.io/Onyxos/repo-updates/`
- **Palette v2.3** :
  - Deep Black `#0B0A10`
  - Obsidian Matte `#0F0D18` (opaque, net)
  - Anthracite `#151320`
  - Electric Violet `#8B5CF6`
  - Vivid Purple `#A855F7`
  - Lavender White `#EDE9FE`
- **Touches de branding** :
  - `/usr/lib/os-release` + `/etc/os-release` (symlink), `VERSION_ID=45`, `PLATFORM_ID="platform:f45"`
  - `/etc/system-release` → `onyxos-release`, `/etc/redhat-release`
  - `/etc/issue`, `/etc/issue.net`, `/etc/motd`, `/etc/hostname`
  - GRUB (`OnyxOS 3.1 (Plasma Edition)`, classe `onyxos`)
  - Plymouth `onyxos` + logo anneau O transparent de 128x128 maximum, centré (boot & extinction)
  - SDDM épuré sans flou (`OnyxSDDM` / `onyxos`)
  - Décoration de fenêtres native `Breeze` noire sans bordures latérales
  - Thème Plasma `OnyxTheme` (noir mat `#0F0D18`, bordures violettes)
  - Barre unique flottante en bas (44 px) avec logo anneau O, applications centrées et horloge à droite
  - Pack d'icônes `OnyxIcons` (enfant de `Papirus-Dark` teinté `violet`, anneau O)
  - Konsole noir mat `#0D0B14` sans flou avec police `JetBrains Mono`
  - Raccourcis globaux `Meta+E` (Dolphin), `Meta+V` (Klipper), `Meta+Shift+S` (Spectacle) + Timeshift
  - Suppression des logos Fedora dans Cockpit & Anaconda WebUI, palette PatternFly violet OnyxOS
  - Locale `fr_FR.UTF-8`, clavier AZERTY (`/etc/vconsole.conf`, `kxkbrc`)

---

## 2. Performances & Quotidien

- **Noyau & Ordonnancement** : réglages du noyau et mitigations par défaut, sysctl conservateurs, congestion TCP `bbr`
- **Swap & Démarrage** : `zram-generator` en `zstd`, `fstrim.timer` activé uniquement sur SSD/NVMe
- **Réseau & Sécurité** : DNS chiffré Cloudflare / Quad9 dans `systemd-resolved`, `firewalld` activé
- **Bluetooth & Écran** : service Bluetooth adapté au matériel détecté, Night Color activé
- **Détection matérielle** : service `onyxos-hw-detect` pour les outils invités, profils portables/fixes,
  Bluetooth, SSD/HDD et pilote VA-API. Les installations sont protégées par
  `/var/lib/onyxos-hw-configured`, mais les profils sont recalculés à chaque démarrage.
- **Fluidité KDE** : Baloo désactivé et animations accélérées (`AnimationDurationFactor=0.5`).
- **Multimédia** : Dépôts RPM Fusion Free & Nonfree activés, codecs `ffmpeg` / GStreamer / VA-API complets
- **Jeux & Windows** : Wine, Winetricks, Gamemode, Vulkan et association automatique `.exe`
- **Applications** : Flathub préconfiguré pour KDE Discover, KDE Connect, Spectacle et Ark
- **Gaming & archives** : `vm.max_map_count=2147483642` dans `99-onyxos-gaming.conf`, GameMode, p7zip-plugins et unrar
- **Confidentialité & stabilité** : pas de désactivation des protections split-lock, du watchdog NMI ou des services vitaux.

---

## 3. Environnement de build

### CI/CD Cloud (Recommandé)
- **GitHub Actions** : Runner `ubuntu-latest`.
- **Workflow** : `.github/workflows/build-onyxos-iso.yml`.
- Télécharge l'ISO source officielle Fedora 45 KDE Live, libère > 35 Go sur le runner,
  exécute `rebuild-live-iso.sh` (EROFS `-T0 -z zstd,6 -C 65536`, suppression immédiate
  du rootfs décompressé), téléverse l'ISO complète et son SHA256 vers Hugging Face
  (`gael1234/OnyxOS`), puis publie les volumes ZIP de secours sur GitHub Releases
  sous le tag `v3.1-latest`. Hugging Face ne reçoit que l'ISO versionnée et son SHA256.

---

## 4. Architecture actuelle

| Fichier | Rôle |
|---|---|
| `.github/workflows/build-onyxos-iso.yml` | **CI/CD Cloud** : compile l'ISO, téléverse l'unique ISO versionnée et son SHA256 sur Hugging Face, et publie les volumes de secours sur GitHub Releases (`v3.1-latest`). |
| `index.html` | **Site vitrine GitHub Pages** : présentation d'OnyxOS, téléchargement direct de la dernière ISO versionnée et liens GitHub de secours. |
| `rebuild-live-iso.sh` | **Cœur du build v3.1** : identité Fedora 45 correcte, panneau Plasma 6 avec `org.kde.plasma.panelspacer`, Anaconda WebUI violet, détection matérielle, Wine 32/64-bit, EROFS Zstd multi-coeurs et scellage compact. |
| `assets/generate_assets.py` | Générateur d'assets : anneau O SVG/PNG transparent, wallpapers abstraits, Plymouth, SDDM, **OnyxTheme**. |
| `scripts/build-update-rpm.sh` | Crée `onyxos-release-<VER>.rpm` avec le hook DNF5 transparent et régénère `repo-updates/repodata/`. |
| `config/os-release` | Identité système (`VERSION="3.1 (Onyx)"`, `VERSION_ID=45`). |
| `scripts/onyxos-hw-detect` | Détection matérielle exécutée à chaque démarrage de l'ISO installée. |
| `scripts/onyxos-hw-detect.service` | Unité systemd de détection matérielle, après `network-online.target`. |
| `theme/OnyxDark.colors` | Schéma de couleurs KDE sombre. |
| `theme/OnyxKonsole.colorscheme` | Schéma Konsole noir mat `#0D0B14` sans flou. |
| `assets/plasma/desktoptheme/OnyxTheme/` | Thème de bureau Plasma 6 Obsidian Matte net sans flou. |
| `repo-updates/` | Dépôt DNF GitHub officiel (RPMs + repodata/). |

---

## 5. Checklist avant tout push

1. `bash -n rebuild-live-iso.sh` et vérification de la syntaxe du workflow YAML.
2. Vérifier que la version est synchronisée (`v3.1` appliquée) ; ne pas l'incrémenter pour une correction limitée à un échec de build Actions.
3. Vérifier `git status`, commit avec mention explicite de la version (`release(v3.1): ...`).
4. `git push origin main` (déclenche automatiquement le runner GitHub Actions).
