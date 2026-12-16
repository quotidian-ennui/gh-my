#!/usr/bin/env bats
# shellcheck disable=SC2329

bats_load_library bats-support
bats_load_library bats-assert

REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HELPER_FUNCTIONS_FILE="$REPO_ROOT/includes/helper_functions"
QUERY_PRS_FILE="$REPO_ROOT/includes/query_prs"

@test "query_prs_json_dispatches_direct_query" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_PRS_FILE"

  local got_query=""
  local got_format=""
  local got_url_first=""

  _prs_repo_query() {
    echo 'repo:seed'
  }

  _prs_do_query() {
    got_query="$1"
    got_format="$2"
    got_url_first="$3"
  }

  OPTIND=1
  query_prs -j

  assert_equal "$got_query" "repo:seed"
  assert_equal "$got_format" "json"
  assert_equal "$got_url_first" "false"
}

@test "query_prs_all_orgs_json_keeps_json_through_callback" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_PRS_FILE"

  local got_query=""
  local got_format=""
  local got_url_first=""

  _prs_repo_query() {
    echo 'repo:seed'
  }

  helper::for_each_my_github_org() {
    local callback="$2"

    "$callback" "my-org" "$3" "$4"
  }

  _prs_do_query() {
    got_query="$1"
    got_format="$2"
    got_url_first="$3"
  }

  OPTIND=1
  query_prs -gj

  [[ "$got_query" == *"org:my-org"* ]] || fail "query_prs should build org query in -g mode: $got_query"
  assert_equal "$got_format" "json"
  assert_equal "$got_url_first" "false"
}

@test "query_prs_org_option_builds_org_query" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_PRS_FILE"

  local got_query=""
  local got_format=""

  _prs_repo_query() {
    echo 'repo:seed'
  }

  _prs_do_query() {
    got_query="$1"
    got_format="$2"
  }

  OPTIND=1
  query_prs -o acme -j

  [[ "$got_query" == *"org:acme"* ]] || fail "query_prs should target requested org: $got_query"
  assert_equal "$got_format" "json"
}
