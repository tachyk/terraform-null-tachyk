# Contributing

Bug reports and patches are welcome.

## Developer Certificate of Origin

Contributions are submitted under the [Apache License, Version 2.0](LICENSE),
using the Developer Certificate of Origin (DCO) 1.1. Read the
[full DCO 1.1 text](https://developercertificate.org) before contributing.
No contributor license agreement (CLA) is required.

Sign off every commit. The sign-off records your name and email address, which
become part of the public Git history.

```sh
git config user.name "Your Name"
git config user.email "you@example.com"
git commit -s -m "feat: describe the change"
```

This adds a trailer at the end of the commit message:

```text
Signed-off-by: Your Name <you@example.com>
```

To sign off the latest commit before pushing, use `git commit --amend -s --no-edit`.
For several unmerged commits on your branch, use
`git rebase --signoff origin/main`.

CI checks every pull request. The sign-off must match the commit author.

Clean merge commits that introduce no changes of their own are exempt, as are
automated dependency updates in pull requests opened by Dependabot. Commits
already merged to `main` are not rechecked.
