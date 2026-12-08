#!/bin/sh
# Put the MC engine launcher into a ToshLLM app as its bundled engine: APP/Contents/Resources/bin/llama-server.
# ToshLLM's "Bundled" engine is that path, so the launcher then picks QEmac, PolyStrata-mc or llama-mc per model.
# Nothing of ToshLLM itself changes. Run it after make-app.sh (which leaves bin/ empty without bundled engines), or on an
# installed app:
#   helpers/engine-launcher/package.sh                          -> dist/ToshLLM.app
#   helpers/engine-launcher/package.sh /Applications/ToshLLM.app
# Whatever is at bin/llama-server already (a llama.cpp binary, a link to llama-server-mc) is kept as
# bin/llama-server.before-launcher, unless it is an earlier copy of this launcher.
set -eu
here=$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)
app=${1:-$here/../../dist/ToshLLM.app}
[ -d "$app/Contents/Resources" ] || { echo "package.sh: $app is not an app bundle (build it with make-app.sh)" >&2; exit 1; }
bin="$app/Contents/Resources/bin"
mkdir -p "$bin"
target="$bin/llama-server"
if [ -e "$target" ] || [ -L "$target" ]; then
    if [ -f "$target" ] && [ ! -L "$target" ] && grep -q "TOSH_ENGINE_HANDED_BACK_FROM" "$target" 2>/dev/null; then
        :   # an earlier copy of the launcher: replaced
    else
        rm -rf "$bin/llama-server.before-launcher"
        mv "$target" "$bin/llama-server.before-launcher"
        echo "kept the previous bin/llama-server as bin/llama-server.before-launcher"
    fi
fi
install -m 755 "$here/llama-server" "$target"
echo "installed the MC engine launcher as $target"
echo "In ToshLLM: Settings > Advanced > Inference engine = Bundled (official) uses it."
