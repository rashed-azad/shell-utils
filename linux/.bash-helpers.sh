#!/bin/bash
# =============================================================================
# BASH HELPERS - Enhanced Shell Utilities and Functions
# =============================================================================
# 
# This script provides a collection of useful bash functions and aliases for
# daily development and system administration tasks.
#
# USAGE:
#   source .bash-helpers.sh
#
# FEATURES:
#   - Color-coded terminal output
#   - Git workflow helpers
#   - File management utilities
#   - System cleanup tools
#   - Navigation shortcuts
#
# AUTHOR: Enhanced version with comprehensive documentation
# =============================================================================

# =============================================================================
# COLOR DEFINITIONS
# =============================================================================
# These color codes provide consistent, readable output across all functions.
# Usage: printf '%bYour colored text%b\n' "$Green" "$nc"
#
# Available colors:
#   - Black, Red, Green, Brown_Orange, Blue, Purple, Cyan, Light_Gray
#   - Dark_Gray, Light_Red, Light_Green, Yellow, Light_Blue, Light_Purple, Light_Cyan, White
#   - nc: No color (reset to default)

: "${Black:=\033[0;30m}";        readonly Black        # Dark black
: "${Red:=\033[0;31m}";          readonly Red          # Dark red
: "${Green:=\033[0;32m}";        readonly Green        # Dark green
: "${Brown_Orange:=\033[0;33m}"; readonly Brown_Orange # Dark yellow/brown
: "${Blue:=\033[0;34m}";         readonly Blue         # Dark blue
: "${Purple:=\033[0;35m}";       readonly Purple       # Dark purple
: "${Cyan:=\033[0;36m}";         readonly Cyan         # Dark cyan
: "${Light_Gray:=\033[0;37m}";   readonly Light_Gray   # Light gray
: "${Dark_Gray:=\033[1;30m}";    readonly Dark_Gray    # Bright black
: "${Light_Red:=\033[1;31m}";    readonly Light_Red    # Bright red
: "${Light_Green:=\033[1;32m}";  readonly Light_Green  # Bright green
: "${Yellow:=\033[1;33m}";       readonly Yellow       # Bright yellow
: "${Light_Blue:=\033[1;34m}";   readonly Light_Blue   # Bright blue
: "${Light_Purple:=\033[1;35m}"; readonly Light_Purple # Bright purple
: "${Light_Cyan:=\033[1;36m}";   readonly Light_Cyan   # Bright cyan
: "${White:=\033[1;37m}";        readonly White        # Bright white
: "${nc:=\033[0m}";              readonly nc           # No color (reset)

# =============================================================================
# NAVIGATION UTILITIES
# =============================================================================

# Navigate up multiple directory levels quickly
# 
# USAGE:
#   up [levels]
#
# EXAMPLES:
#   up          # Go up 1 level (same as cd ..)
#   up 2        # Go up 2 levels (same as cd ../..)
#   up 3        # Go up 3 levels
#
# DESCRIPTION:
#   This function allows you to quickly navigate up multiple directory levels
#   without typing multiple 'cd ..' commands. It's especially useful when
#   working in deeply nested project structures.
up() {
  # Loop through the specified number of levels
  for D in $(seq 1 $1); do
    cd ..
  done
}

# =============================================================================
# GIT WORKFLOW HELPERS
# =============================================================================

# Configure git prompt settings for colored output
force_color_prompt=yes
color_prompt=yes

# Parse and display the current git branch name
# 
# USAGE:
#   parse_git_branch
#
# OUTPUT:
#   Returns the current branch name in parentheses, e.g., "(main)"
#   Returns empty string if not in a git repository
#
# DESCRIPTION:
#   This function extracts the current git branch name and formats it
#   for display in the shell prompt. It's automatically used by the
#   PS1 prompt configuration below.
parse_git_branch() {
  # Get current branch and format it with parentheses
  git branch 2>/dev/null | sed -e '/^[^*]/d' -e 's/* \(.*\)/(\1)/'
}

