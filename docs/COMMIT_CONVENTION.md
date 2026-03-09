# Commit Convention

This project uses [Conventional Commits](https://www.conventionalcommits.org/).

## Format

```
<type>: <short description>
```

## Types

| Type | When to Use |
|------|-------------|
| `feat` | New feature or capability |
| `fix` | Bug fix |
| `docs` | Documentation only |
| `chore` | Build, tooling, dependency updates |
| `refactor` | Code restructuring without behaviour change |
| `test` | Adding or updating tests |
| `ci` | CI/CD pipeline changes |
| `perf` | Performance improvement |

## Rules

- Description is lowercase, imperative mood ("add", not "adds" or "added")
- No period at the end
- 72 character limit on subject line
- Breaking changes: add `!` after the type (`feat!: remove deprecated endpoint`)
