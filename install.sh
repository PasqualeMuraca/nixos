#!/usr/bin/env bash
# Installazione NixOS da live ISO in un solo comando.
# Uso: sudo ./install.sh <host> [--disk /dev/sdX ...] [--yes] [--sops-key FILE] [--no-copy-repo]
# Host: rog | nitro | gerry | vm
set -euo pipefail

usage() {
  cat <<'EOF'
Uso: sudo ./install.sh <host> [opzioni]

Host:
  rog | nitro | gerry | vm

Opzioni:
  --disk /dev/XXX     disco da cancellare; ripetibile per host con più dischi
                      (es. rog: --disk /dev/nvme0n1 --disk /dev/sda).
                      Default: i dispositivi configurati in hosts/<host>/disko.nix
  --yes, -y           non chiede conferma prima di cancellare i dischi
  --sops-key FILE     file con la chiave age dell'host (obbligatorio per nitro e gerry)
  --no-copy-repo      non copia il repo in /home/pasquale/nixos
  -h, --help          mostra questo aiuto
EOF
}

HOST=""
declare -a DISKS=()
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
      if [ $# -lt 2 ] || [ -z "$2" ]; then
        echo "ERRORE: --disk richiede un dispositivo (es. /dev/nvme0n1)." >&2
        exit 1
      fi
      DISKS+=("$2")
      shift 2
      ;;
    --yes | -y)
      ASSUME_YES=1
      shift
      ;;
    --sops-key)
      if [ $# -lt 2 ] || [ -z "$2" ]; then
        echo "ERRORE: --sops-key richiede un file." >&2
        exit 1
      fi
      SOPS_KEY="$2"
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

# Rendi assoluto il percorso della chiave sops prima di cambiare directory.
if [ -n "$SOPS_KEY" ] && [ "${SOPS_KEY#/}" = "$SOPS_KEY" ]; then
  SOPS_KEY="$PWD/$SOPS_KEY"
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"

# La chiave sops non deve stare nel repo: verrebbe copiata nel sistema.
if [ -n "$SOPS_KEY" ]; then
  case "$SOPS_KEY" in
    "$REPO_DIR"/*)
      echo "ERRORE: la chiave sops non deve stare dentro il repo ($REPO_DIR)." >&2
      echo "Spostala fuori dal repo e rilancia con --sops-key /percorso/chiave.txt." >&2
      exit 1
      ;;
  esac
fi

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

DISKO_FILE="hosts/$HOST/disko.nix"
if [ ! -f "$DISKO_FILE" ]; then
  echo "ERRORE: manca $DISKO_FILE." >&2
  exit 1
fi

# Limine parte solo in UEFI.
if [ ! -d /sys/firmware/efi/efivars ]; then
  echo "ERRORE: la live non è avviata in modalità UEFI." >&2
  echo "Imposta il firmware su UEFI/OVMF (Secure Boot disattivato) e riavvia la live." >&2
  exit 1
fi

# Limine non è firmato: con Secure Boot attivo il sistema non parte.
SECUREBOOT_FILE="/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c"
if [ -f "$SECUREBOOT_FILE" ] && [ "$(od -An -t u1 -j 4 -N 1 "$SECUREBOOT_FILE" | tr -d '[:space:]')" = "1" ]; then
  echo "ERRORE: Secure Boot è attivo. Disattivalo nel firmware (Limine non è firmato) e riavvia la live." >&2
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

# Dispositivi configurati nel disko.nix dell'host, nell'ordine del file.
mapfile -t CONFIGURED_DISKS < <(sed -n 's/^[[:space:]]*device = "\([^"]*\)";.*/\1/p' "$DISKO_FILE")
if [ "${#CONFIGURED_DISKS[@]}" -eq 0 ]; then
  echo "ERRORE: nessun dispositivo trovato in $DISKO_FILE." >&2
  exit 1
fi

if [ "${#DISKS[@]}" -gt 0 ]; then
  # Se l'utente passa --disk, deve passarne uno per ogni disco configurato.
  if [ "${#DISKS[@]}" -ne "${#CONFIGURED_DISKS[@]}" ]; then
    echo "ERRORE: $HOST ha ${#CONFIGURED_DISKS[@]} dischi configurati in $DISKO_FILE," >&2
    echo "ma sono state passate ${#DISKS[@]} opzioni --disk." >&2
    echo "Passa un --disk per ogni disco, nello stesso ordine di $DISKO_FILE." >&2
    exit 1
  fi
elif [ "${#CONFIGURED_DISKS[@]}" -eq 1 ]; then
  # Host con un solo disco: usa il configurato se esiste, altrimenti rilevalo.
  if [ -b "${CONFIGURED_DISKS[0]}" ]; then
    DISKS=("${CONFIGURED_DISKS[0]}")
  else
    mapfile -t found < <(
      lsblk -dnpo NAME,TYPE,RM | awk '$2 == "disk" && $3 == "0" { print $1 }'
    )
    if [ "${#found[@]}" -eq 0 ]; then
      mapfile -t found < <(lsblk -dnpo NAME,TYPE | awk '$2 == "disk" { print $1 }')
    fi

    if [ "${#found[@]}" -eq 0 ]; then
      echo "ERRORE: nessun disco trovato." >&2
      exit 1
    elif [ "${#found[@]}" -eq 1 ]; then
      DISKS=("${found[0]}")
    else
      echo "Dischi trovati:"
      PS3="Scegli il disco da cancellare: "
      select d in "${found[@]}"; do
        if [ -n "${d:-}" ]; then
          DISKS=("$d")
          break
        fi
      done
    fi
  fi
else
  # Host con più dischi: tutti quelli configurati devono esistere.
  for d in "${CONFIGURED_DISKS[@]}"; do
    if [ ! -b "$d" ]; then
      echo "ERRORE: il disco configurato $d in $DISKO_FILE non esiste." >&2
      echo "Controlla con lsblk e correggi $DISKO_FILE, oppure passa" >&2
      echo "${#CONFIGURED_DISKS[@]} opzioni --disk nell'ordine configurato." >&2
      exit 1
    fi
  done
  DISKS=("${CONFIGURED_DISKS[@]}")
fi

# Ogni dispositivo scelto deve essere un disco intero, non una partizione.
for d in "${DISKS[@]}"; do
  if [ ! -b "$d" ]; then
    echo "ERRORE: $d non è un dispositivo a blocchi." >&2
    exit 1
  fi
  disk_type="$(lsblk -dnpo TYPE "$d" 2>/dev/null | head -n1)"
  if [ "$disk_type" != "disk" ]; then
    echo "ERRORE: $d non è un disco intero (tipo: ${disk_type:-sconosciuto})." >&2
    echo "Passa il disco completo, non una partizione." >&2
    exit 1
  fi
done

echo "Host:  $HOST"
for d in "${DISKS[@]}"; do
  echo "Disco: $d ($(lsblk -dn -o SIZE,MODEL "$d" 2>/dev/null | xargs))"
done
echo "ATTENZIONE: i dischi verranno cancellati e ripartizionati."

if [ "$ASSUME_YES" -ne 1 ]; then
  read -r -p "Scrivi YES per continuare: " answer
  if [ "$answer" != "YES" ]; then
    echo "Annullato."
    exit 1
  fi
fi

# Aggiorna i device in hosts/<host>/disko.nix solo se diversi da quelli scelti.
needs_update=0
for i in "${!DISKS[@]}"; do
  if [ "${DISKS[$i]}" != "${CONFIGURED_DISKS[$i]}" ]; then
    needs_update=1
    break
  fi
done

if [ "$needs_update" -eq 1 ]; then
  echo "==> Aggiorno i dispositivi in $DISKO_FILE..."
  tmp="$(mktemp)"
  i=0
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" =~ ^[[:space:]]*device[[:space:]]*= ]]; then
      if [ "$i" -ge "${#DISKS[@]}" ]; then
        echo "ERRORE: troppe righe device in $DISKO_FILE." >&2
        rm -f "$tmp"
        exit 1
      fi
      line="$(printf '%s\n' "$line" | sed "s|\"[^\"]*\"|\"${DISKS[$i]}\"|")"
      i=$((i + 1))
    fi
    printf '%s\n' "$line" >> "$tmp"
  done < "$DISKO_FILE"
  if [ "$i" -ne "${#DISKS[@]}" ]; then
    echo "ERRORE: aggiornamento di $DISKO_FILE non riuscito." >&2
    rm -f "$tmp"
    exit 1
  fi
  cat "$tmp" > "$DISKO_FILE"
  rm -f "$tmp"
fi

echo "==> Partiziono e monto con disko..."
nix --extra-experimental-features "nix-command flakes" "${NIX_OPTS[@]}" run github:nix-community/disko -- \
  --mode disko --flake ".#$HOST"

MOUNTPOINTS=(/mnt /mnt/boot /mnt/home /mnt/nix /mnt/.snapshots)
if grep -q 'mountpoint = "/data"' "$DISKO_FILE"; then
  MOUNTPOINTS+=(/mnt/data)
fi

for mountpoint in "${MOUNTPOINTS[@]}"; do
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
