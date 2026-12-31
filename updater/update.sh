#!/bin/sh
set -eu

shell_quote() {
  printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\"'\"'/g")"
}

if [ "$#" -ne 10 ] || [ "$1" != "install" ]; then
  echo "Usage: update.sh install URL SHA256 SIGSTORE_BUNDLE FILE TARGET CACHE PARENT_PID IDENTITY_REGEX EXPECTED_TAG" >&2
  exit 2
fi

URL=$2
EXPECTED_SHA=$3
SIGSTORE_BUNDLE=$4
FILE_NAME=$5
TARGET_EXE=$6
CACHE_DIR=$7
PARENT_PID=$8
IDENTITY_REGEX=$9
EXPECTED_TAG=${10}

case "$URL" in
  "https://github.com/starhollow2008/FloodBox/releases/download/$EXPECTED_TAG/$FILE_NAME"|"https://github.com/starhollow2008/Flood-box/releases/download/$EXPECTED_TAG/$FILE_NAME"|"https://github.com/FloodBoxApp/FloodBox/releases/download/$EXPECTED_TAG/$FILE_NAME") ;;
  *) echo "Update URL is not a Flood Box release asset." >&2; exit 2 ;;
esac
case "$EXPECTED_TAG" in
  stable-test-latest|nightly-latest) ;;
  *) echo "Unsupported update release tag." >&2; exit 2 ;;
esac
case "$SIGSTORE_BUNDLE" in
  "$URL.sigstore.json") ;;
  *) echo "Update signature URL does not match the release asset." >&2; exit 2 ;;
esac
case "$URL" in
  *'?'*|*'#'*|*'@'*) echo "Update URL contains unsupported components." >&2; exit 2 ;;
esac
case "$EXPECTED_SHA" in
  *[!0123456789abcdefABCDEF]*|'') echo "Invalid update digest." >&2; exit 2 ;;
esac
[ "${#EXPECTED_SHA}" -eq 64 ] || { echo "Invalid update digest length." >&2; exit 2; }
case "$FILE_NAME" in
  Flood-Box-*-macos-arm64.zip|Flood-Box-*-linux-x64.zip) ;;
  *) echo "Unsupported update package filename." >&2; exit 2 ;;
esac
case "$FILE_NAME" in
  *'/'*|*'\\'*|*'..'*|*[!A-Za-z0-9._-]*) echo "Unsafe update filename." >&2; exit 2 ;;
esac

mkdir -p "$CACHE_DIR"
ARCHIVE="$CACHE_DIR/$FILE_NAME"
STAGE="$CACHE_DIR/stage-$$"
curl --fail --location --proto '=https' --proto-redir '=https' --silent --show-error --retry 2 --max-time 180 --output "$ARCHIVE" "$URL"

if command -v shasum >/dev/null 2>&1; then
  ACTUAL_SHA=$(shasum -a 256 "$ARCHIVE" | awk '{print $1}')
elif command -v sha256sum >/dev/null 2>&1; then
  ACTUAL_SHA=$(sha256sum "$ARCHIVE" | awk '{print $1}')
else
  echo "No SHA-256 utility is available on this system." >&2
  exit 1
fi
[ "$(printf '%s' "$ACTUAL_SHA" | tr 'A-F' 'a-f')" = "$(printf '%s' "$EXPECTED_SHA" | tr 'A-F' 'a-f')" ] || {
  echo "The downloaded package failed its SHA-256 check." >&2
  exit 1
}

BUNDLE="$ARCHIVE.sigstore.json"
curl --fail --location --proto '=https' --proto-redir '=https' --silent --show-error --retry 2 --max-time 60 --output "$BUNDLE" "$SIGSTORE_BUNDLE"
SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd)
VERIFIER="$SCRIPT_DIR/sigstore-verify"
[ -x "$VERIFIER" ] || { echo "The bundled Sigstore verifier is missing." >&2; exit 1; }
"$VERIFIER" --bundle "$BUNDLE" --artifact "$ARCHIVE" --identity-regex "$IDENTITY_REGEX"

rm -rf "$STAGE"
mkdir -p "$STAGE"
unzip -q "$ARCHIVE" -d "$STAGE"

