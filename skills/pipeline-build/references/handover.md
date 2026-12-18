# Handing a step to the maintainer

Building the pipeline alternates between an agent's part and the maintainer's.
A handover that is vague costs a round trip; one that is precise is done in
minutes.

## Form

```markdown
**Your part — <what, in five words>**

Why now: <what is blocked until this is done>

1. <click path or command, copied from setup.md>
2. …

Check afterwards: <the requirement ID and its command>

I continue with <next step> once you confirm.
```

- Copy the steps from `${CLAUDE_PLUGIN_ROOT}/standard/setup.md`; do not
  paraphrase a click path.
- Fill in the project's names from the profile. A command the maintainer has
  to edit before running is half a handover.
- Never ask for a secret's value, and never offer to set it. The maintainer
  pastes it into GitHub or runs the `gh secret set` command themselves.
- One handover per waiting point. If two maintainer steps are due at once,
  give both, in `setup.md`'s order.

## When a step cannot be verified yet

Some checks only pass later. Say so instead of reporting them green.

| Situation | What is true | What to report |
|---|---|---|
| Workflows merged, rulesets not yet added | gates report but do not block | "gates run; not required until setup step 4" |
| Scheduled workflow merged to `dev` only | it never runs (pitfall `PIT-05`) | "inactive until the next release" |
| No image published yet | compare mode treats every finding as new | "first scan is effectively strict" |
| No release yet | `SIG-05` and `SIG-06` cannot be checked | `N/A`, with the step that will make them checkable |
| Tag ruleset not yet added | anyone with push rights can create a `v*` tag; `REL-16` fails | "open until the first release went through (setup step 6)" |

## The three orders that lock a repository

Repeat these to the maintainer at the step they apply to.

1. **Require a check only after it has reported.** Otherwise every pull
   request waits forever (pitfall `PIT-03`).
2. **Restrict tags only after the app has pushed one.** Otherwise a
   misconfigured app leaves nobody able to release.
3. **Delete a repository secret only after its environment copy is
   confirmed.** Otherwise the jobs that need it fail in between.
