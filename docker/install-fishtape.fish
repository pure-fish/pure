#!/usr/bin/env fish
# Replace the Fishtape bundled in the base image with the version pinned by pure.
# usage: fish docker/install-fishtape.fish <version>

set --local fishtape_version $argv[1]
if test -z "$fishtape_version"
    echo "usage: install-fishtape.fish <version>" >&2
    exit 2
end

# Base images register Fishtape as `jorgebucaran/fishtape` or `jorgebucaran/fishtape@<version>`
set --local bundled (fisher list jorgebucaran/fishtape)
if set --query bundled[1]
    fisher remove $bundled >/dev/null
end

fisher install jorgebucaran/fishtape@$fishtape_version >/dev/null || exit 1

set --local installed (fishtape --version)
if ! string match --quiet -- "*version $fishtape_version" $installed
    echo "install-fishtape: expected Fishtape $fishtape_version, got \"$installed\"" >&2
    exit 1
end
echo "Installed $installed"
