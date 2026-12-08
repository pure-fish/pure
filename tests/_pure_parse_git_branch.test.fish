source (status dirname)/fixtures/constants.fish
@echo (_print_filename (status filename))


function before_all
    _purge_configs
    _disable_colors
    mkdir -p $TMPDIR/repo
    cd $TMPDIR/repo

    git init --quiet
    git config --global user.email "you@example.com"
    git config --global user.name "Your Name"
end
before_all


@test "_pure_parse_git_branch: returns current branch" (
    cd $TMPDIR/repo

    _pure_parse_git_branch
) = master


@test "_pure_parse_git_branch: returns number of commits behind current branch" (
    touch file.txt
    git add file.txt
    git commit --quiet --message="init"

    touch another.txt
    git add another.txt
    git commit --quiet --message="another"

    git checkout --quiet "HEAD~1"

    _pure_parse_git_branch
) = 'master~1'
