# SSH Setup Guide

1. Choose **Option 5 (Set up SSH authentication)** in the main menu.
2. Generate an **Ed25519** key with a passphrase (LocalGitSetup refuses to overwrite existing keys).
3. Copy only the `.pub` public key to `https://github.com/settings/ssh/new` or run `gh ssh-key add ~/.ssh/<key>.pub`.
4. Test with `ssh -T git@github.com`.
