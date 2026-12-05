#!/bin/sh
set -eu

# tecnativa/docker-socket-proxy ships a HAProxy template that starts HAProxy as
# root (required to read the mounted Docker socket) and keeps /events open with
# `timeout server 0`. HAProxy warns about both on every boot. Patch the image's
# own template at runtime instead of vendoring it, so upstream ACL updates are
# preserved when the image is upgraded.

TEMPLATE=/usr/local/etc/haproxy/haproxy.cfg.template
ORIGINAL="${TEMPLATE}.orig"

# Keep a pristine copy so container restarts re-patch from the same source.
[ -f "$ORIGINAL" ] || cp "$TEMPLATE" "$ORIGINAL"

# Only add the global directives if upstream has not added them yet.
GLOBAL_PATCH=1
if grep -q '^[[:space:]]*user root' "$ORIGINAL" &&
   grep -q '^[[:space:]]*chroot ' "$ORIGINAL" &&
   grep -q '^[[:space:]]*hard-stop-after ' "$ORIGINAL"; then
	GLOBAL_PATCH=0
fi

awk -v global_patch="$GLOBAL_PATCH" '
  /^global$/ {
    print
    if (global_patch) {
      print "    user root"
      print "    chroot /"
      print "    hard-stop-after 5s"
    }
    next
  }
  /^[[:space:]]*server-state-file / { next }
  /^[[:space:]]*load-server-state-from-file / { next }
  /^backend docker-events$/ { in_events = 1; print; next }
  in_events && /^[^[:space:]]/ { in_events = 0 }
  in_events && /^[[:space:]]*timeout server 0$/ {
    print "    timeout server 1d"
    next
  }
  { print }
' "$ORIGINAL" > /tmp/haproxy.cfg.template.patched

cat /tmp/haproxy.cfg.template.patched > "$TEMPLATE"

# Hand off to the image entrypoint (BIND_CONFIG handling + haproxy -W -db).
exec /usr/local/bin/docker-entrypoint.sh "$@"
