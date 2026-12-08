source (status dirname)/fixtures/constants.fish
source (status dirname)/mocks/spectra.fish
@echo (_print_filename (status filename))

function before_each
    _purge_configs
    _disable_colors

    _pure_unmock _pure_set_color # enable colors
    set --global pure_symbol_prompt '>' # using default ❯ break following tests
    set --erase fish_private_mode
end

function after_all
    _clean_all_mocks
end

before_each
@test "_pure_prompt: print prompt after succeeding command" (
    set --global pure_enable_single_line_prompt false
    set --global pure_color_prompt_on_success magenta
    _mock_response id 'nemo'

    _pure_prompt $SUCCESS
) = (set_color $pure_color_prompt_on_success)'>'

before_each
@test "_pure_prompt: print prompt after failing command" (
    set --global pure_enable_single_line_prompt false
    set --global pure_color_prompt_on_error red
    _mock_response id 'nemo'

    _pure_prompt $FAILURE
) = (set_color $pure_color_prompt_on_error)'>'

before_each
@test "_pure_prompt: print root prefix" (
    set --global pure_enable_single_line_prompt false
    set --global pure_show_prefix_root_prompt true
    set --global pure_symbol_prefix_root_prompt '#'
    set --global pure_color_prompt_on_success magenta
    set --global pure_color_prefix_root_prompt red

    _mock_response id 'root'

    _pure_prompt $SUCCESS
) = (set_color $pure_color_prefix_root_prompt)"# "(set_color $pure_color_prompt_on_success)">"

before_each
@test "_pure_prompt: print private prefix" (
    set --global pure_enable_single_line_prompt false
    set --global pure_show_prefix_private_prompt true
    set --global pure_symbol_prefix_private_prompt '!'
    set --global pure_color_prompt_on_success magenta
    set --global pure_color_prefix_private_prompt red

    _mock_response id 'nemo'
    set fish_private_mode 1

    _pure_prompt $SUCCESS
) = (set_color $pure_color_prefix_private_prompt)'! '(set_color $pure_color_prompt_on_success)'>'

before_each
@test "_pure_prompt: print private prefix as root" (
    set --global pure_enable_single_line_prompt false
    set --global pure_show_prefix_root_prompt true
    set --global pure_symbol_prefix_root_prompt '#'
    set --global pure_show_prefix_private_prompt true
    set --global pure_symbol_prefix_private_prompt '!'
    set --global pure_color_prompt_on_success magenta
    set --global pure_color_prefix_private_prompt red
    set --global pure_color_prefix_root_prompt red

    _mock_response id 'root'
    set fish_private_mode 1

    _pure_prompt $SUCCESS
) = (set_color $pure_color_prefix_root_prompt)'# '(set_color $pure_color_prefix_private_prompt)'! '(set_color $pure_color_prompt_on_success)'>'

before_each
@test "_pure_prompt: no space before symbol in 2-lines prompt" (
    set --global pure_enable_single_line_prompt false
    _mock _pure_set_color
    _mock_response id 'nemo'

    _pure_prompt $SUCCESS
) = ">"

before_each
@test "_pure_prompt: space before symbol in 1-line prompt" (
    set --global pure_enable_single_line_prompt true
    _mock _pure_set_color
    _mock_response id 'nemo'

    _pure_prompt $SUCCESS
) = "$SPACE>"


after_all
