# Create a new directory and enter it
function mkd() {
    mkdir -p "$@" && cd "$_";
}

# Determine size of a file or total size of a directory
function fs() {
    if du -b /dev/null > /dev/null 2>&1; then
        local arg=-sbh;
    else
        local arg=-sh;
    fi
    if [[ -n "$@" ]]; then
        du $arg -- "$@";
    else
        du $arg .[^.]* ./*;
    fi;
}

# Use Git’s colored diff when available
hash git &>/dev/null;
if [ $? -eq 0 ]; then
    function diff() {
        git diff --no-index --color-words "$@";
    }
fi;

# Syntax-highlight JSON strings or files
# Usage: `json '{"foo":42}'` or `echo '{"foo":42}' | json`
function json() {
    local py=python;
    command -v python > /dev/null 2>&1 || py=python3;
    if [ -t 0 ]; then # argument
        "$py" -mjson.tool <<< "$*" | pygmentize -l javascript;
    else # pipe
        "$py" -mjson.tool | pygmentize -l javascript;
    fi;
}

# `s` with no arguments opens the current directory in Sublime Text, otherwise
# opens the given location
function s() {
    if [ $# -eq 0 ]; then
        subl .;
    else
        subl "$@";
    fi;
}

# `v` with no arguments opens the current directory in Vim, otherwise opens the
# given location
function v() {
    if [ $# -eq 0 ]; then
        vim .;
    else
        vim "$@";
    fi;
}

# `o` with no arguments opens the current directory, otherwise opens the given
# location
function o() {
    local opener=open;
    command -v open > /dev/null 2>&1 || opener=xdg-open;
    if [ $# -eq 0 ]; then
        "$opener" .;
    else
        "$opener" "$@";
    fi;
}

# `tre` is a shorthand for `tree` with hidden files and color enabled, ignoring
# the `.git` directory, listing directories first. The output gets piped into
# `less` with options to preserve color and line numbers, unless the output is
# small enough for one screen.
function tre() {
    tree -aC -I '.git|node_modules|bower_components' --dirsfirst "$@" | less -FRNX;
}

# Run the repo's bin/workspace helper from the current directory or any parent.
function ws() {
    local dir="$PWD"

    while [ "$dir" != "/" ]; do
        if [ -x "$dir/bin/workspace" ]; then
            "$dir/bin/workspace" "$@"
            return $?
        fi
        dir="$(dirname "$dir")"
    done

    printf 'Error: could not find bin/workspace in this directory or any parent\n' >&2
    return 1
}
