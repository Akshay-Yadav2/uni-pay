# Contributing to Uni Pay

## Branches and commits

Create each branch from current `main`. Use `feature/<netid>/<short-name>` for feature work. Keep changes focused and use clear commit messages.

For implementation work, follow RED/GREEN/REFACTOR:

1. **RED:** write a failing test.
2. **GREEN:** write the smallest change that makes it pass.
3. **REFACTOR:** improve the code while tests stay green.

Use these prefixes for implementation commits:

- `[RED]` for a failing test or scenario.
- `[GREEN]` for the change that makes it pass.
- `[REFACTOR]` for a cleanup that keeps tests passing.

Use TDD for code behavior and Cucumber BDD scenarios for user-facing behavior. Documentation-only changes do not need artificial RED or GREEN commits.

## Test locally

Run the relevant checks before opening a pull request:

```bash
bundle exec rspec
bundle exec cucumber
bin/rubocop
bin/brakeman
```

## Pull requests

1. Push your focused branch and open a pull request against `main`.
2. Explain the change and list tests run.
3. Request reviews from the relevant team members.
4. Wait for CI checks and approval before merging.

Do not merge your own pull request without the required review and passing CI.
