#!/usr/bin/env bash
# LocalGitSetup - Beginner-Friendly Git Workflow Assistant

lgs_workflow_menu() {
  local dry_run="${1:-0}"
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    ui_warn "Current folder ($PWD) is not a Git repository. Switch into a repo or use Option 7 first."
    return 0
  fi

  while true; do
    printf '\n=== GIT WORKFLOW HELPER (%s) ===\n' "$(basename "$PWD")"
    echo " 1. Check repository status"
    echo " 2. View current branch"
    echo " 3. Create a branch"
    echo " 4. Switch branches"
    echo " 5. Stage selected files"
    echo " 6. Stage all changes"
    echo " 7. Review staged changes (diff)"
    echo " 8. Commit changes"
    echo " 9. Push changes"
    echo "10. Pull changes"
    echo "11. Fetch changes"
    echo "12. View commit history"
    echo "13. Create a tag"
    echo "14. Manage remotes"
    echo "15. Return to main menu"
    printf 'Select [1-15]: '
    local ch=""
    read -r ch || true

    case "$ch" in
      1) git status ;;
      2) git branch -a ;;
      3)
        printf 'New branch name: '
        local nb=""
        read -r nb || true
        if lgs_validate_branch_name "$nb"; then
          [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git checkout -b \"$nb\"" || git checkout -b "$nb"
        else
          ui_fail "Invalid branch name."
        fi
        ;;
      4)
        git branch -a
        printf 'Target branch name: '
        local tb=""
        read -r tb || true
        [ -n "$tb" ] && { [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git checkout \"$tb\"" || git checkout "$tb"; }
        ;;
      5)
        git status --short
        printf 'Enter file path to stage: '
        local fp=""
        read -r fp || true
        [ -n "$fp" ] && { [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git add -- \"$fp\"" || git add -- "$fp"; }
        ;;
      6)
        if ui_confirm "Stage all modified/untracked files (git add -A)?" "N"; then
          [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git add -A" || git add -A
        fi
        ;;
      7) git diff --cached --stat; git diff --cached ;;
      8)
        git diff --cached --stat
        printf 'Commit message: '
        local msg=""
        read -r msg || true
        if [ -n "$msg" ] && ui_confirm "Commit staged changes with message \"$msg\"?" "Y"; then
          [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git commit -m \"$msg\"" || git commit -m "$msg"
        fi
        ;;
      9)
        local cb
        cb="$(git symbolic-ref --short HEAD 2>/dev/null || echo 'HEAD')"
        ui_info "Will push branch '$cb' to remote 'origin' (non-force)."
        if ui_confirm "Proceed with git push?" "N"; then
          [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git push -u origin \"$cb\"" || git push -u origin "$cb"
        fi
        ;;
      10)
        if ui_confirm "Pull latest changes from tracked upstream (git pull)?" "Y"; then
          [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git pull" || git pull
        fi
        ;;
      11) [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git fetch --all --prune" || git fetch --all --prune ;;
      12) git log --oneline --decorate --graph -n 20 ;;
      13)
        printf 'Tag name (e.g. v1.0.0): '
        local tag=""
        read -r tag || true
        [ -n "$tag" ] && { [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git tag \"$tag\"" || git tag "$tag"; }
        ;;
      14) git remote -v ;;
      15|0) return 0 ;;
    esac
  done
}
