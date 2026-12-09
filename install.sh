#!/usr/bin/env bash
# Qwen4-35B-A3B-BE GGUF: one-line installer for Linux and WSL2 (NVIDIA cards, 8 GB and up).
#   curl -fsSL https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.sh | bash
# Long-context setting instead of the fastest one:
#   curl -fsSL https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.sh | QWEN_MODE=long bash
#
# What it does: reads your card's memory and your PC RAM, downloads a tested llama.cpp CUDA build and the model
# (31.8 GB, resumable) into ~/qwen4-be, writes ~/qwen4-be/start.sh with the measured setting for your card, and starts it.
# Options (environment variables):
#   QWEN_MODE=fast|long   fastest setting (default) or the longest measured context
#   QWEN_DIR=path         install folder (default ~/qwen4-be)
#   QWEN_MODEL=path       use a GGUF you already downloaded
#   QWEN_PORT=8080        port for the OpenAI-compatible API
#   QWEN_NO_START=1       install only, don't start
set -euo pipefail

LLAMA_TAG="${LLAMA_TAG:-b13099}"            # the llama.cpp build these settings were tested with
REPO="BlackwellBoy/Qwen4-35B-A3B-BE-GGUF"
FILE="Qwen4-35B-A3B-BE-IQ4_XS.gguf"
DIR="${QWEN_DIR:-$HOME/qwen4-be}"
MODE="${QWEN_MODE:-fast}"
PORT="${QWEN_PORT:-8080}"

say() { printf '\033[1;35m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31mError:\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = Linux ] || die "this script is for Linux or WSL2. On Windows use install.ps1 (see the model card)."
[ "$(uname -m)" = x86_64 ] || die "only x86_64 is supported by this script."
command -v nvidia-smi >/dev/null || die "nvidia-smi not found. Install the NVIDIA driver first (on WSL2, the Windows driver is enough)."
for c in curl tar; do command -v $c >/dev/null || die "$c is needed (sudo apt install $c)."; done

# ---- detect hardware ----
VRAM=${QWEN_VRAM_MIB:-$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1 | tr -d ' ')}
GPU=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -1)
RAM=${QWEN_RAM_MIB:-$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo)}
CORES=$(lscpu -p=Core,Socket 2>/dev/null | grep -v '^#' | sort -u | wc -l); [ "$CORES" -ge 1 ] || CORES=$(nproc)
THREADS=$(( CORES * 3 / 4 )); [ "$THREADS" -ge 4 ] || THREADS=$CORES
say "Found $GPU with $VRAM MiB, $RAM MiB of RAM, $CORES CPU cores"

if   [ "$VRAM" -ge 15000 ]; then CARD=16
elif [ "$VRAM" -ge 11000 ]; then CARD=12
elif [ "$VRAM" -ge 7500 ];  then CARD=8
else die "this build needs a card with at least 8 GB."; fi
[ "$VRAM" -ge 20000 ] && say "Your card has more than 16 GB; using the measured 16 GB setting (safe, not tuned for your card)."
BIGRAM=0; [ "$RAM" -ge 28000 ] && BIGRAM=1
[ "$RAM" -ge 14000 ] || die "this build needs at least 16 GB of PC RAM."

