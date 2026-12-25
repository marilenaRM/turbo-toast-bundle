#!/bin/sh
# Installs the bundle in a fresh Symfony + AssetMapper app, the way a user would,
# and checks that its Stimulus controllers and stylesheet are wired with no
# manual step. The unit tests cannot see this: it depends on Flex, StimulusBundle
# and AssetMapper all recognizing the package.
#
# Usage: SYMFONY='7.4.*' UX=2 sh tests/install/smoke.sh
set -eu

SYMFONY="${SYMFONY:-7.4.*}"
UX="${UX:-2}"
PACKAGE=marilenarm/turbo-toast-bundle
bundle=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fail() {
    echo "INSTALL FAILED (Symfony $SYMFONY / UX $UX): $1" >&2
    exit 1
}

composer create-project --no-interaction --no-progress --quiet "symfony/skeleton:$SYMFONY" "$work/app"
cd "$work/app"

composer require --no-interaction --no-progress --quiet \
    symfony/asset-mapper symfony/asset symfony/twig-bundle \
    "symfony/stimulus-bundle:^$UX.0" "symfony/ux-turbo:^$UX.0"

# A copy, not a symlink: closer to what Packagist delivers.
composer config repositories.bundle \
    "{\"type\": \"path\", \"url\": \"$bundle\", \"options\": {\"symlink\": false, \"versions\": {\"$PACKAGE\": \"99.0.0\"}}}"
composer require --no-interaction --no-progress --quiet "$PACKAGE:99.0.0"

grep -q "\"@$PACKAGE\"" assets/controllers.json \
    || fail "Flex did not add the controllers to assets/controllers.json"

{ echo "@import '../../vendor/$PACKAGE/assets/styles/toast.css';"; cat assets/styles/app.css; } > "$work/app.css"
mv "$work/app.css" assets/styles/app.css

php bin/console asset-map:compile --no-interaction > "$work/compile.log" 2>&1 \
    || { cat "$work/compile.log" >&2; fail "asset-map:compile"; }

for controller in toast toast-container; do
    grep -rqE "[\"']marilenarm--turbo-toast--$controller[\"']" public/assets/@symfony/stimulus-bundle \
        || fail "the $controller controller is not registered under its documented identifier"
done

grep -rqE "@import [\"'][^\"']*turbo-toast-bundle/styles/toast-[^\"']+\.css" public/assets/styles \
    || fail "the stylesheet import was not resolved"

echo "OK  Symfony $SYMFONY / UX $UX: controllers and stylesheet wired"
