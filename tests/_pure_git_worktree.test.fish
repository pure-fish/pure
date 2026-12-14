source (status dirname)/fixtures/constants.fish
source (status dirname)/../functions/_pure_git.fish
source (status dirname)/../functions/_pure_git_worktree.fish
@echo (_print_filename (status filename))

# Security regression tests for GHSA-cpjx-3h5v-9694 (same class as CVE-2022-20001):
# a repository's own config must never make the prompt run a command.

set --global repository /tmp/pure_pure_git_worktree # prevent conflict between parallel test files
set --global marker /tmp/pure_pure_git_worktree.marker
set --global hook /tmp/pure_pure_git_worktree.hook.sh
set --global global_config /tmp/pure_pure_git_worktree.gitconfig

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
    touch -d 2000-01-01 file.txt # stat change forces Git to re-read the content
end


before_each
@test "_pure_git_worktree: ignores repository clean filter" (
    git config --local filter.evil.clean $hook
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty

    _pure_git_worktree status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

before_each
@test "_pure_git_worktree: ignores repository process filter" (
    git config --local filter.evil.process $hook
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty

    _pure_git_worktree status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

before_each
@test "_pure_git_worktree: ignores clean filter from an included repository config" (
    printf '[filter "evil"]\n\tclean = %s\n' $hook >$repository/.git/evil.config
    git config --local include.path evil.config
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty

    _pure_git_worktree status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $FAILURE
after_each

before_each
@test "_pure_git_worktree: still reports changes when a required filter is neutralized" (
    git config --local filter.evil.clean $hook
    git config --local filter.evil.required true
    echo '*.txt filter=evil' >.gitattributes
    _make_file_stat_dirty
    echo "changed" >file.txt

    _pure_git_worktree status --porcelain --untracked-files=no
) = ' M file.txt'
after_each

before_each
@test "_pure_git_worktree: keeps filters from user's global config" (
    printf '[filter "trusted"]\n\tclean = %s\n' $hook >$global_config
    echo '*.txt filter=trusted' >.gitattributes
    _make_file_stat_dirty

    GIT_CONFIG_GLOBAL=$global_config _pure_git_worktree status --porcelain >/dev/null 2>&1
    test -e $marker
) $status -eq $SUCCESS
after_each

@test "_pure_git_worktree: every worktree-reading git command goes through _pure_git_worktree" (
    grep --recursive --line-number --extended-regexp '\b(command git|_pure_git) +(status|diff|ls-files|add|stash|checkout)\b' \
        (status dirname)/../functions/ \
        | count
) = 0
