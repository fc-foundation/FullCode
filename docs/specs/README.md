# Specs

Specs are grouped by project, with one folder per feature: `docs/specs/<project>/<NNN>-<feature-name>/`.

- `<project>` is the area of the repo the spec belongs to, in lowercase kebab-case.
- `<NNN>` is a zero-padded 3-digit index, assigned when the spec is created: the highest index in that project plus 1. Each project numbers its specs separately, starting at `001`.

Projects:
- [infra/](infra/) — Azure infrastructure, Terraform and the deployment pipeline.

| File | What it's for |
| --- | --- |
| `current-spec.md` in the feature's folder | What the feature must do, and why ([TEMPLATE.md](TEMPLATE.md)) |
| `current-plan.md` in the same folder | How it will be built, step by step ([PLAN-TEMPLATE.md](PLAN-TEMPLATE.md)) |
| [PROJECT-RULES.md](PROJECT-RULES.md) | Standing rules that every spec, plan and change follows |

Specs stay in the repo as the source of truth; update them when requirements change rather than letting them go stale.

## Workflow

Every command takes `<project> <feature-name>`, e.g. `/rush-spec-create infra key-vault`.

| Step | Command | What it does | Then you |
| --- | --- | --- | --- |
| 1 | `/rush-spec-create` | Writes `current-spec.md` | Approve the spec, or ask for changes |
| 2 | `/rush-spec-clarify` | Settles the spec's open questions with you. Skip it if there are none | Approve the spec |
| 3 | `/rush-spec-plan` | Writes `current-plan.md` | Approve the plan, or ask for changes |
| 4 | `/rush-spec-implement` | Carries out the approved plan. It only starts when you type it | Merge the pull requests |
| 5 | `/rush-spec-check` | Checks the result against every requirement | Nothing, if everything is met |

Step 4 runs step 5 for you before it marks anything `done`. You can also run `/rush-spec-check` on a finished spec at any time, to see whether the code still matches it.

## When you need a spec

Write a spec for anything that:
- adds or changes a feature
- adds, changes or removes an Azure resource
- costs money
- changes who or what has access, or what can be reached from the internet
- changes how deployments work

Small changes don't need one: fixing a typo, updating docs, or a routine version update that changes no Azure resource. They still need their own `feature/` branch, a pull request and a work item on the board. If a small change turns out to do something on the list above, stop and write a spec.

## Branches

Each spec has its own branch, created from the latest `main`: `feature/<project>-<NNN>-<feature-name>`, e.g. `feature/infra-009-key-vault`. The spec, the plan and the code are all committed there, and reach `main` in one pull request.

- Don't work on a spec on `main` or on another feature's branch. If there are uncommitted changes that belong to something else, Claude stops and asks.
- Every approval is a commit, so git records what you approved and when. The branch is pushed when the plan reaches its pull request step.
- After the pull request is merged, the branch is finished. The second pull request, which marks the work `done`, uses a new branch from `main` with `-done` on the end. A later change to the same spec uses `-2`, `-3` and so on. To see whether a branch was merged, run `gh pr list --state merged --head <branch>`.
- **Finding a spec:** a finished spec is on `main`, but one that's still being worked on may only be on its own branch. If it isn't on the current branch, run `git fetch`, then `git branch -a --list "*feature/*-<feature-name>*"`.

## Statuses

Specs and plans use the same statuses, on the `Status:` line at the top of the file:

| Status | Meaning | Set by |
| --- | --- | --- |
| `draft` | Not ready: it has a question that only you can answer | Claude |
| `in-review` | Ready for you to approve | Claude |
| `approved` | You approved it, so the next step can start | You, or Claude when you say so |
| `in-progress` | Being implemented | Claude |
| `done` | Implemented, and `/rush-spec-check` shows every requirement met | Claude |
| `replaced` | A newer spec took over. Specs only | Claude, when the newer spec is done |

- A spec stays `approved` while its plan is written and reviewed.
- If an approved spec or plan changes in a way that matters, it goes back to `in-review`. Changing a spec's requirements also sends an unfinished plan back.
- A replaced spec gets a `Replaced by:` line at the top. If only part of a spec is replaced, it stays `done` and the affected requirements say which spec replaced them.
- Specs 001 to 008 are older than this workflow. They have no stories or "Proven by" lines, and most have no plan. `/rush-spec-check` works on them too.

## Approving

To approve a spec or plan, say so in the chat, or change its Status to `approved` in the file. Only you can approve. If you run the next command while something is still `in-review`, it asks for your approval first.

A `draft` can't be approved, because one of its questions still needs your answer. `/rush-spec-clarify` settles those.

When you approve a **spec**, Claude:
1. Moves the assumptions left under Open questions to Decisions, because approving the spec accepts them.
2. Sets its Status to `approved`.
3. Adds each story that has no work item yet to the board, in Backlog, and links it in the spec.
4. Commits the spec as `Approve spec <project>/<NNN>-<feature-name>`.

When you approve a **plan**, Claude:
1. Sets its Status to `approved`.
2. Moves the stories to Ready.
3. Commits the plan as `Approve plan <project>/<NNN>-<feature-name>`.

If you change the Status in the file yourself, the next command does the remaining steps first.

## Stories and the board

All work is tracked on the [FullCode Site Project](https://github.com/orgs/fc-foundation/projects/3) board.

Each spec has at least one story: *As a (who), I want (what), so that (why).* A story is one work item on the board. Most specs need only one. Add another when part of the feature can be delivered on its own. A finished story stays in Done: a later change to the same spec gets a new one.

| Board column | A spec's stories are here when |
| --- | --- |
| Backlog | You approved the spec |
| Ready | You approved the plan |
| In progress | The plan is being carried out |
| In review | A pull request is waiting for you to merge |
| Done | Every requirement is met, and the last pull request is merged |

A story goes on the board when you approve its spec, not before, because the board is public.

### How Claude updates the board

Create a story, then put it in a column:

```sh
gh issue create --label story --assignee @me --title "<what, in a few words>" --body-file <file>
gh project item-add 3 --owner fc-foundation --url <issue-url>
gh project item-edit 3 --owner fc-foundation --url <issue-url> --field Status --value "Backlog"
```

If the `story` label doesn't exist yet, create it first: `gh label create story --description "A user story from a spec"`.

The body has the story, the spec's path and its progress. Keep the checklist up to date with `gh issue edit <number> --body-file <file>`, and leave out "Deployed" if nothing is deployed:

```md
As a <who>, I want <what>, so that <why>.

Spec: `docs/specs/<project>/<NNN>-<feature-name>/current-spec.md`

- [x] Spec approved
- [ ] Plan approved
- [ ] Pull request merged
- [ ] Deployed
- [ ] Every requirement checked
```

- **Naming the story in a pull request:** write `Story: #<number>`. Only the last pull request says `Closes #<number>`, because the board moves a story to Done as soon as a pull request that closes it is merged. Used any earlier, it would show work as done before it's deployed and checked.
- **In review:** when a pull request says `Closes`, the board moves the story to In progress a few seconds later. Set In review after that, and check that it stayed.
- **Small changes:** use a plain description instead of a story, a label such as `bug`, `documentation` or `enhancement`, and `Closes #<number>` in the pull request.
