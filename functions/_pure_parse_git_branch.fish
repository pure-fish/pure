function _pure_parse_git_branch --description "Parse current Git branch name"
    _pure_git symbolic-ref --short HEAD 2>/dev/null;
        or _pure_git name-rev --name-only HEAD 2>/dev/null
end
