#!/usr/bin/env bats
# shellcheck disable=SC2329

bats_load_library bats-support
bats_load_library bats-assert

REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HELPER_FUNCTIONS_FILE="$REPO_ROOT/includes/helper_functions"

@test "helper_gh_api_adds_headers" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local calls=()

  gh() {
    calls+=("$*")
  }

  helper::gh_api graphql --paginate

  assert_equal "${calls[0]}" "api -H $GH_REST_API_VERSION -H $GH_ACCEPT graphql --paginate"
}

@test "helper_compress_query_strips_newlines" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  output=$(helper::compressQuery $'line one\nline two\n')

  assert_equal "$output" "line oneline two"
}

@test "helper_std_output_format_sets_json" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"

  STD_OUTPUT_FORMAT="table"
  OPTIND=1
  helper::std_output_format -j

  assert_equal "$STD_OUTPUT_FORMAT" "json"
}

@test "helper_std_graphql_json_mode" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local log_file="$BATS_TEST_TMPDIR/gh.log"
  local log_contents=""
  local output=""

  gh() {
    printf '%s\n' "$*" >>"$log_file"
    printf '%s\n' '{"ok":true}'
  }

  STD_OUTPUT_FORMAT="json"
  output=$(helper::std_graphql $'query line\nnext line')
  log_contents=$(cat "$log_file")

  assert_equal "$output" '{"ok":true}'
  [[ "$log_contents" == *"api graphql --paginate --raw-field query=query linenext line --jq $STD_JQ_FILTER"* ]] ||
    fail "helper::std_graphql should call gh graphql with jq filter in json mode: $log_contents"
}

@test "helper_std_graphql_table_mode" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local log_file="$BATS_TEST_TMPDIR/gh.log"
  local log_contents=""
  local output=""

  gh() {
    printf '%s\n' "$*" >>"$log_file"
    printf '%s\n' 'table-output'
  }

  STD_OUTPUT_FORMAT="table"
  output=$(helper::std_graphql 'query line')
  log_contents=$(cat "$log_file")

  assert_equal "$output" 'table-output'
  [[ "$log_contents" == *"api graphql --paginate --raw-field query=query line --template="* ]] ||
    fail "helper::std_graphql should call gh graphql with template in table mode: $log_contents"
}

@test "helper_is_repo_true_when_gh_repo_view_succeeds" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"

  gh() {
    return 0
  }

  run helper::is_repo
  assert_success
}

@test "helper_is_repo_false_when_gh_repo_view_fails" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"

  gh() {
    return 1
  }

  run helper::is_repo
  assert_failure
}

@test "helper_repo_info_formats_owner_and_repo" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  gh() {
    printf '%s\n' '{"name":"gh-my","owner":{"login":"quotidian-ennui"}}'
  }

  output=$(helper::repo_info)

  assert_equal "$output" 'quotidian-ennui/gh-my'
}

@test "helper_my_github_orgs_filters_excluded_orgs" {
  export GH_MY_IGNORE_ORGS='skip-me'
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  gh() {
    printf '%s\n' 'keep-one' 'skip-me' 'keep-two'
  }

  output=$(helper::my_github_orgs)

  assert_equal "$output" 'keep-one keep-two'
}

@test "helper_for_each_my_github_org_table_mode" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  helper::my_github_orgs() {
    echo 'org-one org-two'
  }

  callback() {
    printf 'callback:%s:%s:%s\n' "$1" "$2" "$3"
  }

  output=$(helper::for_each_my_github_org table callback extra-one extra-two)

  [[ "$output" == *'🏛️ org-one'* ]] || fail "helper::for_each_my_github_org should print org heading in table mode: $output"
  [[ "$output" == *'callback:org-one:extra-one:extra-two'* ]] || fail "helper::for_each_my_github_org should pass org and callback args: $output"
  [[ "$output" == *'callback:org-two:extra-one:extra-two'* ]] || fail "helper::for_each_my_github_org should iterate every org: $output"
}

@test "helper_for_each_my_github_org_json_mode" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  helper::my_github_orgs() {
    echo 'org-one'
  }

  callback() {
    printf 'callback:%s:%s\n' "$1" "$2"
  }

  output=$(helper::for_each_my_github_org json callback extra-one)

  assert_equal "$output" 'callback:org-one:extra-one'
}

@test "helper_list_my_org_repos_lists_each_org" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  helper::my_github_orgs() {
    echo 'org-one org-two'
  }

  gh() {
    if [[ "$1" == 'repo' && "$2" == 'list' ]]; then
      printf '%s/repo\n' "$3"
      return 0
    fi
    return 1
  }

  output=$(helper::list_my_org_repos)

  assert_equal "$output" $'org-one/repo\norg-two/repo'
}

@test "helper_gh_whoami_prefers_configured_user" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  gh() {
    if [[ "$*" == 'config get user -h github.com' ]]; then
      printf '%s\n' 'alice'
      return 0
    fi
    return 1
  }

  output=$(helper::gh_whoami)

  assert_equal "$output" 'alice'
}

@test "helper_gh_whoami_falls_back_to_auth_status" {
  # shellcheck disable=SC1090
  source "$HELPER_FUNCTIONS_FILE"
  local output=""

  gh() {
    if [[ "$*" == 'config get user -h github.com' ]]; then
      return 1
    fi
    if [[ "$*" == 'auth status -h github.com' ]]; then
      printf '%s\n' '  ✓ Logged in to github.com account bob (/tmp/hosts.yml)'
      return 0
    fi
    return 1
  }

  output=$(helper::gh_whoami)

  assert_equal "$output" 'bob'
}
