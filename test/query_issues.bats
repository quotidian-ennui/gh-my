#!/usr/bin/env bats
# shellcheck disable=SC2329

bats_load_library bats-support
bats_load_library bats-assert

REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HELPER_FUNCTIONS_FILE="$REPO_ROOT/includes/helper_functions"
QUERY_ISSUES_FILE="$REPO_ROOT/includes/query_issues"

@test "query_issues_json_uses_std_graphql" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_ISSUES_FILE"

  local got_format=""
  local got_args=""
  local got_query=""

  helper::std_output_format() {
    got_args="$*"
    STD_OUTPUT_FORMAT="json"
    got_format="$STD_OUTPUT_FORMAT"
  }

  helper::std_graphql() {
    got_query="$1"
  }

  OPTIND=1
  query_issues -j

  assert_equal "$got_args" "-j"
  assert_equal "$got_format" "json"
  [[ "$got_query" == *'is:open is:issue user:@me archived:false'* ]] ||
    fail "query_issues should build expected issue query: $got_query"
}

@test "query_issues_table_mode_uses_default_format" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_ISSUES_FILE"

  local got_format=""
  local got_query=""

  helper::std_output_format() {
    STD_OUTPUT_FORMAT="table"
    got_format="$STD_OUTPUT_FORMAT"
  }

  helper::std_graphql() {
    got_query="$1"
  }

  OPTIND=1
  query_issues

  assert_equal "$got_format" "table"
  [[ "$got_query" == *'... on Issue {'* ]] ||
    fail "query_issues should request issue fields: $got_query"
}
