# Agent Instructions

Follow the project development rules in `docs/rule-patterns.md`.

Most important: always use Context7 MCP when library/API documentation, code
generation, setup, or configuration steps are needed. Resolve the library first
with `resolve_library_id`, then query the relevant docs with `query_docs`, and
prefer the returned current documentation over memory.
