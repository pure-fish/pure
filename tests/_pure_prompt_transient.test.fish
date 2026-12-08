source (status dirname)/../tools/versions-compare.fish
@echo (_print_filename (status filename))

if fish_version_at_least 4.1.0
    source (status dirname)/fixtures/constants.fish
    source (status dirname)/mocks/spectra.fish
    source (status dirname)/../functions/_pure_prefix_private_prompt.fish
    source (status dirname)/../functions/_pure_prompt_transient.fish
    source (status dirname)/../functions/_pure_prompt_symbol.fish
    source (status dirname)/../functions/_pure_get_prompt_symbol.fish
    source (status dirname)/../functions/_pure_print_prompt.fish
    source (status dirname)/../functions/_pure_string_width.fish

    function before_each
        _purge_configs
        _disable_colors

        _pure_unmock _pure_set_color # enable colors
        set --global pure_symbol_prompt '>' # using default ❯ break following tests
    end

    before_each
    @test "_pure_prompt_transient: shows prompt symbol when last command succeed" (
        set --global pure_enable_single_line_prompt false
        set --global pure_color_prompt_on_success magenta

        _pure_prompt_transient $SUCCESS
    ) = (set_color $pure_color_prompt_on_success)'>'

    before_each
    @test "_pure_prompt_transient: shows prompt symbol in red when last command failed" (
        set --global pure_enable_single_line_prompt false
        set --global pure_separate_prompt_on_error false
        set --global pure_color_prompt_on_error red

        _pure_prompt_transient $FAILURE
    ) = (set_color $pure_color_prompt_on_error)'>'

    before_each
    @test "_pure_prompt_transient: shows prompt symbol along with private prompt symbol when last command succeed in private mode" (
        set --global pure_enable_single_line_prompt false
        set --global pure_color_prompt_on_success magenta
        set --global pure_show_prefix_private_prompt true
        set --global pure_symbol_prefix_private_prompt '!'
        set --global pure_color_prefix_private_prompt red

        set fish_private_mode 1

        _pure_prompt_transient $SUCCESS
    ) = (set_color $pure_color_prefix_private_prompt)'! '(set_color $pure_color_prompt_on_success)'>'

    before_each
    @test "_pure_prompt_transient: shows prompt symbol in red along with private prompt symbol when last command failed in private mode" (
        set --global pure_enable_single_line_prompt false
        set --global pure_separate_prompt_on_error false
        set --global pure_color_prompt_on_error red
        set --global pure_show_prefix_private_prompt true
        set --global pure_symbol_prefix_private_prompt '!'
        set --global pure_color_prefix_private_prompt red

        set fish_private_mode 1

        _pure_prompt_transient $FAILURE
    ) = (set_color $pure_color_prefix_private_prompt)'! '(set_color $pure_color_prompt_on_error)'>'
end
