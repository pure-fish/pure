source (status dirname)/fixtures/constants.fish
source (status dirname)/../functions/_pure_git.fish
@echo (_print_filename (status filename))

# Security regression tests for GHSA-cpjx-3h5v-9694 (same class as CVE-2022-20001):
# a repository's own config must never make the prompt run a command.

set --global repository /tmp/pure_pure_git # prevent conflict between parallel test files
set --global marker /tmp/pure_pure_git.marker
set --global hook /tmp/pure_pure_git.hook.sh

function before_each
    rm -rf $repository $marker
    mkdir -p $repository
    and cd $repository

    git init --quiet
    git config --local user.email "you@example.com"
    git config --local user.name "Your Name"

    # The hook leaves a marker file when Git executes it.
    printf '#!/bin/sh\ntouch %s\ncat\n' $marker >$hook
    chmod +x $hook
end

function after_each
    cd /tmp
    rm -rf $repository $marker $hook
end


before_each
@test "_pure_git: runs git commands" (
    _pure_git rev-parse --is-inside-work-tree
) = true
after_each

before_each
@test "_pure_git: ignores repository core.fsmonitor" (
    git config --local core.fsmonitor $hook

    _pure_git status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

@test "_pure_git: every prompt function calls git through _pure_git" (
    grep --recursive --line-number --extended-regexp '(^|[^_])\bcommand git\b' \
        (status dirname)/../functions/ \
        | string match --invert --regex '/_pure_git(_worktree)?\.fish:' \
        | count
) = 0
