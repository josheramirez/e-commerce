#!/bin/sh
# Publishes only the functions of meta.js. Firebase asks for the secrets of all the functions of index.js, even of the ones
# that are not published, so this uses a copy that starts in meta.js.
# Use: functions/deploy-meta.sh [catalog|whatsapp]
set -eu
project=flutter-backend-808a3
source=$(cd "$(dirname "$0")" && pwd)
copy=$(mktemp -d)
trap 'rm -rf "$copy"' EXIT
mkdir "$copy/functions"
cp "$source"/*.js "$source"/*.json "$copy/functions/"
rm "$copy"/functions/*.test.js "$copy/functions/index.js"
[ ! -f "$source/.env.$project" ] || cp "$source/.env.$project" "$copy/functions/"
sed -i 's/"main": "index.js"/"main": "meta.js"/' "$copy/functions/package.json"
cp -r "$source/node_modules" "$copy/functions/"
echo '{"functions":{"source":"functions","ignore":["node_modules","*.log"]}}' > "$copy/firebase.json"
cd "$copy"
case "${1:-all}" in
  all) only=functions:catalog,functions:whatsapp ;;
  *) only="functions:$1" ;;
esac
firebase deploy --project "$project" --only "$only" --non-interactive
