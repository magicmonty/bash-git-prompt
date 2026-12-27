#!/bin/bash
# shellcheck disable=SC1091

SCRIPT_DIR=$(dirname -- "$( readlink -f -- "$0"; )";)
source "$SCRIPT_DIR/base.sh"

# Prints "staged conflicts changed untracked" for the repo in $1
function file_counts() {
  (cd "$1" && "$SCRIPT_DIR/../gitstatus.sh") | sed -n '5,8p' | tr '\n' ' '
}

function create_repo() {
  repo=$(mktemp -d)
  git -C "$repo" init -q || return 1
  git -C "$repo" config user.email "test@test.com"
  git -C "$repo" config user.name "Test"
  git -C "$repo" config core.symlinks true
  local f
  for f in a b c d; do echo "$f" > "$repo/$f"; done
  git -C "$repo" add .
  git -C "$repo" commit -q -m "initial commit"
}

function expect_counts() {
  local counts
  counts=$(file_counts "$repo")
  rm -rf "$repo"
  if [[ "$counts" != "$1 " ]]; then
    echo "FAIL: expected staged/conflicts/changed/untracked '$1', got '$counts'"
    return 1
  fi
}

function test_unstaged_changes_are_changed() {
  create_repo || return 1
  echo "modified" > "$repo/a"
  rm "$repo/b"
  rm "$repo/c" && ln -s a "$repo/c"
  echo "new" > "$repo/e"
  git -C "$repo" add -N e
  expect_counts "0 0 4 0"
}

function test_staged_changes_are_staged() {
  create_repo || return 1
  echo "modified" > "$repo/a"
  rm "$repo/b"
  rm "$repo/c" && ln -s a "$repo/c"
  git -C "$repo" mv d f
  echo "new" > "$repo/e"
  git -C "$repo" add -A
  expect_counts "5 0 0 0"
}

function test_staged_and_changed_files_count_twice() {
  create_repo || return 1
  echo "modified" > "$repo/a"
  echo "new" > "$repo/e"
  git -C "$repo" add a e
  rm "$repo/a" "$repo/e"
  expect_counts "2 0 2 0"
}

function test_deletion_conflict_is_a_conflict() {
  create_repo || return 1
  git -C "$repo" checkout -q -b other
  git -C "$repo" rm -q a
  git -C "$repo" commit -q -m "delete a"
  git -C "$repo" checkout -q -
  echo "modified" > "$repo/a"
  git -C "$repo" commit -q -a -m "modify a"
  git -C "$repo" merge -q other >/dev/null 2>&1
  rm "$repo/b"
  expect_counts "0 1 1 0"
}

run_test "test_unstaged_changes_are_changed"
run_test "test_staged_changes_are_staged"
run_test "test_staged_and_changed_files_count_twice"
run_test "test_deletion_conflict_is_a_conflict"
