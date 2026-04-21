# Development Rule Patterns

## Context7 Documentation Rule

Before writing or changing code that depends on an external library, framework,
SDK, CLI, API, or setup/configuration convention, use Context7 to verify the
current documentation.

Required workflow:

1. Run `resolve_library_id` to identify the correct Context7 library ID.
2. Run `query_docs` against that library ID for the specific API, setup step,
   configuration option, or code pattern being used.
3. Base the implementation on the returned version-specific documentation.
4. Prefer documented APIs and examples over memory of older behavior.
5. If Context7 has no relevant result, fall back to the official vendor docs and
   mention that fallback in the work summary.

Canonical instruction:

```text
Always use Context7 MCP when library/API documentation, code generation, setup,
or configuration steps are needed, without requiring the user to explicitly ask.
```

This rule is meant to reduce stale-agent mistakes, deprecated API usage, and
hallucinated configuration patterns.

## General Implementation Rules

- Follow existing project architecture and naming before adding new patterns.
- Keep changes scoped to the requested behavior.
- Run the smallest relevant validation command after code changes.
- Update docs when behavior, setup, or project conventions change.
