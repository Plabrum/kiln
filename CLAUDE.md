# kiln

Learning project: a vector + row store database in Mojo, built as spikes. See NOTES.md for design notes and the spike plan.

## Mojo toolchain: nightly

- This repo tracks **nightly Mojo** (`mojo>=1.4.0.dev0` from https://whl.modular.com/nightly/simple/, configured in pyproject.toml). It matches the official `mojo-syntax` skill and the nightly docs, which both follow the latest Mojo.
- Run code with `uv run mojo run <file>`; build with `uv run mojo build <file>`.
- Move to the latest nightly: `uv lock --upgrade-package mojo && uv sync`, then `claude plugin marketplace update modular` so the skills match.

## Mojo knowledge: don't trust training data

The Mojo API changes faster than model training data. Before writing or fixing Mojo:
1. Use the `mojo-syntax` skill (plugin `mojo-skills@modular`, enabled in .claude/settings.json). A hook (.claude/hooks/mojo-skill-gate.sh) blocks the first `.mojo` edit of a session until the skill is loaded.
2. Look up anything else in the `mojo-docs` MCP server (.mcp.json) or https://mojolang.org/llms.txt.
3. Trust the compiler over both when they disagree. Don't record Mojo API notes in this repo: they go stale with each nightly.
