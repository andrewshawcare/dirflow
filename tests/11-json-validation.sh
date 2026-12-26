#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# All workflows must stop before the next sequential step, even if the
# failed script printed something that looks usable before exiting.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flow="$tmp/flow"
stage="$flow/01-check"
mkdir -p "$stage"
export MARKER="$tmp/ran"
cat > "$flow/02-consume" <<'SH'
#!/bin/bash
touch "$MARKER"
SH
cat > "$stage/check" <<'SH'
#!/bin/bash
echo partial
echo rejected >&2
exit 23
SH
chmod +x "$flow/02-consume" "$stage/check"

assert_stopped() {
    local status=0
    ./dirflow.sh "$flow" > "$tmp/out" 2> "$tmp/err" || status=$?
    [[ $status = "$1" && ! -s "$tmp/out" && ! -e "$MARKER" ]]
    if [[ $# = 2 ]]; then grep -Fq "$2" "$tmp/err"; fi
}

assert_stopped 23 rejected
echo 'count=2' > "$stage/.loop"
assert_stopped 23 rejected
rm "$stage/.loop"
mkdir "$stage/branch"
mv "$stage/check" "$stage/branch/"
printf '%s\n' 'condition=true' 'on_true=branch' > "$stage/.conditional"
assert_stopped 23 rejected
rm "$stage/.conditional"
printf '%s\n' 'condition=false' 'on_skip=error' > "$stage/.filter"
assert_stopped 1
rm "$stage/.filter"
printf '%s\n' '#!/bin/bash' 'echo sibling' > "$stage/sibling"
chmod +x "$stage/sibling"
for workers in 0 1 3; do
    echo "workers=$workers" > "$stage/.parallel"
    assert_stopped 23 rejected
done

# Exercise the optional example when its tools are available.
if command -v schema-once >/dev/null && command -v jq >/dev/null; then
    example=examples/11-json-validation
    [[ $(./dirflow.sh "$example" <<< '{"name":"Ada"}') = 'Hello, Ada!' ]]
    rm -r "$stage"
    cp -R "$example" "$stage"
    assert_stopped 1 'stdin/name: must be string' <<< '{"name":42}'
    rm "$stage/customer.schema.json"
    assert_stopped 2 'customer.schema.json' <<< '{"name":"Ada"}'
fi
