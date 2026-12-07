#!/bin/bash
# P1 — Coleta em sessão gráfica isolada e headless (§3.2).
# Padrão GPU: cage (WLR_BACKENDS=headless WLR_RENDERER=gles2) + Xwayland + dbus-run-session + env -i.
# Fallback sem GPU: Xvfb :<N> (90–99 livre) + llvmpipe (sinalizado em state.json e relatórios).
# Nunca toca o desktop do usuário (trava anti-desktop obrigatória).
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
RUN_ID="${1:-$(date +%Y%m%d_%H%M%S)}"
RUN="$ROOT/qa/runs/$RUN_ID"
BACKEND="${QA_BACKEND:-cage}"
HOST_DISPLAY="${DISPLAY:-:0}"
mkdir -p "$RUN"/{shots,video,frames,logs,evidence}
TMP="$(mktemp -d /tmp/rot_qa_XXXX)"
mkdir -p "$TMP/rt" "$TMP/data"; chmod 700 "$TMP/rt"
XAUTH="$TMP/Xauthority"; touch "$XAUTH"
RAW="$TMP/raw.avi"
STATE_JSON="$RUN/state.json"

cleanup() {
  local rc=$?
  [ -n "${CHILD_PID:-}" ] && kill -TERM -"$CHILD_PID" 2>/dev/null || true
  [ -n "${XVFB_PID:-}" ] && kill -TERM "$XVFB_PID" 2>/dev/null || true
  [ -n "${FF_PID:-}" ] && kill -INT "$FF_PID" 2>/dev/null || true
  rm -rf "$TMP"
  exit $rc
}
trap cleanup EXIT INT TERM

update_state() {
  python3 - "$STATE_JSON" "$1" "$2" "$3" "$4" <<'PY'
import json, os, sys, time
p, fase, backend, gpu, extra = sys.argv[1:6]
d = json.load(open(p)) if os.path.exists(p) else {"run_id": os.path.basename(os.path.dirname(p)), "pids": {}}
d["fase"] = fase; d["backend"] = backend; d["gpu"] = (gpu == "true")
d["atualizado"] = time.strftime("%Y-%m-%dT%H:%M:%S")
if extra:
    d.update(json.loads(extra))
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
PY
}

: > "$RUN/logs/bridge_cmd.txt"
: > "$RUN/logs/actions.jsonl"

cat > "$TMP/inner.sh" <<EOF
#!/bin/bash
set -u
HOST_DISPLAY="$HOST_DISPLAY"
# Trava anti-desktop (§3.2.3)
if [ -z "\${DISPLAY:-}" ] || [ "\$DISPLAY" = "\$HOST_DISPLAY" ]; then
  echo "[ABORT] DISPLAY inválido ou igual ao host: '\${DISPLAY:-}' vs '\$HOST_DISPLAY'" >&2
  exit 91
fi
SOCK="/tmp/.X11-unix/X\${DISPLAY#:}"
if [ ! -S "\$SOCK" ]; then
  echo "[ABORT] Socket X11 da sessão não encontrado: \$SOCK" >&2
  exit 92
fi

export QA_RUN="$RUN" QA_CMD="$RUN/logs/bridge_cmd.txt" QA_STATE="$RUN/logs/state.json"
export QA_T0=\$(date +%s.%N)
export SDL_AUDIODRIVER=dummy
echo "\$DISPLAY" > "$RUN/logs/display.txt"
glxinfo -B 2>/dev/null | grep -E "renderer string|version string" > "$RUN/logs/glx.txt"

XDG_DATA_HOME="$TMP/data" godot --path "$ROOT" --windowed --resolution 1280x720 --audio-driver Dummy \\
  --write-movie "$RAW" --fixed-fps 30 --max-fps 30 --script res://qa/bin/qa_bridge.gd > "$RUN/logs/godot.log" 2>&1 &
GP=\$!
echo "\$GP" > "$RUN/logs/godot.pid"

