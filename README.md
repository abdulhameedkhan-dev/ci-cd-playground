# CI/CD playground

A dummy site for practising a CI/CD pipeline:
**pull request → checks → approval → merge to main → automatic deploy → live check.** No manual deploy step.

It deploys to GitHub Pages, so nothing here needs a server or secrets.

## The pipeline

```
 PR opened ──► CI "checks" ──► review + approval ──► merge to main
                                                        │
                                  CI runs again on main ◄┘
                                          │ success
                                          ▼
                      Deploy: gate ──► deploy ──► verify live site
```

| File | What it does |
| --- | --- |
| `scripts/check.sh` | The checks: one H1, title length, meta description, image alt, no secrets, no TODO. Run it locally before pushing. |
| `.github/workflows/ci.yml` | Runs `check.sh` on every PR to main and every push to main. The check is called `checks`. |
| `.github/workflows/deploy.yml` | Starts when CI finishes on main. **Gate** refuses unless CI passed for the exact commit that is still the top of main. **Deploy** builds and publishes that commit. **Verify** fetches the live page and looks for the commit id in it. |
| `.github/CODEOWNERS` | Changes to `.github/` and `scripts/` need the owner's review. |
| `.github/pull_request_template.md` | What every PR must say. |

## Safety rules

- **Only merged code deploys.** The deploy starts from a CI run of a *push* to main, never from a PR run or another branch.
- **Exact commit.** The gate checks the commit is still the top of main and that its CI passed. If someone merged again meanwhile, the older run stops and the newer commit deploys after its own CI.
- **On/off switch.** Repository variable `DEPLOY_ENABLED` must be `true`. Set it to `false` to stop all deploys at once.
- **One deploy at a time.** `concurrency: production-deploy`, never cancelled half-way.
- **Least privilege.** Each job gets only the permissions it needs. Actions are pinned (checkout to its commit).
- **Environment.** The deploy job runs in the `github-pages` environment, which only main may use. For a real site the host's deploy hook URL is stored there as a secret, never in the code.
- **Prove it is live.** The verify job fails if the live page does not show the new commit.
- **Rollback = revert.** Revert the PR, merge the revert; it deploys the same way.

## One-time setup (repository Settings)

1. **Pages** → Build and deployment → Source: **GitHub Actions**.
2. **Secrets and variables → Actions → Variables** → New variable `DEPLOY_ENABLED` = `true`.
3. **Rules → Rulesets** (or Branches) → new ruleset for `main`:
   - Require a pull request before merging (approvals: 1 if a second person reviews, 0 when practising alone).
   - Require status checks to pass: `checks`; require branches to be up to date.
   - Require conversation resolution; block force pushes; restrict deletions.
4. **Environments → github-pages** → Deployment branches: `main` only. (Optional: Required reviewers, to approve each deploy.)

## Practise

1. Create a branch: `git checkout -b practice/change-text`.
2. Edit the sentence in `site/index.html`, run `bash scripts/check.sh`, commit, push, open a PR.
3. Watch **checks** go green. Try breaking it (add a second `<h1>`) and watch it go red and block the merge.
4. Merge. Open **Actions → Deploy** and watch gate → deploy → verify.
5. Open the site and see the new commit id at the bottom.
6. Set `DEPLOY_ENABLED=false`, merge again, and see the gate skip the deploy. Set it back.
