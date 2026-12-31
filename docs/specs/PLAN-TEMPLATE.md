# Plan: <Feature Name>

Status: draft | in-review | approved | in-progress | done

Spec: [current-spec.md](current-spec.md)

## Summary
What will be different when this is finished, in a few sentences.

## Check before approving
- Anything that changes Azure or GitHub, costs money or is hard to undo.
- Assumptions this plan makes. Write "None" if there are none.

## Steps
Each step names the requirements it covers (R1, R2...). Claude does every step except the ones marked **You**.

1. [ ] Step, with the files it changes (R1).
2. [ ] Run every check under "Before the pull request". All of them must pass.
3. [ ] Commit, push and open a pull request that names the story. Move the story to In review.
4. [ ] **You:** merge the pull request.
5. [ ] Deploy each target from `main`, then run it again to confirm `No changes.` (R2).
6. [ ] Run `/rush-spec-check`. Every requirement must be met.
7. [ ] Record the result below, set the spec and plan to `done`, and open a second pull request that closes the story. Merging it finishes the work.

If nothing needs deploying, leave out step 5, run `/rush-spec-check` before opening the pull request, and finish everything in that one pull request.

## Verification
**Before the pull request**
- The checks that don't need a deployment, and the requirements they prove.

**After deployment**
- The checks that do, and the requirements they prove.

## Undoing it
How to go back if something goes wrong.

## Notes
Filled in during the work: anything done differently from the plan, and why.

## Check result
Filled in at the end: the `/rush-spec-check` result for each requirement, with links to the evidence.
