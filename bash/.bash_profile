# Load user bash configuration
if [ -f "$HOME/.bashrc" ]; then
  source "$HOME/.bashrc"
fi

# Added by Antigravity
export PATH="/Users/msipenko/.antigravity/antigravity/bin:$PATH"

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/msipenko/google-cloud-sdk/path.bash.inc' ]; then . '/Users/msipenko/google-cloud-sdk/path.bash.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/Users/msipenko/google-cloud-sdk/completion.bash.inc' ]; then . '/Users/msipenko/google-cloud-sdk/completion.bash.inc'; fi