python3 "$ROOT/qa/bin/explore.py" > "$RUN/logs/driver.log" 2>&1
for i in \$(seq 1 40); do kill -0 \$GP 2>/dev/null || break; sleep 0.5; done
kill \$GP 2>/dev/null || true
T1=\$(date +%s.%N)
python3 -c "import json;json.dump({'wall_s': \$T1-\$QA_T0, 'backend': '$BACKEND', 'display': '\$DISPLAY'}, open('$RUN/logs/session_meta.json','w'))"
EOF
chmod +x "$TMP/inner.sh"

GPU_OK="true"
update_state "P1_iniciando" "$BACKEND" "$GPU_OK" "{\"pids\":{\"session\":$$}}"
echo "[QA] run=$RUN_ID backend=$BACKEND host_display=$HOST_DISPLAY"

if [ "$BACKEND" = "cage" ]; then
  env -i PATH="$PATH" HOME="$HOME" LANG=C.UTF-8 XDG_RUNTIME_DIR="$TMP/rt" XAUTHORITY="$XAUTH" \
    WLR_BACKENDS=headless WLR_RENDERER=gles2 WLR_HEADLESS_OUTPUTS=1 WLR_NO_HARDWARE_CURSORS=1 \
    SDL_AUDIODRIVER=dummy \
    dbus-run-session -- cage -d -- "$TMP/inner.sh" > "$RUN/logs/display_server.log" 2>&1
  RC=$?
  if [ "$RC" -ne 0 ] || [ ! -s "$RAW" ]; then
    echo "[QA] cage falhou (rc=$RC); acionando fallback Xvfb (sem GPU)..." >&2
    BACKEND="xvfb"
    GPU_OK="false"
  fi
fi

if [ "$BACKEND" = "xvfb" ]; then
  GPU_OK="false"
  VNUM=""
  for n in $(seq 90 99); do
    if [ ! -e "/tmp/.X11-unix/X$n" ] && [ ! -e "/tmp/.X${n}-lock" ]; then VNUM=$n; break; fi
  done
  [ -z "$VNUM" ] && { echo "[ABORT] Nenhum display livre 90-99" >&2; exit 93; }
  Xvfb ":$VNUM" -screen 0 1280x720x24 -nolisten tcp > "$RUN/logs/display_server.log" 2>&1 &
  XVFB_PID=$!; sleep 1.5
  sed -i 's#--write-movie "[^"]*" --fixed-fps 30 --max-fps 30#--max-fps 30#' "$TMP/inner.sh"
  DISPLAY=":$VNUM" ffmpeg -y -loglevel error -f x11grab -framerate 30 -video_size 1280x720 -i ":$VNUM" \
    -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p "$RUN/video/session.mp4" &
  FF_PID=$!
  env -i PATH="$PATH" HOME="$HOME" LANG=C.UTF-8 DISPLAY=":$VNUM" XDG_RUNTIME_DIR="$TMP/rt" \
    XAUTHORITY="$XAUTH" SDL_AUDIODRIVER=dummy dbus-run-session -- "$TMP/inner.sh"
  kill -INT "$FF_PID" 2>/dev/null || true; wait "$FF_PID" 2>/dev/null || true
  kill "$XVFB_PID" 2>/dev/null || true
fi

if [ -f "$RAW" ]; then
  ffmpeg -y -loglevel error -i "$RAW" -vf "scale=1280:720,fps=30" -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p "$RUN/video/session.mp4"
fi
ffprobe -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate,nb_frames -show_entries format=duration -of json "$RUN/video/session.mp4" > "$RUN/logs/video_probe.json" 2>&1
echo "$RUN_ID" > "$ROOT/qa/runs/LATEST"
GLX_LINE="$(head -n 1 "$RUN/logs/glx.txt" 2>/dev/null || echo 'desconhecido')"
update_state "P1_captura_concluida" "$BACKEND" "$GPU_OK" "{\"renderer\":\"$(echo "$GLX_LINE" | sed 's/"/\\"/g')\"}"
echo "[QA] concluido: $RUN (backend=$BACKEND gpu=$GPU_OK)"
cat "$RUN/logs/video_probe.json"
tail -n 3 "$RUN/logs/driver.log"