# ---- pick the measured setting (see the tables on the model card) ----
case "$MODE:$CARD:$BIGRAM" in
  fast:16:1) CTX=131072; OFF="-cmoe --moe-cache-mib 7900"; NOTE="16 GB card, 32 GB RAM: ~73-76 tok/s, 128K context" ;;
  fast:16:0) CTX=131072; OFF="-ncmoe 21";                  NOTE="16 GB card, 16 GB RAM: ~54 tok/s, 128K context" ;;
  fast:12:1) CTX=65536;  OFF="-cmoe --moe-cache-mib 5700"; NOTE="12 GB card, 32 GB RAM: ~67 tok/s, 64K context" ;;
  fast:12:0) CTX=65536;  OFF="-ncmoe 26";                  NOTE="12 GB card, 16 GB RAM: ~50 tok/s, 64K context" ;;
  fast:8:1)  CTX=32768;  OFF="-cmoe --moe-cache-mib 2800"; NOTE="8 GB card, 32 GB RAM: ~47 tok/s, 32K context" ;;
  long:16:1) CTX=262144; OFF="-cmoe --moe-cache-mib 3900"; NOTE="16 GB card, 32 GB RAM: 256K context, ~53 tok/s" ;;
  long:12:1) CTX=131072; OFF="-cmoe --moe-cache-mib 3500"; NOTE="12 GB card, 32 GB RAM: 128K context, ~55 tok/s" ;;
  long:8:1)  CTX=65536;  OFF="-cmoe --moe-cache-mib 1500"; NOTE="8 GB card, 32 GB RAM: 64K context, ~35 tok/s" ;;
  *:8:0) die "an 8 GB card needs 32 GB of PC RAM for this model (the experts that don't fit on the card need about 14-17 GB)." ;;
  long:*:0) die "the long-context settings need 32 GB of PC RAM. Run without QWEN_MODE=long." ;;
  *) die "QWEN_MODE must be fast or long." ;;
esac
say "Setting: $NOTE"

mkdir -p "$DIR"; cd "$DIR"

# ---- llama.cpp (prebuilt CUDA build) ----
LDIR="$DIR/llama-$LLAMA_TAG"
if [ ! -x "$LDIR/llama-server" ]; then
  say "Downloading llama.cpp $LLAMA_TAG (CUDA 12.8 build, about 0.8 GB with the CUDA runtime)"
  U="https://github.com/ggml-org/llama.cpp/releases/download/$LLAMA_TAG"
  curl -fL --retry 3 -o llama.tgz "$U/llama-$LLAMA_TAG-bin-ubuntu-cuda-12.8-x64.tar.gz"
  curl -fL --retry 3 -o cudart.tgz "$U/cudart-llama-$LLAMA_TAG-bin-ubuntu-cuda-12.8-x64.tar.gz"
  rm -rf "$LDIR.tmp"; mkdir -p "$LDIR.tmp"
  tar xzf llama.tgz -C "$LDIR.tmp" --strip-components=1
  tar xzf cudart.tgz -C "$LDIR.tmp" --strip-components=1
  rm -f llama.tgz cudart.tgz; rm -rf "$LDIR"; mv "$LDIR.tmp" "$LDIR"
fi

# ---- model ----
MODEL="${QWEN_MODEL:-$DIR/$FILE}"
if [ ! -f "$MODEL" ] || [ -f "$MODEL.part" ]; then
  say "Downloading the model (31.8 GB; if it stops, run the same command again and it resumes)"
  curl -fL --retry 5 -C - -o "$MODEL.part" "https://huggingface.co/$REPO/resolve/main/$FILE" || true
  [ "$(stat -c %s "$MODEL.part" 2>/dev/null || echo 0)" -eq 31783244032 ] || die "download incomplete; run the command again to resume."
  mv "$MODEL.part" "$MODEL"
fi

# ---- launcher ----
cat > "$DIR/start.sh" <<EOF
#!/usr/bin/env bash
# $NOTE
export LD_LIBRARY_PATH="$LDIR:\${LD_LIBRARY_PATH:-}"
exec "$LDIR/llama-server" -m "$MODEL" --jinja -ngl 99 $OFF -c $CTX -fa on -ctk q8_0 -ctv q8_0 \\
  -ub 2048 -b 2048 -t $THREADS --host 127.0.0.1 --port $PORT "\$@"
EOF
chmod +x "$DIR/start.sh"
say "Installed. Start it any time with: $DIR/start.sh"
say "Chat in your browser at http://127.0.0.1:$PORT  (OpenAI-compatible API at http://127.0.0.1:$PORT/v1)"
say "If your card also drives your monitors and it runs out of memory, lower --moe-cache-mib by 500-1000 (or raise -ncmoe by 1-2) in start.sh."
[ "${QWEN_NO_START:-0}" = 1 ] && exit 0
exec "$DIR/start.sh"
