#!/usr/bin/env bash

# Arrêter le script dès qu'il y a une erreur
set -e

# Dossier où le script est situé et fichier log
SCRIPT_DIR="$(pwd)"  # Utilisation de pwd pour obtenir le répertoire courant où le script est lancé
LOG_FILE="$SCRIPT_DIR/setup-cheatengine.log"

# Rediriger les sorties standard et d'erreur vers le fichier de log
exec > >(tee -a "$LOG_FILE") 2>&1

# Log de début de script
echo "========================================"
echo "Lancement du script à : $(date)"
echo "Dossier script : $SCRIPT_DIR"
echo "Log : $LOG_FILE"
echo "========================================"

# Fonction pour convertir un chemin Unix en chemin Windows
unix_to_win_path() {
  local p="$1"
  p="${p#/}"  # On enlève le premier '/'
  local drive="${p%%/*}"  # Exemple: c
  local rest="${p#*/}"  # Exemple: Users/jason/...
  rest="${rest//\//\\}"  # Remplace les '/' par des '\'
  echo "${drive^^}:\\$rest"  # Exemple: C:\Users\jason\...
}

# Fonction pour exécuter un fichier .exe sous Windows via cmd
run_exe() {
  local unix_path="$1"

  # Si ce n'est pas un chemin absolu, on le relativise par rapport au script
  if [ "${unix_path:0:1}" != "/" ]; then
    unix_path="$SCRIPT_DIR/$unix_path"
  fi

  # Conversion du chemin Unix en chemin Windows
  local win_path
  win_path="$(unix_to_win_path "$unix_path")"

  # Log du chemin Windows
  echo "[LOG] Lancement de (Windows) : $win_path"

  # Extraire le répertoire et le nom de fichier de l'exécutable
  local win_dir
  local win_file
  win_dir="${win_path%\\*}"
  win_file="${win_path##*\\}"

  # Log des commandes d'exécution
  echo "[LOG] cd dans : $win_dir puis start \"\" \"$win_file\""

  # Lancer l'exécutable via cmd.exe (en arrière-plan pour ne pas bloquer l'exécution)
  start "" "$win_path"
}

# --- Vérification de Git ---
echo "=== Vérification de Git ==="
if ! command -v git >/dev/null 2>&1; then
  echo "Git n'est pas installé ou pas dans le PATH."
  echo "Télécharge Git ici : https://git-scm.com/download/win"
  read -p "Installe Git puis appuie sur Entrée pour continuer..."
else
  echo "Git trouvé."
fi

BASE_DIR="$SCRIPT_DIR"  # Utilisation de SCRIPT_DIR comme dossier de base
cd "$BASE_DIR"
echo "Dossier de travail : $BASE_DIR"

# --- Clonage ou mise à jour du dépôt Cheat Engine ---
echo "=== Clonage/mise à jour du dépôt Cheat Engine (avec sous-modules) ==="
if [ ! -d "cheat-engine" ]; then
  echo "[LOG] Clonage du dépôt Cheat Engine..."
  git clone --recursive https://github.com/cheat-engine/cheat-engine.git
else
  echo "[LOG] Mise à jour du dépôt Cheat Engine..."
  cd cheat-engine
  git pull
  git submodule update --init --recursive
  cd ..
fi

CE_PATH="$BASE_DIR/cheat-engine"
echo "=== Cheat Engine cloné dans : $CE_PATH ==="

# --- Vérification de Lazarus / Free Pascal ---
echo "=== Vérification de Lazarus / Free Pascal ==="
LAZARUS_EXE="C:/lazarus/lazarus.exe"
if [ -f "$LAZARUS_EXE" ]; then
  echo "Lazarus détecté à : $LAZARUS_EXE"
  LAZ_PRESENT=1
else
  echo "Lazarus 2.2.2 / FPC 3.2.2 non détectés (chemin C:/lazarus manquant)."
  LAZ_PRESENT=0
fi

DOWNLOAD_DIR="$BASE_DIR"
LAZ_MAIN_URL="https://downloads.sourceforge.net/project/lazarus/Lazarus%20Windows%2064%20bits/Lazarus%202.2.2/lazarus-2.2.2-fpc-3.2.2-win64.exe"
LAZ_CROSS_URL="https://downloads.sourceforge.net/project/lazarus/Lazarus%20Windows%2064%20bits/Lazarus%202.2.2/lazarus-2.2.2-fpc-3.2.2-cross-i386-win32-win64.exe"

LAZ_MAIN_EXE="$DOWNLOAD_DIR/lazarus-2.2.2-fpc-3.2.2-win64.exe"
LAZ_CROSS_EXE="$DOWNLOAD_DIR/lazarus-2.2.2-fpc-3.2.2-cross-i386-win32-win64.exe"

# Si Lazarus n'est pas installé, on le télécharge et l'installe
if [ "$LAZ_PRESENT" -eq 0 ]; then
  echo "=== Téléchargement Lazarus / Free Pascal ==="

  if [ ! -f "$LAZ_MAIN_EXE" ]; then
    echo "[LOG] Téléchargement du premier installateur (Lazarus + FPC 64-bit)…"
    curl -L "$LAZ_MAIN_URL" -o "$LAZ_MAIN_EXE"
  else
    echo "Installateur principal déjà présent : $LAZ_MAIN_EXE"
  fi

  if [ ! -f "$LAZ_CROSS_EXE" ]; then
    echo "[LOG] Téléchargement du second installateur (cross i386 win32)…"
    curl -L "$LAZ_CROSS_URL" -o "$LAZ_CROSS_EXE"
  else
    echo "Installateur cross déjà présent : $LAZ_CROSS_EXE"
  fi

  echo "=== Installation Lazarus / FPC (intervention manuelle requise) ==="
  echo "1) Lancement du premier installateur : $LAZ_MAIN_EXE"
  echo "   -> Suis l'assistant d'installation (Next, Next...) avec les options par défaut."
  
  # Tentative de lancer l'installateur de manière non-bloquante
  run_exe "$LAZ_MAIN_EXE"
  read -p "Quand le premier installateur est terminé, appuie sur Entrée pour continuer..."

  echo "2) Lancement du second installateur (cross i386 win32) : $LAZ_CROSS_EXE"
  echo "   -> Suis l'assistant et termine l'installation."

  run_exe "$LAZ_CROSS_EXE"
  read -p "Quand le second installateur est terminé, appuie sur Entrée pour continuer..."

  echo "Vérifie que Lazarus est bien installé (par défaut dans C:\\lazarus)."
else
  echo "Lazarus déjà installé, étape de téléchargement/installation ignorée."
fi

# --- Rappel pour compiler Cheat Engine ---
echo "=== Rappel compilation Cheat Engine ==="
echo "Chemin du projet : $CE_PATH"
echo "Étapes :"
echo "  - Lancer Lazarus EN TANT QU'ADMINISTRATEUR."
echo "  - Menu : Project -> Open Project..."
echo "  - Fichier : cheatengine.lpi dans : $CE_PATH"
echo "  - Puis : Run -> Build (ou SHIFT+F9)"

# Demander si l'utilisateur souhaite ouvrir le dossier du projet
read -p "Ouvrir le dossier du projet dans l'Explorateur Windows ? (o/n) " OPEN_EXP
if [[ "$OPEN_EXP" =~ ^[Oo]$ ]]; then
  run_exe "$CE_PATH"
fi

# Fin du script
echo "Script terminé."
echo "Log complet dans : $LOG_FILE"
read -p "Appuie sur Entrée pour fermer..."
