#!/usr/bin/env bash
# Generate a deterministic Markdown ledger from one CSV batch.
set -euo pipefail

MAINTAINER_ID="241008872"
HIGH_VALUE_LIMIT="600"
INPUT_FILE="${1:-}"

if [[ -z "$INPUT_FILE" ]]; then
  echo "Usage: $0 <input.csv>" >&2
  exit 2
fi

if [[ ! -f "$INPUT_FILE" || ! -r "$INPUT_FILE" ]]; then
  echo "Error: cannot read input file: $INPUT_FILE" >&2
  exit 2
fi

awk -F',' -v maintainer="$MAINTAINER_ID" -v limit="$HIGH_VALUE_LIMIT" '
BEGIN {
  expected = "transaction_id,customer_id,amount,currency,status"
}
NR == 1 {
  if ($0 != expected) {
    print "Error: invalid CSV header." > "/dev/stderr"
    exit 3
  }
  next
}
{
  total++
  if ($5 == "SUCCESS") {
    successful++
    successful_amount += $3
  } else if ($5 == "FAILED") {
    failed++
  }
  if (($3 + 0) >= (limit + 0)) high_value++
  rows[total] = sprintf("| %s | %s | %.2f | %s | %s |", $1, $2, $3, $4, $5)
}
END {
  if (NR < 2) {
    print "Error: CSV contains no transactions." > "/dev/stderr"
    exit 4
  }
  printf "# Payment Transaction Ledger\n\n"
  printf "- Maintainer ID: %s\n", maintainer
  printf "- High-value threshold: %s.00\n\n", limit
  printf "## Summary\n\n"
  printf "| Metric | Value |\n|---|---:|\n"
  printf "| Total transactions | %d |\n", total
  printf "| Successful transactions | %d |\n", successful
  printf "| Failed transactions | %d |\n", failed
  printf "| Successful amount total | %.2f |\n", successful_amount
  printf "| High-value transactions | %d |\n\n", high_value
  printf "## Transactions\n\n"
  printf "| Transaction ID | Customer ID | Amount | Currency | Status |\n"
  printf "|---|---|---:|---|---|\n"
  for (i = 1; i <= total; i++) print rows[i]
}
' "$INPUT_FILE"
