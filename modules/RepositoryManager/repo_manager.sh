#!/usr/bin/env bash
# LocalGitSetup - Repository Connection, Creation, and Cloning Manager

lgs_init_local_repo() {
  local root_dir="$1"
  local target_dir="$2"
  local branch="${3:-main}"
  local gi_tpl="${4:-General}"
  local create_readme="${5:-1}"
  local dry_run="${6:-0}"

  if ! lgs_validate_dir "$target_dir"; then
    ui_fail "Directory does not exist: $target_dir"
    return 1
  fi

  if [ "$dry_run" -eq 1 ]; then
    ui_info "[DRY-RUN] Would run git init -b \"$branch\" in \"$target_dir\" (gitignore=$gi_tpl, readme=$create_readme)"
    return 0
  fi

  git -C "$target_dir" init -b "$branch" 2>/dev/null || {
    git -C "$target_dir" init
    git -C "$target_dir" symbolic-ref HEAD "refs/heads/$branch"
  }

  local tpl_file="$root_dir/templates/gitignore/${gi_tpl}.gitignore"
  if [ -f "$tpl_file" ] && [ ! -f "$target_dir/.gitignore" ]; then
    cp "$tpl_file" "$target_dir/.gitignore"
    ui_ok "Added .gitignore ($gi_tpl template)."
  fi

  if [ "$create_readme" -eq 1 ] && [ ! -f "$target_dir/README.md" ]; then
    local pname
    pname="$(basename "$target_dir")"
    sed -e "s/{{PROJECT_NAME}}/$pname/g" -e "s/{{PROJECT_DESCRIPTION}}/Initialized with LocalGitSetup./g" \
      "$root_dir/templates/README/README.template.md" > "$target_dir/README.md"
    ui_ok "Created starter README.md."
  fi

  lgs_log_action "GitInit" "$target_dir" "SUCCESS" "true" "branch=$branch"
}

lgs_connect_existing_wizard() {
  local root_dir="$1"
  local dry_run="${2:-0}"

  printf '\n=== CONNECT EXISTING LOCAL PROJECT TO GITHUB ===\n'
  printf 'Enter project folder path [default: %s]: ' "$PWD"
  local proj_dir=""
  read -r proj_dir || true
  proj_dir="${proj_dir:-$PWD}"

  if ! lgs_validate_dir "$proj_dir"; then
    ui_fail "Folder not found: $proj_dir"
    return 1
  fi

  if ! git -C "$proj_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    ui_info "This folder is not yet a Git repository."
    if ! ui_confirm "Initialize Git in \"$proj_dir\"?" "Y"; then return 0; fi
    printf 'Default branch [main]: '
    local br=""
    read -r br || true
    br="${br:-main}"
    printf 'Choose .gitignore template (General/Python/Node/Cpp/Java/Go/Rust) [General]: '
    local gi=""
    read -r gi || true
    gi="${gi:-General}"
    local mk_rd=0
    ui_confirm "Create starter README.md if missing?" "Y" && mk_rd=1
    lgs_init_local_repo "$root_dir" "$proj_dir" "$br" "$gi" "$mk_rd" "$dry_run"
  fi

  local cur_branch remotes uncommitted has_commits
  cur_branch="$(git -C "$proj_dir" symbolic-ref --short HEAD 2>/dev/null || echo 'main')"
  remotes="$(git -C "$proj_dir" remote -v 2>/dev/null || true)"
  uncommitted="$(git -C "$proj_dir" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  has_commits=0
  git -C "$proj_dir" rev-parse --verify HEAD >/dev/null 2>&1 && has_commits=1

  echo ""
  echo "Repository inspection ($proj_dir):"
  echo "  Current branch      : $cur_branch"
  echo "  Has commits         : $([ "$has_commits" -eq 1 ] && echo 'Yes' || echo 'No')"
  echo "  Uncommitted changes : $uncommitted item(s)"
  if [ -n "$remotes" ]; then
    echo "  Existing remotes    :"
    printf '%s\n' "$remotes" | sed 's/^/    /'
  else
    echo "  Existing remotes    : None"
  fi

  echo ""
  echo "A. Connect to an existing GitHub repository URL"
  echo "B. Create a new GitHub repository with gh"
  echo "C. Change existing 'origin' remote URL"
  echo "D. Add another named remote"
  echo "E. Cancel"
  printf 'Select [A-E]: '
  local act=""
  read -r act || true

  case "$act" in
    a|A|c|C)
      printf 'Enter GitHub repository URL (HTTPS or SSH): '
      local rurl=""
      read -r rurl || true
      if ! lgs_validate_remote_url "$rurl"; then
        ui_fail "Invalid remote URL (note: never embed tokens or passwords in URLs)."
        return 1
      fi
      if git -C "$proj_dir" remote get-url origin >/dev/null 2>&1; then
        local old_url
        old_url="$(git -C "$proj_dir" remote get-url origin)"
        ui_warn "Remote 'origin' already points to: $old_url"
        if ! ui_confirm "Replace 'origin' with $rurl?" "N"; then return 0; fi
        [ "$dry_run" -eq 0 ] && lgs_create_backup "$root_dir" "remote-change" "$proj_dir" >/dev/null
        [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git remote set-url origin \"$rurl\"" || git -C "$proj_dir" remote set-url origin "$rurl"
      else
        [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git remote add origin \"$rurl\"" || git -C "$proj_dir" remote add origin "$rurl"
      fi
      ui_ok "Remote 'origin' set to $rurl"
      if [ "$has_commits" -eq 1 ]; then
        if ui_confirm "Push branch '$cur_branch' to origin now (non-force)?" "N"; then
          [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git push -u origin \"$cur_branch\"" || git -C "$proj_dir" push -u origin "$cur_branch"
        fi
      else
        ui_info "Create your first commit before pushing (use Option 11 -> Git workflow helper)."
      fi
      ;;
    b|B)
      if ! command -v gh >/dev/null 2>&1; then ui_fail "GitHub CLI (gh) is required."; return 1; fi
      local default_name
      default_name="$(basename "$proj_dir")"
      printf 'New GitHub repository name [%s]: ' "$default_name"
      local rname=""
      read -r rname || true
      rname="${rname:-$default_name}"
      printf 'Visibility (public/private) [private]: '
      local vis=""
      read -r vis || true
      vis="${vis:-private}"
      if ui_confirm "Create $vis GitHub repo '$rname' and connect '$proj_dir'?" "N"; then
        if [ "$dry_run" -eq 1 ]; then
          ui_info "[DRY-RUN] gh repo create \"$rname\" --$vis --source=\"$proj_dir\" --remote=origin"
        else
          gh repo create "$rname" "--$vis" --source="$proj_dir" --remote=origin
        fi
      fi
      ;;
    d|D)
      printf 'New remote name (e.g. upstream): '
      local rn=""
      read -r rn || true
      printf 'Remote URL: '
      local ru=""
      read -r ru || true
      if [ -n "$rn" ] && lgs_validate_remote_url "$ru"; then
        [ "$dry_run" -eq 1 ] && ui_info "[DRY-RUN] git remote add \"$rn\" \"$ru\"" || git -C "$proj_dir" remote add "$rn" "$ru"
        ui_ok "Added remote '$rn'."
      else
        ui_fail "Invalid remote name or URL."
      fi
      ;;
  esac
}

