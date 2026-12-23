#!/usr/bin/env bash
# Installazione NixOS da live ISO in un solo comando.
# Uso: sudo ./install.sh <host> [--disk /dev/sdX] [--yes] [--sops-key FILE] [--no-copy-repo]
# Host: rog | nitro | gerry | vm
set -euo pipefail

usage() {
  cat <<'EOF'
Uso: sudo ./install.sh <host> [opzioni]

Host:
  rog | nitro | gerry | vm

Opzioni:
  --disk /dev/XXX     disco da cancellare (default: rilevato automaticamente)
  --yes, -y           non chiede conferma prima di cancellare il disco
  --sops-key FILE     file con la chiave age dell'host (obbligatorio per nitro e gerry)
  --no-copy-repo      non copia il repo in /home/pasquale/nixos
  -h, --help          mostra questo aiuto
EOF
}

HOST=""
DISK=""
ASSUME_YES=0
SOPS_KEY=""
COPY_REPO=1

while [ $# -gt 0 ]; do
  case "$1" in
    rog | nitro | gerry | vm)
      HOST="$1"
      shift
      ;;
    --disk)
      DISK="${2:-}"
      shift 2
      ;;
    --yes | -y)
      ASSUME_YES=1
      shift
      ;;
    --sops-key)
      SOPS_KEY="${2:-}"
      shift 2
      ;;
    --no-copy-repo)
      COPY_REPO=0
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "Argomento sconosciuto: $1" >&2
      usage
      exit 1
      ;;
  esac
done

if [ -z "$HOST" ]; then
  usage
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"

SUBS="https://cache.lantian.pub/lantian"
KEYS="lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
NIX_OPTS=(
  --option extra-substituters "$SUBS"
  --option extra-trusted-public-keys "$KEYS"
)

if [ "$(id -u)" -ne 0 ]; then
  echo "ERRORE: esegui lo script come root: sudo ./install.sh $HOST ..." >&2
  exit 1
fi

if [ ! -f "hosts/$HOST/default.nix" ]; then
  echo "ERRORE: host sconosciuto: $HOST" >&2
  exit 1
fi

# Limine parte solo in UEFI.
if [ ! -d /sys/firmware/efi/efivars ]; then
  echo "ERRORE: la live non è avviata in modalità UEFI." >&2
  echo "Imposta il firmware su UEFI/OVMF (Secure Boot disattivato) e riavvia la live." >&2
  exit 1
fi

# Chiave sops: controllo prima di cancellare il disco.
case "$HOST" in
  nitro | gerry)
    if [ -z "$SOPS_KEY" ] || [ ! -f "$SOPS_KEY" ]; then
      echo "ERRORE: per $HOST serve la chiave age dell'host." >&2
      echo "Metti la chiave (riga AGE-SECRET-KEY-...) in un file e rilancia con:" >&2
      echo "  sudo ./install.sh $HOST --sops-key /percorso/chiave.txt" >&2
      exit 1
    fi
    ;;
esac

# Rileva il disco: usa il default dell'host se esiste, altrimenti cerca un
# solo disco non rimovibile (esclude la chiavetta USB della live).
DEFAULT_DISK="/dev/nvme0n1"
if [ "$HOST" = "vm" ]; then
  DEFAULT_DISK="/dev/vda"
fi

if [ -z "$DISK" ]; then
  if [ -b "$DEFAULT_DISK" ]; then
    DISK="$DEFAULT_DISK"
  else
    mapfile -t disks < <(
      lsblk -dnpo NAME,TYPE,RM | awk '$2 == "disk" && $3 == "0" { print $1 }'
    )
    if [ "${#disks[@]}" -eq 0 ]; then
      mapfile -t disks < <(lsblk -dnpo NAME,TYPE | awk '$2 == "disk" { print $1 }')
    fi

    if [ "${#disks[@]}" -eq 0 ]; then
      echo "ERRORE: nessun disco trovato." >&2
      exit 1
    elif [ "${#disks[@]}" -eq 1 ]; then
      DISK="${disks[0]}"
    else
      echo "Dischi trovati:"
      PS3="Scegli il disco da cancellare: "
      select d in "${disks[@]}"; do
        if [ -n "${d:-}" ]; then
          DISK="$d"
          break
        fi
      done
    fi
  fi
fi

if [ ! -b "$DISK" ]; then
  echo "ERRORE: $DISK non è un disco a blocchi." >&2
  exit 1
fi

# Imposta il disco nel file dell'host (my.disko.device).
HOST_FILE="hosts/$HOST/default.nix"
if ! grep -q 'disko\.device =' "$HOST_FILE"; then
  sed -i "0,/^  my = {/s||  my = {\n    disko.device = \"$DISK\";|" "$HOST_FILE"
fi
sed -i "s|disko\.device = \"[^\"]*\";|disko.device = \"$DISK\";|" "$HOST_FILE"

echo "Host:  $HOST"
echo "Disco: $DISK ($(lsblk -dn -o SIZE,MODEL "$DISK" 2>/dev/null | xargs))"
echo "ATTENZIONE: il disco verrà cancellato e ripartizionato."

if [ "$ASSUME_YES" -ne 1 ]; then
  read -r -p "Scrivi YES per continuare: " answer
  if [ "$answer" != "YES" ]; then
    echo "Annullato."
    exit 1
  fi
fi

echo "==> Partiziono e monto con disko..."
nix --extra-experimental-features "nix-command flakes" "${NIX_OPTS[@]}" run github:nix-community/disko -- \
  --mode disko --flake ".#$HOST"

for mountpoint in /mnt /mnt/boot /mnt/home /mnt/nix; do
  if ! mountpoint -q "$mountpoint"; then
    echo "ERRORE: $mountpoint non è montato." >&2
    exit 1
  fi
done

if [ -n "$SOPS_KEY" ]; then
  echo "==> Copio la chiave age dell'host..."
  install -d -m 700 /mnt/var/lib/sops-nix
  install -m 600 "$SOPS_KEY" /mnt/var/lib/sops-nix/key.txt
fi

echo "==> Installo NixOS (scarica dalla cache, può richiedere tempo)..."
nixos-install --flake ".#$HOST" --root /mnt "${NIX_OPTS[@]}"

if [ "$COPY_REPO" -eq 1 ]; then
  echo "==> Copio il repo in /mnt/home/pasquale/nixos..."
  install -d /mnt/home/pasquale/nixos
  cp -a . /mnt/home/pasquale/nixos/
  nixos-enter --root /mnt -c 'chown -R pasquale:users /home/pasquale/nixos'
fi

echo
echo "Installazione completata per $HOST."
echo "Rimuovi la ISO e riavvia: sudo reboot"
echo "Poi accedi come pasquale e cambia la password con: passwd"
