function _pure_git_worktree \
    --description 'Run a git command that reads worktree files, without running repository clean/process filters'

    # Reading file content (e.g. `git status`) runs the clean/process filters selected
    # by `.gitattributes`. Only filters from repository config are untrusted.
    _pure_git (_pure_git_neutralize_repository_filters) $argv
end

function _pure_git_neutralize_repository_filters \
    --description 'Print git options that disable clean/process filters defined in repository config'

    set --local GIT_CONFIG_NO_MATCH 1
    set --local filter_keys '^filter\..+\.(clean|process)$'

    set --local scoped_keys (command git config --show-scope --name-only --get-regexp $filter_keys 2>/dev/null)
    if test $status -gt $GIT_CONFIG_NO_MATCH # git < 2.26 lacks --show-scope: treat every filter as untrusted
        set scoped_keys (command git config --name-only --get-regexp $filter_keys 2>/dev/null | string replace --regex '^' 'local\t')
    end

    for key in (string replace --filter --regex '^(?:local|worktree)\t' '' -- $scoped_keys)
        set --local driver (string replace --regex '\.[^.]+$' '' -- $key)
        printf '%s\n' -c "$key=" -c "$driver.required=false"
    end
end
