#!/usr/bin/env bash
# Five-phase CI quality gate for the payment transaction ledger.
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

MAINTAINER_ID="241008872"
HIGH_VALUE_LIMIT="600"
TMP_DIR="$(mktemp -d)"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

pass() { printf 'PASS: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

validate_csv() {
  local file="$1"
  awk -F',' '
    BEGIN { expected="transaction_id,customer_id,amount,currency,status"; bad=0 }
    NR == 1 {
      if ($0 != expected) {
        print "Invalid header in " FILENAME > "/dev/stderr"; bad=1
      }
      next
    }
    {
      if (NF != 5) {
        printf "Line %d: expected 5 columns, got %d\n", NR, NF > "/dev/stderr"; bad=1
      }
      if ($1 == "" || $2 == "") {
        printf "Line %d: transaction_id/customer_id cannot be empty\n", NR > "/dev/stderr"; bad=1
      }
      if ($1 in seen) {
        printf "Line %d: duplicate transaction_id %s\n", NR, $1 > "/dev/stderr"; bad=1
      }
      seen[$1]=1
      if ($3 !~ /^[0-9]+([.][0-9][0-9])?$/ || ($3 + 0) <= 0) {
        printf "Line %d: amount must be a positive number with up to 2 decimals\n", NR > "/dev/stderr"; bad=1
      }
      if ($4 !~ /^[A-Z][A-Z][A-Z]$/) {
        printf "Line %d: currency must be a 3-letter uppercase code\n", NR > "/dev/stderr"; bad=1
      }
      if ($5 != "SUCCESS" && $5 != "FAILED") {
        printf "Line %d: status must be SUCCESS or FAILED\n", NR > "/dev/stderr"; bad=1
      }
    }
    END {
      if (NR < 2) { print "CSV must contain at least one transaction" > "/dev/stderr"; bad=1 }
      exit bad
    }
  ' "$file"
}

echo "=== Payment Ledger CI: five-phase quality gate ==="
echo "Maintainer ID: $MAINTAINER_ID"
echo "High-value threshold: $HIGH_VALUE_LIMIT"
echo

echo "[1/5] Data validation"
for csv in batches/batch1.csv batches/batch2.csv tests/sample_batches/sample.csv; do
  [[ -f "$csv" ]] || fail "Missing CSV file: $csv"
  validate_csv "$csv" || fail "CSV validation failed: $csv"
  echo "  Valid: $csv"
done
pass "All CSV files have valid structure and values"
echo

echo "[2/5] Bash syntax checking"
bash -n scripts/generate_ledger.sh
bash -n scripts/check_ledger.sh
pass "Both Bash scripts have valid syntax"
echo

echo "[3/5] Secret scanning"
# Look for common accidental credentials/private-key markers.
if grep -RInE \
  --exclude-dir=.git \
  --exclude='*.md' \
  --exclude='*.txt' \
  '(gh[pousr]_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|sk_(live|test)_[A-Za-z0-9]{12,}|-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----)' \
  .; then
  fail "Possible secret detected. Remove it before pushing."
fi
pass "No common hard-coded secret patterns detected"
echo

echo "[4/5] Functional test (diff -u)"
./scripts/generate_ledger.sh tests/sample_batches/sample.csv > "$TMP_DIR/actual_output.txt"
if ! diff -u tests/expected_output.txt "$TMP_DIR/actual_output.txt"; then
  fail "Functional test failed: generated output differs from expected_output.txt"
fi
pass "Generated sample ledger matches expected_output.txt"
echo

echo "[5/5] Markdown report generation"
{
  head -n 1 batches/batch1.csv
  tail -n +2 batches/batch1.csv
  tail -n +2 batches/batch2.csv
} > "$TMP_DIR/all_batches.csv"

./scripts/generate_ledger.sh "$TMP_DIR/all_batches.csv" > REPORT.md
[[ -s REPORT.md ]] || fail "REPORT.md was not generated"
pass "REPORT.md generated successfully"
echo
echo "=== CI QUALITY GATE PASSED ==="