case "$(uname -s)" in
  Darwin)
    CURRENT_APP=$(cd "$(dirname "$TARGET_EXE")/../.." && pwd)
    CURRENT_PARENT=$(dirname "$CURRENT_APP")
    NEW_APP=
    for candidate in "$STAGE"/*.app; do
      [ -d "$candidate" ] || continue
      NEW_APP=$candidate
      break
    done
    [ -n "$NEW_APP" ] || { echo "The update ZIP does not contain a macOS app bundle." >&2; exit 1; }
    [ -x "$NEW_APP/Contents/MacOS/flood-box" ] || { echo "The updated app executable is missing." >&2; exit 1; }
    NEW_APP_PATH="$CURRENT_PARENT/$(basename "$NEW_APP")"
    CURRENT_BACKUP="${CURRENT_APP}.previous"
    NEW_BACKUP="${NEW_APP_PATH}.previous"
    APPLY_SCRIPT="/tmp/flood-box-update-apply-$$.sh"
    {
      printf '#!/bin/sh\nset -eu\n'
      printf 'CURRENT_APP=%s\n' "$(shell_quote "$CURRENT_APP")"
      printf 'NEW_APP=%s\n' "$(shell_quote "$NEW_APP")"
      printf 'NEW_APP_PATH=%s\n' "$(shell_quote "$NEW_APP_PATH")"
      printf 'CURRENT_BACKUP=%s\n' "$(shell_quote "$CURRENT_BACKUP")"
      printf 'NEW_BACKUP=%s\n' "$(shell_quote "$NEW_BACKUP")"
      cat <<'APPLY_SCRIPT_BODY'
case "$1" in
  apply)
    rm -rf "$CURRENT_BACKUP" "$NEW_BACKUP"
    if ! mv "$CURRENT_APP" "$CURRENT_BACKUP"; then exit 1; fi
    if [ "$NEW_APP_PATH" != "$CURRENT_APP" ] && [ -e "$NEW_APP_PATH" ]; then
      if ! mv "$NEW_APP_PATH" "$NEW_BACKUP"; then
        mv "$CURRENT_BACKUP" "$CURRENT_APP"
        exit 1
      fi
    fi
    if ! mv "$NEW_APP" "$NEW_APP_PATH"; then
      if [ -e "$NEW_BACKUP" ]; then mv "$NEW_BACKUP" "$NEW_APP_PATH"; fi
      mv "$CURRENT_BACKUP" "$CURRENT_APP"
      exit 1
    fi
    ;;
  rollback)
    rm -rf "$NEW_APP_PATH"
    if [ "$NEW_APP_PATH" != "$CURRENT_APP" ] && [ -e "$NEW_BACKUP" ]; then mv "$NEW_BACKUP" "$NEW_APP_PATH"; fi
    if [ -e "$CURRENT_BACKUP" ]; then mv "$CURRENT_BACKUP" "$CURRENT_APP"; fi
    ;;
  *) exit 2 ;;
esac
APPLY_SCRIPT_BODY
    } > "$APPLY_SCRIPT"
    chmod 700 "$APPLY_SCRIPT"
    (
      while kill -0 "$PARENT_PID" 2>/dev/null; do sleep 0.25; done
      if [ -w "$CURRENT_PARENT" ]; then
        if ! /bin/sh "$APPLY_SCRIPT" apply; then
          open -a "$CURRENT_APP"
          exit 1
        fi
      else
        if ! osascript -e "do shell script \"/bin/sh $APPLY_SCRIPT apply\" with administrator privileges"; then
          open -a "$CURRENT_APP"
          exit 1
        fi
      fi
      if open -a "$NEW_APP_PATH"; then
        rm -f "$APPLY_SCRIPT"
        exit 0
      fi
      if [ -w "$CURRENT_PARENT" ]; then
        /bin/sh "$APPLY_SCRIPT" rollback
      else
        osascript -e "do shell script \"/bin/sh $APPLY_SCRIPT rollback\" with administrator privileges"
      fi
      open -a "$CURRENT_APP"
      rm -f "$APPLY_SCRIPT"
      exit 1
    ) >/dev/null 2>&1 </dev/null &
    ;;
  Linux)
    NEW_EXE=$(find "$STAGE" -maxdepth 2 -type f -name 'flood-box' -print -quit)
    [ -n "$NEW_EXE" ] || { echo "The update ZIP does not contain the Linux executable." >&2; exit 1; }
    (
      while kill -0 "$PARENT_PID" 2>/dev/null; do sleep 0.25; done
      cp "$TARGET_EXE" "$TARGET_EXE.previous"
      cp "$NEW_EXE" "$TARGET_EXE.new"
      chmod 755 "$TARGET_EXE.new"
      mv "$TARGET_EXE.new" "$TARGET_EXE"
      "$TARGET_EXE" >/dev/null 2>&1 &
    ) >/dev/null 2>&1 </dev/null &
    ;;
  *) echo "Unsupported operating system." >&2; exit 1 ;;
esac

exit 0
