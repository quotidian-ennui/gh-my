set positional-arguments
set unstable
set script-interpreter := ['/usr/bin/env', 'bash', '-eo', 'pipefail']

[private]
@help:
    just --list --list-prefix "  "

[doc("Run shellcheck + shfmt")]
[group("housekeeping")]
lint: fmt shellcheck

[doc("Run all the checks")]
[group("dev")]
check: test

[doc("Run unit tests")]
[group("dev")]
[script]
test suite="test":
    readonly SUITE="{{ suite }}"
    mkdir -p build/reports
    "{{ justfile_directory() }}/test/run.sh" --formatter tap --report-formatter junit --output build/reports "$SUITE"

[doc("Run shellcheck")]
[group("housekeeping")]
@shellcheck:
    shellcheck gh-my
    shellcheck includes/query_*
    shellcheck includes/helper_*
    shellcheck -s bash test/*.bats
    shellcheck test/*.sh

[doc("Run shfmt")]
[group("housekeeping")]
[script]
fmt:
    shfmt -i 2 -w gh-my
    for file in "{{ justfile_directory() }}"/includes/*; do
      shfmt -i 2 -w "$file"
    done
    for file in "{{ justfile_directory() }}"/test/*.bats; do
      shfmt -i 2 -ln bats -w "$file"
    done
    for file in "{{ justfile_directory() }}"/test/*.sh; do
      shfmt -i 2 -w "$file"
    done

alias format := fmt

[doc("Cleanup")]
[group("housekeeping")]
clean:
    rm -rf ./build
    -docker rmi gh-my-bats:latest
    -docker image prune -f
