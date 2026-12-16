#!/usr/bin/env bats
# shellcheck disable=SC2329

bats_load_library bats-support
bats_load_library bats-assert

REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HELPER_FUNCTIONS_FILE="$REPO_ROOT/includes/helper_functions"
QUERY_DEPLOYMENTS_FILE="$REPO_ROOT/includes/query_deployments"

@test "query_deployments_repo_json_dispatches_repo_path" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_DEPLOYMENTS_FILE"

  local got_repo=""
  local got_format=""

  internal::repo_deploys() {
    got_repo="$1"
    got_format="$2"
  }

  OPTIND=1
  query_deployments -r acme/repo -j

  assert_equal "$got_repo" "acme/repo"
  assert_equal "$got_format" "json"
}

@test "query_deployments_org_topic_json_dispatches_org_path" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_DEPLOYMENTS_FILE"

  local got_query=""
  local got_format=""

  internal::org_deploys() {
    got_query="$1"
    got_format="$2"
  }

  OPTIND=1
  query_deployments -o acme -t platform -j

  assert_equal "$got_query" "org:acme topic:platform"
  assert_equal "$got_format" "json"
}

@test "query_deployments_all_orgs_json_keeps_callback_args" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  # shellcheck disable=SC1090
  source "$QUERY_DEPLOYMENTS_FILE"

  local got_query=""
  local got_format=""

  helper::for_each_my_github_org() {
    local callback="$2"

    "$callback" "my-org" "$3" "$4"
  }

  internal::org_deploys() {
    got_query="$1"
    got_format="$2"
  }

  OPTIND=1
  query_deployments -g -t platform -j

  assert_equal "$got_query" "org:my-org topic:platform"
  assert_equal "$got_format" "json"
}
