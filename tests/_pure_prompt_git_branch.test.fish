source (status dirname)/fixtures/constants.fish
source (status dirname)/mocks/spectra.fish
@echo (_print_filename (status filename))


function before_all
    mkdir -p $TMPDIR/repo
    and cd $TMPDIR/repo

    git init --quiet
    git config --local user.email "you@example.com"
    git config --local user.name "Your Name"

    _purge_configs
    _disable_colors
end
before_all


@test "_pure_prompt_git_branch: show branch name" (
    _pure_prompt_git_branch
) = master

@test "_pure_prompt_git_branch: colorize branch name" (
    _pure_unmock _pure_set_color # enable colors
    set --global pure_color_git_branch grey
    _pure_prompt_git_branch
) = (set_color grey)'master'
