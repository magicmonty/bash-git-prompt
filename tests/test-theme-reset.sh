#!/bin/bash
# shellcheck disable=SC1091

SCRIPT_DIR=$(dirname -- "$( readlink -f -- "$0"; )";)
source "$SCRIPT_DIR/base.sh"

function test_reset_switches_themes() (
  GIT_PROMPT_THEME=Default
  source "$SCRIPT_DIR/../gitprompt.sh"
  git_prompt_config
  local default_prefix="$GIT_PROMPT_PREFIX"
  local default_start="$PROMPT_START"
  local default_end="$PROMPT_END"

  GIT_PROMPT_THEME=Single_line_username_repo
  git_prompt_reset
  git_prompt_config
  if [[ "$GIT_PROMPT_THEME_NAME" != Single_line_username_repo ||
        "$GIT_PROMPT_PREFIX" != *'_USERNAME_REPO_'* ||
        "$PROMPT_START" == "$default_start" || "$PROMPT_END" == "$default_end" ]]; then
    echo "Expected the single-line theme and its prompt layout after reset"
    return 1
  fi

  GIT_PROMPT_THEME=Default
  git_prompt_reset
  git_prompt_config
  if [[ "$GIT_PROMPT_THEME_NAME" != Default || "$GIT_PROMPT_PREFIX" != "$default_prefix" ||
        "$PROMPT_START" != "$default_start" || "$PROMPT_END" != "$default_end" ]]; then
    echo "Expected the original default theme and prompt layout after reset"
    return 1
  fi
)

function write_custom_theme() {
  cat > "$1" <<THEME
  override_git_prompt_colors() {
    GIT_PROMPT_THEME_NAME=Custom
    GIT_PROMPT_PREFIX='$2'
    GIT_PROMPT_END_USER='$2'
    GIT_PROMPT_END_ROOT='$2'
  }
  reload_git_prompt_colors Custom
THEME
}

function test_reset_reloads_edited_custom_theme() (
  GIT_PROMPT_THEME=Custom
  GIT_PROMPT_THEME_FILE=$(mktemp) || return 1
  trap 'rm -f -- "$GIT_PROMPT_THEME_FILE"' EXIT
  GIT_PROMPT_START='user prompt start'
  write_custom_theme "$GIT_PROMPT_THEME_FILE" original || return 1
  source "$SCRIPT_DIR/../gitprompt.sh"
  git_prompt_config
  if [[ "$GIT_PROMPT_PREFIX" != original || "$PROMPT_END" != original ]]; then
    echo "Expected the original custom theme"
    return 1
  fi

  write_custom_theme "$GIT_PROMPT_THEME_FILE" updated || return 1
  git_prompt_reset
  git_prompt_config
  if [[ "$GIT_PROMPT_PREFIX" != updated || "$PROMPT_END" != updated ||
        "$PROMPT_START" != "$GIT_PROMPT_START" ]]; then
    echo "Expected the edited custom theme and the configured prompt start"
    return 1
  fi
)

run_test test_reset_switches_themes
run_test test_reset_reloads_edited_custom_theme
