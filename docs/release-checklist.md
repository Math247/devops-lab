# Release checklist

Steps to follow before publishing changes. This repository is already public, so **anything pushed is visible at once, including on branches**. Do steps 1 to 4 before `git push`, not after.

## 1. Review the whole diff

- [ ] Fetch the published state and list what changed, including new files:

  ```bash
  git fetch origin
  git status --short
  git diff origin/main
  ```

  `git diff` does not show untracked files. Open each file marked `??`.

- [ ] Read every line. If a line cannot be explained, do not publish it.
- [ ] After committing, confirm what will be sent:

  ```bash
  git log origin/main..HEAD --stat
  ```

## 2. Look for secrets

- [ ] No `.env`, key or state file is tracked. Only `.env.example` should appear:

  ```bash
  git ls-files | grep -iE '\.env|\.pem$|\.key$|tfstate|tfvars'
  ```

- [ ] Search the files, including new ones, for suspicious words, and check each result:

  ```bash
  git grep --untracked -niE 'password|secret|token|api_?key|AKIA|BEGIN .*PRIVATE'
  ```

  Some matches are expected: `.gitignore`, the documentation, the flashcards, one fake message in the tests and the example Secret in the Kubernetes lab.

- [ ] Search the full history. A deleted file is still there:

  ```bash
  git log --all --oneline -G 'AKIA|BEGIN .*PRIVATE'
  ```

If a real secret was pushed, **revoke it first**. Deleting the file or rewriting history does not make it safe again.

## 3. Look for internal data

- [ ] Search files and history for the employer's name, client names, internal domains, IP addresses and ticket numbers. Replace `TERM`, and do not write the real terms in this file:

  ```bash
  git grep --untracked -niE 'TERM'
  git log --all --oneline -i -G 'TERM'
  ```

- [ ] Check the author emails and commit messages. Only your personal address and GitHub's own `noreply@github.com` (merge commits) should appear:

  ```bash
  git log --all --format='%an <%ae> | %cn <%ce>' | sort -u
  git log --all --format='%s%n%b'
  ```

- [ ] Kubernetes and Terraform are described as study, never as production experience.

## 4. Run the checks

- [ ] All of these pass:

  ```bash
  make lint
  make test
  make security
  make build
  ```

- [ ] The exercise manifests in `labs/kubernetes` are the broken originals, not solved versions.

## 5. MIT license

There is no license yet. Without one, others can read the code but have no clear permission to reuse it.

- [ ] Confirm that you own the code and that your employment contract allows you to publish it.
- [ ] Add a `LICENSE` file with the [MIT text](https://choosealicense.com/licenses/mit/), the current year and your name.
- [ ] Mention the license at the end of the README.

## 6. Publish

`main` is protected, so every change goes through a pull request.

- [ ] Create a branch, commit, push and open the pull request:

  ```bash
  git switch -c my-change
  git add -A
  git status
  git commit
  git push -u origin HEAD
  gh pr create
  ```

- [ ] Read the **Files changed** tab, then merge only when `checks` and `image` are green.

## 7. GitHub settings

- [ ] Set the description and topics. Kubernetes and Terraform are left out of the topics because they are only study here:

  ```bash
  gh repo edit --description "Small Python API with tests, a non-root container image and a CI pipeline with security checks"
  gh repo edit --add-topic devops,docker,github-actions,fastapi,python,ci-cd
  ```

- [ ] In **Settings → Advanced Security**, enable Dependabot alerts, secret scanning and push protection.
- [ ] In **Settings → Branches**, confirm that `main` still requires a pull request and both checks.

## 8. Final check

- [ ] Open the repository in a private browser window and read it as a visitor would.
- [ ] Follow the README in a fresh clone:

  ```bash
  git clone https://github.com/Math247/devops-lab.git /tmp/devops-lab-check
  cd /tmp/devops-lab-check
  make run
  ```
