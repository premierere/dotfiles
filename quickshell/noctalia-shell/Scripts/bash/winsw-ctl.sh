#!/bin/sh
base="${XDG_RUNTIME_DIR:-/tmp}/noctalia-winsw"
cmd="$1"

case "$cmd" in
  release)
    [ -e "$base.armed" ] || exit 0
    rm -f "$base.armed"
    [ -p "$base.fifo" ] && printf 'confirm\n' > "$base.fifo"
    ;;
  next|prev|nextWorkspace|prevWorkspace|confirm|cancel)
    if [ "$cmd" = "confirm" ] || [ "$cmd" = "cancel" ]; then
      rm -f "$base.armed"
    else
      : > "$base.armed"
    fi
    if [ -p "$base.fifo" ]; then
      printf '%s\n' "$cmd" > "$base.fifo"
    else
      exec noctalia-shell ipc call windowSwitcher "$cmd"
    fi
    ;;
esac