# Configure the shell prompt with git branch information
# 
# FEATURES:
#   - Shows username@hostname
#   - Shows current working directory
#   - Shows current git branch (if in a git repository)
#   - Color-coded for better readability
if [ "$color_prompt" = yes ]; then
  # Colored prompt with git branch
  PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[01;31m\]$(parse_git_branch)\[\033[00m\]\$ '
else
  # Plain prompt with git branch
  PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w$(parse_git_branch)\$ '
fi

# Clean up temporary variables
unset color_prompt force_color_prompt

# Execute git commands recursively across all submodules
# 
# USAGE:
#   gitm <git_command>
#
# EXAMPLES:
#   gitm status          # Check status of all submodules
#   gitm pull            # Pull latest changes in all submodules
#   gitm checkout main   # Switch all submodules to main branch
#
# DESCRIPTION:
#   This function runs the specified git command in all submodules
#   recursively. It's useful for managing projects with multiple
#   git submodules that need to be updated simultaneously.
gitm() {
  git submodule foreach --recursive "$@"
}

# Git alias: 'git each' — equivalent to gitm, works in any shell
#
# USAGE:
#   git each <git_command>
#
# EXAMPLES:
#   git each status          # Check status of all submodules
#   git each pull            # Pull latest changes in all submodules
#   git each checkout main   # Switch all submodules to main branch
#
# DESCRIPTION:
#   Git built-in alias for running a git command across all submodules
#   recursively. Unlike the shell function 'gitm', this works in any
#   shell environment where git is available.
#
# SETUP (one-time, idempotent — safe to run on every shell init):
#   Only writes to ~/.gitconfig if the alias is not already defined.
git config --global --get alias.each >/dev/null 2>&1 || git config --global alias.each 'submodule foreach --recursive'

# Delete local git branches that no longer exist on the remote repository
# 
# USAGE:
#   delete_branch_local
#
# DESCRIPTION:
#   This function helps clean up your local git repository by removing
#   branches that have been deleted from the remote repository. It:
#   1. Fetches the latest information from remote
#   2. Checks each local branch against the remote
#   3. Deletes local branches that don't exist remotely
#   4. Provides feedback about what's being deleted
#
# SAFETY:
#   - Only deletes branches that don't exist on remote
#   - Uses force delete (-D) to ensure removal
#   - Provides clear feedback about each action
delete_branch_local() {
  # Fetch the latest information from the remote repository
  # -f: force fetch
  # -p: prune deleted remote branches
  # -P: prune deleted remote branches (alternative flag)
  git fetch -f -p -P

  # Get the list of all local branches
  # cut -c 3- removes the first two characters (branch indicator)
  local_branches=$(git branch | cut -c 3-)

  # Iterate through each local branch
  for branch in $local_branches; do
    # Check if the branch exists on the remote repository
    if ! git show-ref --quiet "refs/remotes/origin/$branch"; then
      echo "The branch '$branch' does not exist on the remote repository."
      echo "Deleting the local branch..."
      # Use -D to force delete (even if not merged)
      git branch -D "$branch"
    fi
  done
}

# Delete local branches recursively across all git submodules
# 
# USAGE:
#   delete_branch_local_recur
#
# DESCRIPTION:
#   This function runs the delete_branch_local function in all submodules
#   recursively. It's useful for cleaning up branches across complex
#   projects with multiple git submodules.
delete_branch_local_recur() {
  gitm "bash -c '$(declare -f delete_branch_local); delete_branch_local'"
}

# =============================================================================
# FILE MANAGEMENT UTILITIES
# =============================================================================

# Remove files by extension using the system trash (safe deletion)
# 
# USAGE:
#   rmr [extension]
#
# EXAMPLES:
#   rmr txt        # Remove all .txt files in current directory and subdirectories
#   rmr log        # Remove all .log files
#   rmr            # Remove all .txt files (default)
#
# DESCRIPTION:
#   This function safely removes files by moving them to the system trash
#   instead of permanently deleting them. It searches recursively through
#   all subdirectories and provides feedback about each file being moved.
#
# SAFETY:
#   - Files are moved to trash, not permanently deleted
#   - Uses gio trash for GNOME/GTK environments
#   - Provides feedback about each file being processed
rmr() {
  local ext="${1:-txt}" # Default to 'txt' if no argument is provided

  # Find and move files to trash using gio trash
  # -type f: only files (not directories)
  # -name "*.ext": match files with specified extension
  # -exec echo: print the file being processed
  # -exec gio trash: move file to trash
  find . -type f -name "*.$ext" -exec echo "Moving to trash: {}" \; -exec gio trash {} \;
}

# Copy file contents to system clipboard
# 
# USAGE:
#   xcp <filename>
#
# EXAMPLES:
#   xcp config.txt     # Copy contents of config.txt to clipboard
#   xcp ~/.bashrc      # Copy bash configuration to clipboard
#
# DESCRIPTION:
#   This function copies the entire contents of a file to the system
#   clipboard, making it easy to paste into other applications. It
#   automatically installs xclip if it's not available on the system.
#
# FEATURES:
#   - Automatically installs xclip if missing
#   - Validates file existence before copying
#   - Provides clear feedback about the operation
#   - Works with any text file
xcp() {
  # Function to copy file content to clipboard using xclip
  # If xclip is not installed, it will automatically install it.
  #
  # Usage: xcp <filename>
  # Example: xcp file.txt
  #
  # This will copy the contents of file.txt to the clipboard.
  # If xclip is not installed, it will be installed automatically.

  # Check if xclip is installed
  if ! command -v xclip &>/dev/null; then
    echo "xclip is not installed. Installing xclip..."
    sudo apt-get update && sudo apt-get install -y xclip
  fi

  # Check if the file exists
  if [ -f "$1" ]; then
    xclip -selection clipboard <"$1"
    echo "Copied contents of $1 to clipboard."
  else
    echo "Error: $1 is not a valid file."
  fi
}

# Convert iPhone photos/videos so VS Code can preview them,
# then delete the originals.
#
# USAGE:
#   media2vscode [folder]     # default: current folder
#
# WHAT IT DOES:
#   .heic -> .webp  (quality 90: about the same size as the HEIC, looks identical)
#   .mov  -> .webm  (VP9 + Opus, visually lossless, keeps 10-bit color)
#   An original is deleted only if its conversion succeeded,
#   so running it again retries whatever is left.
#
# NEEDS:
#   ffmpeg, ImageMagick (convert)
#                 sudo apt-get install --no-install-recommends ffmpeg imagemagick
#   heif-convert  1.17 or newer (Debian 12's 1.15 can't read new iPhone photos).
#                 Here: Debian backports 1.19 unpacked in ~/.local/opt/libheif,
#                 started by the script ~/.local/bin/heif-convert.
media2vscode() {
  local dir="${1:-.}" f

  for f in "$dir"/*.heic "$dir"/*.HEIC; do
    [ -e "$f" ] || continue          # skip if no file matched
    echo "$f"
    # HEIC -> temporary PNG (heif-convert) -> WebP (ImageMagick)
    heif-convert --quiet "$f" "${f%.*}.png" &&
      convert "${f%.*}.png" -quality 90 "${f%.*}.webp" &&
      rm "$f" "${f%.*}.png"
  done

  for f in "$dir"/*.mov "$dir"/*.MOV; do
    [ -e "$f" ] || continue
    echo "$f"
    ffmpeg -nostdin -y -v error -stats -i "$f" \
      -c:v libvpx-vp9 -crf 15 -b:v 0 -row-mt 1 \
      -c:a libopus -b:a 192k "${f%.*}.webm" && rm "$f"
  done
}

# Copy a folder, then check that every file was copied correctly.
#
# USAGE:   copysafe SOURCE DESTINATION   (keep the quotes if a path has spaces)
#          No slash at the end of SOURCE = the folder itself is copied.
# EXAMPLE: copysafe "/media/rashed/back_win_10/file_backup/entertainment" "/media/rashed/G-DRIVE ArmorATD/rashed/second"
#
# WHAT IT DOES:
#   1. Copies with rsync and shows progress. Only new or changed files are copied.
#      Modified dates are kept. Nothing is deleted at DESTINATION.
#   2. Reads every file on both sides again and compares the content.
#      Prints ALL OK, or a list of files that are missing or different.
#
# NEEDS: rsync, rclone (sudo apt install rsync rclone)
copysafe() {
  [ $# -eq 2 ] || { echo "Usage: copysafe SOURCE DESTINATION"; return 1; }
  rsync -rth --info=progress2 "$1" "$2/" || { echo "COPY FAILED"; return 1; }
  rclone check "$1" "$2/$(basename "$1")" --progress --checkers 1 && echo "ALL OK" || { echo "PROBLEMS (see above)"; return 1; }
}

# =============================================================================
# SYSTEM MAINTENANCE TOOLS
# =============================================================================

# Safe Debian/Ubuntu system cleanup
#
# USAGE:
#   clean_debian
#
# DESCRIPTION:
#   Frees disk space by removing unused packages, the package cache,
#   old kernels and old system logs.
#
# CLEANUP ACTIONS:
#   1. Remove unused packages and their config files (autoremove --purge)
#   2. Clear the downloaded package cache (clean)
#   3. Remove old kernels (keeps the running kernel and the newest other one)
#   4. Shrink the systemd journal to the last 7 days
#
# SAFETY:
#   - Never removes the running kernel
#   - Always keeps at least one fallback kernel
#   - Does not touch the linux-image-amd64 meta-package (kernel updates continue)
#   - Kernel removal asks for confirmation (no -y)
#   - Uses standard apt and journalctl commands only
#
# WARNING:
#   Needs sudo. Stops at the first failed step (&&).
clean_debian() {
  sudo apt-get autoremove --purge -y && \
  sudo apt-get clean && \
  sudo apt-get remove --purge $(dpkg --list 'linux-image-[0-9]*' | awk '/^ii/{print $2}' | grep -v "$(uname -r)" | sort -V | head -n -1) && \
  sudo journalctl --vacuum-time=7d && \
  echo "System cleanup complete!"
}

# =============================================================================
# USEFUL ALIASES
# =============================================================================
# These aliases provide shortcuts for common commands and improve
# the user experience with colored output and better formatting.

# Enhanced ls with long format and human-readable sizes
alias ll="ls -lh"

# Colored grep for better readability
alias grep="grep --color=auto"
alias egrep="egrep --color=auto"
alias fgrep="fgrep --color=auto"

#
# prt = "process realtime"
#
# Shows all user-space tasks + all threads
# with their scheduling class and priorities.
#
# columns:
#   pid     = process id
#   tid     = thread id (lightweight process)
#   cls     = scheduler class
#              TS = normal (SCHED_OTHER)
#              FF = realtime FIFO
#              RR = realtime RoundRobin
#              DL = realtime Deadline
#   pri     = internal kernel priority
#   rtprio  = realtime priority 0..99 (only for FF/RR)
#   cmd     = command name
#
# note: kernel tasks are always shown with [name]
#       we filter them out because we only care about user processes.
#
alias prt='ps -eLo pid,tid,cls,pri,rtprio,cmd | grep -v "\["'

# =============================================================================
# ENVIRONMENT CONFIGURATION
# =============================================================================

# Add system directories to PATH for administrative commands
# This ensures that system administration tools are available
export PATH="$PATH:/sbin:/usr/sbin:usr/local/sbin:"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/bin:$PATH"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# Load Tor and privacy browser utilities (macOS only)
[[ "$(uname)" == "Darwin" ]] && source "$(dirname "${BASH_SOURCE[0]}")/.tor.sh"

# Load Tor and privacy browser utilities (linux only)
[[ "$(uname)" == "Linux" ]] && source "$(dirname "${BASH_SOURCE[0]}")/.tor_linux.sh"
