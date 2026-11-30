#!/bin/bash
# Builds Subtitula with diagnostics (Release optimizations + DIAGNOSTICS flag) and runs the
# end-to-end checks with real models. Usage: Scripts/run-diagnostics.sh [audio-dir]
# Writes ~/Library/Logs/Subtitula/diagnostics.log. Needs `say` voices: Samantha (en_US) and any pt_BR voice.
set -euo pipefail
cd "$(dirname "$0")/.."

DERIVED="${SUBTITULA_DERIVED_DATA:-$HOME/Library/Developer/Xcode/DerivedData/Subtitula-diagnostics}"
AUDIO="${1:-${TMPDIR:-/tmp}/subtitula-audio}"
LOG="$HOME/Library/Logs/Subtitula/diagnostics.log"
APP="$DERIVED/Build/Products/Release/Subtitula.app"

echo "== build (Release + DIAGNOSTICS)"
xcodebuild -scheme Subtitula -configuration Release -derivedDataPath "$DERIVED" \
    -skipMacroValidation -skipPackagePluginValidation SUBTITULA_EXTRA_CONDITIONS=DIAGNOSTICS build -quiet

mkdir -p "$AUDIO"
[ -f "$AUDIO/en.aiff" ] || say -v Samantha -o "$AUDIO/en.aiff" "Good morning everyone. Let's review the quarterly numbers before the client meeting. I'd like each team to send me a short plan by Friday."
# Voice names are localized ("Portuguese (Brazil)" vs "Portugués (Brasil)"): look it up by locale.
PT_VOICE=$(say -v '?' | grep -m1 ' pt_BR ' | sed -E 's/ +pt_BR .*//')
[ -f "$AUDIO/pt.aiff" ] || say -v "${PT_VOICE:?no pt_BR voice installed}" -o "$AUDIO/pt.aiff" "Bom dia a todos. Precisamos terminar o relatório até amanhã."
[ -f "$AUDIO/talk.aiff" ] || say -v Samantha -r 185 -o "$AUDIO/talk.aiff" "So in today's video I want to show you how we built our home studio on a really tight budget, and honestly it was a lot easier than I expected, because most of the equipment we needed was already sitting in a closet somewhere, and the rest we found second hand online for almost nothing, so let's start with the desk, which is probably the most important piece."

run() {
    : > "$LOG"
    open -g -n -W "$APP" --args "$@"
    grep -E "CAPTION|SELFTEST|error" "$LOG" | cut -c24- || true
}

echo "== file: English"; run --selftest-file "$AUDIO/en.aiff"
echo "== file: Portuguese (Apple pack missing -> TranslateGemma fallback)"; run --selftest-file "$AUDIO/pt.aiff"
echo "== live: continuous speech, conversation pace"
run --selftest-live "$AUDIO/talk.aiff" > /dev/null
grep -E "SELFTEST" "$LOG" | cut -c24-
DURATION=$(afinfo "$AUDIO/talk.aiff" | awk '/estimated duration/{print $3}')
python3 Scripts/measure-lag.py "$LOG" "$DURATION"