lgs_clone_wizard() {
  local dry_run="${1:-0}"
  printf '\n=== CLONE A GITHUB REPOSITORY ===\n'
  printf 'Enter repository (owner/repo or full HTTPS/SSH URL): '
  local repo=""
  read -r repo || true
  [ -z "$repo" ] && return 0

  printf 'Destination parent folder [%s]: ' "$PWD"
  local dest=""
  read -r dest || true
  dest="${dest:-$PWD}"
  if ! lgs_validate_dir "$dest"; then
    ui_fail "Destination folder does not exist: $dest"
    return 1
  fi

  local rslug
  rslug="$(basename "$repo" .git)"
  if [ -e "$dest/$rslug" ]; then
    ui_fail "Target directory already exists: $dest/$rslug (will not overwrite)."
    return 1
  fi

  if [ "$dry_run" -eq 1 ]; then
    ui_info "[DRY-RUN] Would clone '$repo' into '$dest/$rslug'"
    return 0
  fi

  if command -v gh >/dev/null 2>&1 && ! printf '%s' "$repo" | grep -Eq '^(https://|git@)'; then
    gh repo clone "$repo" "$dest/$rslug"
  else
    git clone "$repo" "$dest/$rslug"
  fi
  ui_ok "Cloned repository to: $dest/$rslug"
  lgs_log_action "RepoClone" "$repo" "SUCCESS" "true" "dest=$dest/$rslug"
}

lgs_create_repo_wizard() {
  local dry_run="${1:-0}"
  if ! command -v gh >/dev/null 2>&1; then
    ui_fail "GitHub CLI (gh) is required to create repositories on GitHub."
    return 1
  fi
  printf '\n=== CREATE A NEW GITHUB REPOSITORY ===\n'
  printf 'Repository name: '
  local name=""
  read -r name || true
  if ! lgs_validate_repo_name "$name"; then
    ui_fail "Invalid repository name."
    return 1
  fi
  printf 'Description (optional): '
  local desc=""
  read -r desc || true
  printf 'Visibility (public/private) [private]: '
  local vis=""
  read -r vis || true
  vis="${vis:-private}"
  local do_clone=0
  ui_confirm "Clone locally after creation?" "Y" && do_clone=1

  echo ""
  echo "Summary: Create $vis repository '$name' (desc: '${desc:-none}', clone=$do_clone)"
  if ! ui_confirm "Confirm repository creation on GitHub?" "N"; then return 0; fi

  if [ "$dry_run" -eq 1 ]; then
    ui_info "[DRY-RUN] gh repo create \"$name\" --$vis --description \"$desc\""
    return 0
  fi
  local args=("$name" "--$vis" "--add-readme")
  [ -n "$desc" ] && args+=("--description" "$desc")
  [ "$do_clone" -eq 1 ] && args+=("--clone")
  gh repo create "${args[@]}"
  ui_ok "Repository '$name' created."
  lgs_log_action "RepoCreate" "$name" "SUCCESS" "true" "visibility=$vis"
}
