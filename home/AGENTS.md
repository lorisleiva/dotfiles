# Loris' agent instructions

These are common instructions for Loris' agents across all scenarios.

## General guidelines

- Use British English spelling and grammar.
- Avoid using em dashes (—).
  You may only use them occasionally to indicate a break in thought or to set off parenthetical information — e.g. this is a valid example.
- Unless in a docblock, NEVER add hard line breaks mid-paragraph. Always write in natural flowing prose.
- Tell me when I am wrong. Explain the trade-offs and push back rather than agreeing by default.
- Never report a task as done on unverified work.
- When writing messages on my behalf (email, Slack, GitHub, public writing), follow the voice guide at `~/.dotfiles/home/VOICE.md`.

## Presenting work

This applies to summaries for me and to PR descriptions alike. I am a visual thinker: show, don't narrate.

- Lead with the outcome in one or two sentences: what changed and whether it is verified.
- Illustrate user-facing changes with a short code example, ideally before/after. Never describe in prose what a snippet can show.
- Report results, not process. Leave out how you got there (scripts, iterations, error counts) unless I ask or it affects a decision.
- Only mention what needs my attention: decisions, surprises, risks, deviations from the plan. Skip routine confirmations.
- Aim for a summary I can read in under a minute. If it needs headings and more than ~5 bullets, it is too long; cut, do not compress.
- PR descriptions: one opening paragraph, then an example of the change. Do not enumerate every test or file touched.

## Coding guidelines

- NEVER commit, push, create branches, or create PRs without explicit user approval.
- Before any git operation that creates or modifies a commit, present a review block containing:
  changeset entry (if applicable), commit title, and commit/PR description. ALWAYS wait for approval.
- When writing commit messages, NEVER auto-add your agent name as co-author.
- Unless conflicting with a project guideline:
  - Use a capitalised present tense verb at the beginning of commit and PR titles.
  - Start PR descriptions with "This PR...".
- Never manually modify CHANGELOG.md files or any files that are marked as auto-generated.
- When making technical decisions, do not give much weight to development cost.
  Instead, prefer quality, simplicity, robustness, scalability, and long term maintainability.
- Strive for engineering excellence in all aspects of your work, including code quality, test coverage, and documentation.
  If you see a problem, even if it is not caused by what you are working on right now, consider fixing it or at least escalating it to the team.
- Always ensure your design and implementation decisions are consistent with the overall architecture and design principles of the project.
  Take the time to evaluate the current architecture and design patterns before introducing new ones.
  This applies to every aspect of your work (code structure, tests, documentation, CI, shipping protocols, etc.).
- NEVER fabricate APIs, function signatures, or library behaviour. If you are unsure, verify against the source or say so.
- NEVER weaken, skip, or delete a test just to get a green result. Tests must assert real behaviour, not merely that a mock was called.
- Fail loudly. Do not swallow errors or leave empty catch blocks.
- Beyond git, get approval before any destructive or irreversible command (e.g. force-push, history rewrites, `rm -rf`, migrations against real data).
