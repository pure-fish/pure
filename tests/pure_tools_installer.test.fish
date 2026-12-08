source (status dirname)/fixtures/constants.fish
source (status dirname)/../tools/installer.fish
@echo (_print_filename (status filename))

set --global PURE_REPO_DIR (path resolve (status dirname)/..)

function _install_fisher \
    --description "Fishtape 4 runs tests without the user's plugins, so install a pinned Fisher in the test's config"

    set --local fisher_url https://raw.githubusercontent.com/jorgebucaran/fisher/4.4.8/functions/fisher.fish
    mkdir -p $__fish_config_dir/functions
    curl --silent --fail --location $fisher_url --output $__fish_config_dir/functions/fisher.fish
end
_install_fisher

function _remove_fisher_plugins \
    --description "Start from a clean Fisher state, e.g. after installing pure-fish/pure"

    fish -c 'set --local plugins (fisher list); set --query plugins[1] && fisher remove $plugins' >/dev/null 2>&1
end

function remove_pure_files
    for file in $HOME/.config/fish/functions/_pure*.fish
        rm -rf "$file"
    end
    for file in $HOME/.config/fish/conf.d/*pure*
        rm -rf "$file"
    end
    rm -rf $HOME/.config/fish/functions/theme-pure
end

function remove_fish_prompt_files
    for file in $HOME/.config/fish/functions/fish_*.fish
        rm -rf "$file"
    end
end

function before_each
    _purge_configs
    _disable_colors

    rm -f $HOME/.config/fish/config.fish
    touch $HOME/.config/fish/config.fish
    remove_pure_files
    remove_fish_prompt_files
    echo '' >$HOME/.config/fish/config.fish
end

before_each
@test "installer: pass argument to set $FISH_CONFIG_DIR" (
    pure_set_fish_config_path "/custom/config/path" >/dev/null
    echo "$FISH_CONFIG_DIR"
) = /custom/config/path

before_each
@test 'installer: set $FISH_CONFIG_DIR to default value' (
    pure_set_fish_config_path >/dev/null
    echo "$FISH_CONFIG_DIR"
) = "$HOME/.config/fish"

before_each
@test "installer: pass arguments to set $PURE_INSTALL_DIR" (
    pure_set_pure_install_path "/custom/config/path" "/custom/theme/path" >/dev/null
    echo "$PURE_INSTALL_DIR"
) = /custom/theme/path

before_each
@test 'installer: set $PURE_INSTALL_DIR to default value' (
    pure_set_pure_install_path >/dev/null
    echo $PURE_INSTALL_DIR
) = "$FISH_CONFIG_DIR/functions/theme-pure"

before_each
@test "installer: pure_scaffold_fish_directories $FISH_CONFIG_DIR/{functions,conf.d}" (
    pure_scaffold_fish_directories >/dev/null

    test -d $FISH_CONFIG_DIR/functions -a -d $FISH_CONFIG_DIR/conf.d
) $status -eq $SUCCESS

before_each
@test "installer: pure_fetch_source create install directory $PURE_INSTALL_DIR" (
    pure_fetch_source >/dev/null
    test -d $PURE_INSTALL_DIR -a -O $PURE_INSTALL_DIR
) $status -eq $SUCCESS

before_each
@test "installer: pure_fetch_source extract source correctly" (
    function curl; echo $argv; end # mock

    pure_fetch_source >/dev/null
    functions --erase curl  # so others tests are not polluted

    test -e conf.d/pure.fish
) $status -eq $SUCCESS

before_each
@test "installer: backup existing theme prompt" (
    touch $FISH_CONFIG_DIR/functions/fish_prompt.fish
    rm -f $FISH_CONFIG_DIR/functions/fish_prompt.fish.ignore

    pure_backup_existing_theme >/dev/null
) -e "$FISH_CONFIG_DIR/functions/fish_prompt.fish.ignore"

before_each
@test "installer: inject autoloading in config" (
    set FISH_CONFIG_DIR "$HOME/.config/fish"
    mkdir -p $PURE_INSTALL_DIR/conf.d/
    touch $PURE_INSTALL_DIR/conf.d/pure.fish

    pure_enable_autoloading >/dev/null
    grep -q 'fish_function_path' $FISH_CONFIG_DIR/config.fish
) $status -eq $SUCCESS

before_each
@test "installer: activate prompt" (
    pure_enable_autoloading >/dev/null

    grep -c "pure.fish" $FISH_CONFIG_DIR/config.fish
) = $IS_PRESENT

before_each
@test "installer: app path to theme's functions" (
    touch $FISH_CONFIG_DIR/config.fish

    pure_enable_theme >/dev/null

    [ "$fish_function_path[1]" = "$PURE_INSTALL_DIR/functions/" ];
) $status -eq $SUCCESS

before_each
@test "installer: load theme file" (
    echo 'set --global _pure_fresh_session true' > $FISH_CONFIG_DIR/config.fish

    pure_enable_theme >/dev/null

    [ "$_pure_fresh_session" = true ]
) $status -eq $SUCCESS

before_each
@test "installer: link configuration and functions to fish config directory" (
    set install_directory (mktemp --directory)
    pure_set_pure_install_path "$EMPTY" "$install_directory" >/dev/null
    mkdir -p $PURE_INSTALL_DIR/{functions,conf.d}/
    touch $PURE_INSTALL_DIR/functions/fake_prompt.fish
    touch $PURE_INSTALL_DIR/conf.d/fake_config.fish

    pure_symlinks_assets >/dev/null

    set --local active_prompt $FISH_CONFIG_DIR/functions/fake_prompt.fish
    set --local pure_config $FISH_CONFIG_DIR/conf.d/fake_config.fish
    test \
        -r "$active_prompt" -a -L "$active_prompt" \
        -a -r "$pure_config" -a -L "$pure_config"   # configs and functions are a readable symlink
) $status -eq $SUCCESS

before_each
@test "installation methods: manually (with local installer)" (
    source (status dirname)/../tools/installer.fish
    and install_pure >/dev/null
    for config in $PURE_INSTALL_DIR/conf.d/*
        source $config
    end

    set --global pure_symbol_prompt '>'  # using default ❯ break following tests
    fish_prompt | string match --entire --quiet '>'
) $status -eq $SUCCESS

before_each
@test "installation methods: manually (with published installer)" (
    curl --silent --location git.io/pure-fish --output /tmp/installer.fish
    and source /tmp/installer.fish
    and install_pure >/dev/null

    set --global pure_symbol_prompt '>'  # using default ❯ break following tests
    fish_prompt | string match --entire --quiet '>'
) $status -eq $SUCCESS

before_each
@test "installation methods: Fisher is available in nested shells" (
    fish -c 'functions --query fisher'
) $status -eq $SUCCESS

before_each
@test "installation methods: with fisher 4.x" (
    fish -c 'fisher install pure-fish/pure >/dev/null 2>&1; fisher list' \
    | string match --quiet pure-fish/pure
) $status -eq $SUCCESS

# don't move in different file otherwise there is a race conditions
before_each
@test "_pure_uninstall: handler file is source correctly" (
    _remove_fisher_plugins
    fish -c "fisher install $PURE_REPO_DIR" 2>&1 \
    | string match --entire --quiet 'source: Error encountered while sourcing file' \
) $status = $FAILURE

# don't move in different file otherwise there is a race conditions
before_each
@test "_pure_uninstall: uninstall handler is executed and remove config" (
    _remove_fisher_plugins
    fish -c "\
        fisher install $PURE_REPO_DIR >/dev/null 2>&1; \
        fisher remove $PURE_REPO_DIR >/dev/null 2>&1; \
        set --names | grep -c -E '^pure_' \
    " | string match --regex '^\d+$' # ignore the install message of the Nix wrapper
) = $NONE
