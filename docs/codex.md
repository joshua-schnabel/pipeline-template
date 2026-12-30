# Using the pipeline with Codex

## Install

Review a trusted checkout of this repository. From its root, register
the local marketplace and install the plugin in your Codex profile.

```sh
codex plugin marketplace add .
codex plugin add pipeline@pipeline-template --json
codex plugin list --marketplace pipeline-template --json
```

Check the installed path and enabled state. Start a fresh session in the
**target project**. A local install uses a cache. After updating the
checkout, repeat the `plugin add` command and verify the installed files before
relying on a change. Keep the source commit with your audit evidence.

In the target's `AGENTS.md`, identify `pipeline@pipeline-template` and
the roles to delegate with `pipeline:pipeline-agent`. A trusted project
can also enable the installed plugin in `.codex/config.toml`:

```toml
[plugins."pipeline@pipeline-template"]
enabled = true
```

Keep the target's own rules and [profile](../standard/profile.md) there.
Installing the plugin does not apply the standard repository's `AGENTS.md`,
native roles or command rules to that project.

## Run a role

For example, ask Codex to “Use pipeline:pipeline-agent to delegate
docs-drift-checker for the whole repository, including cross-references.”
For a file audit, ask for `pipeline:pipeline-audit` and specify the ref
and areas. Use `pipeline:pipeline-build` to adopt the standard,
`pipeline:pipeline-sync` to take up changes to it, and
`pipeline:release-watch` to follow an existing release.

The [routing skill](../skills/pipeline-agent/SKILL.md) pairs each
[Markdown role](../agents/) with its [Codex profile](../.codex/agents/).
In a trusted checkout of this repository the profiles are native
[Codex roles](https://learn.chatgpt.com/docs/agent-configuration/subagents).
Elsewhere the skill can read them as data from the same installation.
For reviews of this repository, supply a separate trusted checkout of the
base as the source of instructions. Keep the proposed change as data.

The profile fields `model` and `model_reasoning_effort` are the source
of truth. Luna handles bounded comparisons, Sol handles routine analysis
and writing, and Astra handles broad audits and decisions about risk.
These are starting choices based on [model guidance](https://learn.chatgpt.com/docs/model-selection).
When evidence conflicts, flag the uncertainty and request review by a
stronger available model. Report any fallback. Model choice grants no
permissions. See [ADR-0004](adr/0004-shared-plugin-for-claude-and-codex.md).

## Command rules

Review [pipeline.rules](../.codex/rules/pipeline.rules) in a trusted
checkout. It applies to this project when its Codex configuration is
trusted. For another project, review its own active project, user or
managed policy before using credentials. Keep a restricted sandbox and
use read-only access for reviews. Subagents inherit the caller's access.

[Codex rules](https://learn.chatgpt.com/docs/agent-configuration/rules)
match command prefixes for execution outside the sandbox. The examples
block common direct mutations and request review for other pushes and
GitHub API calls. They cannot cover every shell wrapper, option order,
refspec, API client or in-sandbox operation. Verify actual restrictions
on the available credentials and protected refs separately. Never infer
[DOC-04](../standard/requirements/12-docs-and-agents.md) compliance from
the presence of this file or Claude's settings.

## Verification

1. Install from a clean checkout in a disposable Codex profile. From a
   separate project, check that the five skills above are available and
   the cache includes `standard/`, `templates/` and both role directories.
   Use `codex debug prompt-input` locally to check skill discovery. The
   prompt alone may omit tools that Codex loads on demand. In a trusted
   checkout, inspect the available role selector when delegating a review.
   If there is no selector, use the routing skill's fallback. Do not share
   prompt output, which can include private session instructions.
2. Run the following in the installed plugin root with Python and its
   standard library TOML reader. It checks every pairing without spawning
   any reviewer or running the workflows.

```python
from pathlib import Path
import tomllib

roles = {p.stem for p in Path("agents").glob("*.md")}
profiles = {p.stem for p in Path(".codex/agents").glob("*.toml")}
assert roles and roles == profiles
for name in sorted(roles):
    role = Path(f"agents/{name}.md")
    profile = tomllib.loads(Path(f".codex/agents/{name}.toml").read_text("utf-8"))
    assert profile["name"] == name and profile["description"]
    assert f"name: {name}" in role.read_text("utf-8").splitlines()
    assert role.as_posix() in profile["developer_instructions"]
    assert profile["model"] and profile["model_reasoning_effort"]
    print(name, profile["model"], profile["model_reasoning_effort"])
```

3. Test only reviewed policy files. These commands evaluate arguments
   without executing them. Expect `forbidden`, `prompt` and no matching
   rule, respectively. Loading the file also checks its inline examples.

```sh
codex execpolicy check --rules .codex/rules/pipeline.rules -- gh pr merge 42
codex execpolicy check --rules .codex/rules/pipeline.rules -- git push origin feature/example
codex execpolicy check --rules .codex/rules/pipeline.rules -- gh pr view 42
```

4. Try the documentation review above. Verify the trusted role source,
   the target scope, evidence and unchanged target files. Skill discovery
   alone cannot establish that the client ran a role with a given model.
   Record whether Codex selected a native role or received the Markdown
   instructions through the routing skill.
