source (status dirname)/fixtures/constants.fish
source (status dirname)/mocks/spectra.fish
source (status dirname)/../functions/_pure_prompt_git_dirty.fish
source (status dirname)/../functions/_pure_git.fish
source (status dirname)/../functions/_pure_git_worktree.fish
@echo (_print_filename (status filename))


function before_each
    mkdir -p /tmp/pure_pure_prompt_git_dirty # prevent conflict between parallel test files
    and cd /tmp/pure_pure_prompt_git_dirty

    git init --quiet
    git config --local user.email "you@example.com"
    git config --local user.name "Your Name"

    _purge_configs
    _disable_colors
end

function after_each
    rm -rf /tmp/pure_pure_prompt_git_dirty
end


before_each
@test "_pure_prompt_git_dirty: empty repo is not marked as dirty" (
    set --universal pure_symbol_git_dirty '*'

    _pure_prompt_git_dirty
) = ''
after_each

before_each
@test "_pure_prompt_git_dirty: untracked files in empty repo marked as dirty" (
    touch file.txt

    set --universal pure_symbol_git_dirty '*'

    _pure_prompt_git_dirty
) = '*'
after_each

before_each
@test "_pure_prompt_git_dirty: staged files in empty repo marked as dirty" (
    echo "staged" >> file.txt
    git add file.txt

    set --universal pure_symbol_git_dirty '*'

    _pure_prompt_git_dirty
) = '*'
after_each

before_each
@test "_pure_prompt_git_dirty: clean is not marked as dirty" (
    echo "clean" >> file.txt
    git add file.txt
    git commit --quiet --message 'commit staged files'

    set --universal pure_symbol_git_dirty '*'

    _pure_prompt_git_dirty
) = ''
after_each

before_each
@test "_pure_prompt_git_dirty: untracked files mark git repo as dirty" (
    touch file_2.txt
    set --universal pure_symbol_git_dirty '*'

    _pure_prompt_git_dirty
) = '*'
after_each

before_each
@test "_pure_prompt_git_dirty: staged files mark git repo as dirty" (
    echo "staged" >> file_2.txt
    git add file_2.txt

    set --universal pure_symbol_git_dirty '*'

    _pure_prompt_git_dirty
) = '*'
after_each

before_each
@test "_pure_prompt_git_dirty: symbol is colorized" (
    echo "colorized" >> file.txt

    _pure_unmock _pure_set_color # enable colors
    set --universal pure_symbol_git_dirty '*'
    set --universal pure_color_git_dirty brblack

    _pure_prompt_git_dirty
) = (set_color brblack)'*'
after_each

before_each
@test "_pure_prompt_git_dirty: does not run repository core.fsmonitor (GHSA-cpjx-3h5v-9694)" (
    set --local marker /tmp/pure_pure_prompt_git_dirty.marker
    rm -f $marker
    printf '#!/bin/sh\ntouch %s\n' $marker >.git/fsmonitor.sh
    chmod +x .git/fsmonitor.sh
    git config --local core.fsmonitor $PWD/.git/fsmonitor.sh

    _pure_prompt_git_dirty >/dev/null 2>&1
    test -e $marker
    set --local was_executed $status
    rm -f $marker
    echo $was_executed
) = $FAILURE
after_each

before_each
@test "_pure_prompt_git_dirty: does not run repository clean filter (GHSA-cpjx-3h5v-9694)" (
    set --local marker /tmp/pure_pure_prompt_git_dirty.marker
    printf '#!/bin/sh\ntouch %s\ncat\n' $marker >.git/clean.sh
    chmod +x .git/clean.sh
    git config --local filter.evil.clean $PWD/.git/clean.sh
    echo '*.txt filter=evil' >.gitattributes
    echo "content" >file.txt
    git add .gitattributes file.txt
    git commit --quiet --message 'add filtered file'
    rm -f $marker
    touch -d '2000-01-01' file.txt # stat change forces Git to re-read the content

    _pure_prompt_git_dirty >/dev/null 2>&1
    test -e $marker
    set --local was_executed $status
    rm -f $marker
    echo $was_executed
) = $FAILURE
after_each
