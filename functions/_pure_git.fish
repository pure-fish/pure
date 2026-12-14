function _pure_git \
    --description 'Run git without executing commands set in repository config (see CVE-2022-20001)'

    # A repository's own config (e.g. an extracted archive) can make Git run
    # arbitrary commands. Neutralize those keys, like fish's `fish_git_prompt` does.
    # https://github.com/pure-fish/pure/security/advisories/GHSA-cpjx-3h5v-9694
    set --local hardening \
        -c core.fsmonitor= \
        -c core.hooksPath=/dev/null

    # Commands that read file content run the clean/process filters from `.gitattributes`.
    # Callers must pass the subcommand first: the lookup only reads $argv[1].
    set --local worktree_readers status diff ls-files add stash checkout
    if contains -- "$argv[1]" $worktree_readers
        set --append hardening (_pure_git_neutralize_repository_filters)
    end

    command git $hardening $argv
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
