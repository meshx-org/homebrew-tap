# Releases

## Automated

A tool's release sends a `formula-update` `repository_dispatch` here, with `client_payload` `{ formula, tag }`, which starts [`update.yml`](.github/workflows/update.yml):

| Formula | Sent by | Tags |
| ------- | ------- | ---- |
| `yel` | `release.yml` in [meshx-org/yel](https://github.com/meshx-org/yel) (run by hand, from main) | `pre-alpha-<n>` |
| `meshx` | `meshx.yaml` in [meshx-org/meshx](https://github.com/meshx-org/meshx), for a `meshx-v<version>` tag | `meshx-v<x.y.z>` |

Each sends it with an octo-sts token whose trust policy lives here (`.github/chainguard/yel-release.sts.yaml`, `meshx-release.sts.yaml`) and grants only that workflow `contents: write` here, which `repository_dispatch` needs.

`update.yml` can also be run by hand (Actions, formula update, Run workflow: the formula and the tag). It:

1. skips a tag at or below the one the formula has (releases can land out of order),
2. downloads the release's assets and writes `Formula/<formula>.rb` with `scripts/<formula>.sh`,
3. opens a PR from `release/<formula>-<tag>` with an octo-sts token (`.github/chainguard/formula-update.sts.yaml`), its commit signed by GitHub,
4. queues auto-merge on it and closes this formula's open PRs for older tags.

The PR merges itself once the required `brew test-bot` checks pass. If one fails, the PR stays open and the formula stays where it was.

## By hand

```sh
gh release download pre-alpha-3 -R meshx-org/yel -D tmp -p 'yel-*.tar.gz'
scripts/yel.sh pre-alpha-3 tmp > Formula/yel.rb
```

## Adding a formula

A `scripts/<formula>.sh <tag> <assets dir>` that prints the formula, the formula's repository, tag pattern and asset patterns in `update.yml`'s "Check inputs" step and its `workflow_dispatch` choices, and a trust policy for the release workflow that sends the dispatch.

## What this relies on

- The [octo-sts](https://github.com/apps/octo-sts) GitHub App installed on meshx-org, for this repository and the ones whose releases dispatch here.
- **Allow auto-merge** on.
- A ruleset on `main` requiring the `test-bot (ubuntu-24.04)` and `test-bot (macos-15)` checks, with no required approvals. Without required checks auto-merge merges at once; with a required approval it waits for a person.
