function _pure_git \
    --description 'Run git without executing commands set in repository config (see CVE-2022-20001)'

    # A repository's own config (e.g. an extracted archive) can make Git run
    # arbitrary commands. Neutralize those keys, like fish's `fish_git_prompt` does.
    command git \
        -c core.fsmonitor= \
        -c core.hooksPath=/dev/null \
        $argv
end
