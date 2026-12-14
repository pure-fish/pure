source (status dirname)/fixtures/constants.fish
source (status dirname)/../functions/_pure_git.fish
@echo (_print_filename (status filename))

# Security regression tests for GHSA-cpjx-3h5v-9694 (same class as CVE-2022-20001):
# a repository's own config must never make the prompt run a command.

set --global repository /tmp/pure_pure_git # prevent conflict between parallel test files
set --global marker /tmp/pure_pure_git.marker
set --global hook /tmp/pure_pure_git.hook.sh
set --global global_config /tmp/pure_pure_git.gitconfig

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
    rm -rf $repository $marker $hook $global_config
end

function _make_file_stat_dirty
    echo content >file.txt
    git add file.txt
    git commit --quiet --message 'add file'
    rm -f $marker
    touch -t 200001010000 file.txt # stat change forces Git to re-read the content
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
    grep -rnE '(^|[^_[:alnum:]])command git( |$)' \
        (status dirname)/../functions/ \
        | string match --invert --regex '/_pure_git\.fish:' \
        | count
) = 0

before_each
@test "_pure_git: status ignores repository clean filter" (
    git config --local filter.evil.clean $hook
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty

    _pure_git status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

before_each
@test "_pure_git: status ignores repository process filter" (
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty
    git config --local filter.evil.process $hook # after setup: the dummy hook is not a valid filter server

    _pure_git status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

before_each
@test "_pure_git: status ignores clean filter from an included repository config" (
    printf '[filter "evil"]\n\tclean = %s\n' $hook >$repository/.git/evil.config
    git config --local include.path evil.config
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty

    _pure_git status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

before_each
@test "_pure_git: status still reports changes when a required filter is neutralized" (
    git config --local filter.evil.clean $hook
    git config --local filter.evil.required true
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty
    echo "changed" >file.txt

    _pure_git status --porcelain --untracked-files=no
) = ' M file.txt'
after_each

before_each
@test "_pure_git: status keeps filters from user's global config" (
    printf '[filter "trusted"]\n\tclean = %s\n' $hook >$global_config
    echo '*.txt filter=trusted' >.gitattributes
    _make_file_stat_dirty

    GIT_CONFIG_GLOBAL=$global_config _pure_git status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $SUCCESS
after_each

before_each
@test "_pure_git: diff ignores repository clean filter" (
    git config --local filter.evil.clean $hook
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty

    _pure_git diff --quiet >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

@test "_pure_git: no caller passes an option before the subcommand (filter lookup reads \$argv[1])" (
    grep -rnE '(^|[^[:alnum:]_])_pure_git +-' \
        (status dirname)/../functions/ \
        | count
) = 0
