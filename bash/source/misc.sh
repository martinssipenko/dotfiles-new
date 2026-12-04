# Case-insensitive globbing (used in pathname expansion)
shopt -s nocaseglob;

# Append to the Bash history file, rather than overwriting it
shopt -s histappend;

# Autocorrect typos in path names when using `cd`
shopt -s cdspell;

# Enable some Bash 4 features when possible:
# * `autocd`, e.g. `**/qux` will enter `./foo/bar/baz/qux`
# * Recursive globbing, e.g. `echo **/*.txt`
for option in autocd globstar; do
    shopt -s "$option" 2> /dev/null;
done;
# Enable tab completion for `g` by marking it as an alias for `git`
if ! declare -F __git_complete &> /dev/null; then
    for _git_completion in \
        "${HOMEBREW_PREFIX:-/opt/homebrew}/etc/bash_completion.d/git-completion.bash" \
        /usr/share/bash-completion/completions/git; do
        if [ -r "$_git_completion" ]; then
            source "$_git_completion";
            break;
        fi;
    done;
    unset _git_completion;
fi;
if declare -F __git_complete &> /dev/null && declare -F __git_main &> /dev/null; then
    __git_complete g __git_main;
fi;

# Add tab completion for SSH hostnames based on ~/.ssh/config, ignoring wildcards
[ -e "$HOME/.ssh/config" ] && complete -o "default" -o "nospace" -W "$(grep "^Host" ~/.ssh/config | grep -v "[?*]" | cut -d " " -f2- | tr ' ' '\n')" scp sftp ssh;
