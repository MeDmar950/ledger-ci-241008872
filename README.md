# Graded Assignment — Payment Ledger CI

**Student ID:** `241008872`  
**Repository:** `ledger-ci-241008872`  
**Maintainer ID:** `241008872`  
**High-value threshold:** `600` (`500 + last_digit(2) * 50`)

## What this project does

This repository simulates a small FinTech payment transaction ledger. Bash scripts validate CSV transaction batches, generate a Markdown ledger, and run a five-phase CI quality gate through GitHub Actions.

The required GitHub Actions job name is **`ledger-ci-gate`**.

## Repository structure

```text
.
├── .gitignore
├── .github/workflows/ci.yml
├── batches/
│   ├── batch1.csv
│   └── batch2.csv
├── scripts/
│   ├── generate_ledger.sh
│   └── check_ledger.sh
└── tests/
    ├── sample_batches/sample.csv
    └── expected_output.txt
```

## CSV format used in this implementation

The transaction CSV header is:

```csv
transaction_id,customer_id,amount,currency,status
```

Rules enforced by the validator:
- Exactly five columns.
- Transaction ID and customer ID must not be empty.
- Transaction IDs must be unique within each CSV file.
- Amount must be positive, with at most two decimal places.
- Currency must be a three-letter uppercase code (for example `EGP`).
- Status must be `SUCCESS` or `FAILED`.

> **Important assignment note:** The accessible portion of the supplied Notion page showed the required repository layout, CI phases, Student ID formula, and setup steps, but did not expose the detailed instructions beneath section 2A. The CSV schema, example transactions, validation rules, and report layout in this project are therefore a complete, consistent implementation based on the stated goal—not a claim that these exact sample values were prescribed by the TA. Compare them with the remaining assignment instructions if your course page specifies a different schema.

## Run locally on Ubuntu

Install Git and Bash if needed:

```bash
sudo apt update
sudo apt install git bash -y
```

Make scripts executable:

```bash
chmod +x scripts/*.sh
```

Generate a report for one batch:

```bash
./scripts/generate_ledger.sh batches/batch1.csv
```

Run all five CI phases:

```bash
./scripts/check_ledger.sh
```

A successful run ends with:

```text
=== CI QUALITY GATE PASSED ===
```

The generated `REPORT.md` is intentionally ignored by Git and is uploaded by GitHub Actions as an artifact named `payment-ledger-report`.

## GitHub setup and required two-PR demonstration

### A. Bootstrap the repository and register the status check

The assignment asks you to register a dummy workflow **before** creating the branch ruleset. This ZIP contains the final workflow, so follow this sequence when creating the GitHub repository:

1. Create a **Public** empty repository named `ledger-ci-241008872` on GitHub. Do not add a README, license, or `.gitignore` on GitHub.
2. On your Ubuntu machine, extract this ZIP and enter the project directory.
3. Before the first push, temporarily replace `.github/workflows/ci.yml` with the dummy workflow shown below.
4. Commit and push that dummy workflow to `main`.
5. Wait until the `Payment Ledger CI` workflow has run successfully at least once and the job `ledger-ci-gate` appears in Actions.
6. Create the `Protect Main` branch ruleset described below.
7. Restore the final `ci.yml` from this ZIP on a feature branch and complete PR #1.

Temporary dummy workflow:

```yaml
name: Payment Ledger CI

on:
  push:
    branches:
      - main
  pull_request:
    branches:
      - main

jobs:
  ledger-ci-gate:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4
      - name: Register CI gate
        run: echo "CI gate registered!"
```

Example commands for the bootstrap stage (run inside the extracted project folder):

```bash
git init -b main
git add .gitignore .github/workflows/ci.yml
git commit -m "Bootstrap repository and register ledger-ci-gate"
git remote add origin https://github.com/YOUR_GITHUB_USERNAME/ledger-ci-241008872.git
git push -u origin main
```

Replace `YOUR_GITHUB_USERNAME` with your actual GitHub username. If GitHub asks you to authenticate, use the browser sign-in flow or a GitHub Personal Access Token; do not use your account password as the Git HTTPS password.

### B. Protect `main`

On GitHub open **Settings → Rules → Rulesets → New ruleset → New branch ruleset**.

Configure:
- Ruleset name: `Protect Main`
- Enforcement status: `Active`
- Target branches: `Include default branch`
- Enable **Require a pull request before merging**
- Required approvals: `0`
- Enable **Require status checks to pass**
- Enable **Require branches to be up to date before merging**
- Add required status check: `ledger-ci-gate`

Save the ruleset. Confirm that direct pushes to `main` are blocked and PRs require a successful check.

### C. PR #1 — Build the real pipeline

After the dummy workflow is registered and `main` is protected:

```bash
git checkout -b feature/build-pipeline
```

Restore the final `.github/workflows/ci.yml` from this ZIP, and make sure all project files are present. Then:

```bash
chmod +x scripts/*.sh
./scripts/check_ledger.sh
git add .
git commit -m "Build payment ledger CI pipeline"
git push -u origin feature/build-pipeline
```

On GitHub create a Pull Request:
- Base: `main`
- Compare: `feature/build-pipeline`

Wait for `ledger-ci-gate` to pass, then merge PR #1.

### D. PR #2 — Prove that a broken change is blocked

After PR #1 is merged, create a branch:

```bash
git checkout main
git pull origin main
git checkout -b test/broken-ledger-data
```

Introduce a deliberate invalid value into `batches/batch1.csv`, for example change one transaction status from `SUCCESS` to `PENDING`. Then:

```bash
git add batches/batch1.csv
git commit -m "Test CI rejection of invalid transaction status"
git push -u origin test/broken-ledger-data
```

Open PR #2 into `main`. The `ledger-ci-gate` check should fail, and GitHub should block the merge.

To fix it, change `PENDING` back to `SUCCESS`:

```bash
git add batches/batch1.csv
git commit -m "Fix invalid transaction status"
git push
```

The PR should rerun. Once the status check is green, GitHub should allow the merge. Capture screenshots of the failed check (before fix) and successful check (after fix), plus the PRs and ruleset, for your submission.

## What the five CI phases do

1. **Data validation:** validates both production batches and the five-row sample fixture.
2. **Bash syntax checking:** runs `bash -n` on both scripts.
3. **Secret scanning:** searches for common accidental token and private-key patterns.
4. **Functional testing:** generates the sample report and compares it with `tests/expected_output.txt` using `diff -u`.
5. **Markdown report publishing:** generates `REPORT.md` from both production batches. GitHub Actions uploads it as a downloadable artifact.

## Important

- Keep the repository **Public** if required by the course instructions for your GitHub plan.
- Do not push secrets or access tokens into the repository.
- The CI workflow runs on pushes to `main` and on Pull Requests targeting `main`.
- The required job name must remain exactly `ledger-ci-gate`.
