# Development Rule Patterns

**Status:** Target rules for new code and new features.  
**Last updated:** 2026-04-21.  
**State management decision:** Riverpod.

This document is the project contract for folder structure, layer boundaries,
code style, naming, documentation, and Dart 3 usage.

Existing legacy code does not need a broad rewrite just to match this document.
When a touched area is already being changed for product work, prefer moving it
toward these rules inside the agreed scope.

## 1. Documentation Source Rule

Before writing or changing code that depends on an external library, framework,
SDK, CLI, API, code generator, or setup/configuration convention, use Context7.

Required workflow:

1. Resolve the library with `resolve_library_id`.
2. Query the relevant current docs with `query_docs`.
3. Prefer the returned docs over memory or older examples.
4. If Context7 has no useful result, use official vendor docs and mention the
   fallback in the work summary.

For this decision pass, Riverpod docs were checked through Context7 library
`/rrousselgit/riverpod`, and Dart docs were checked through
`/websites/dart_dev`.

## 2. Target Folder Structure

Use feature-first organization. Keep all code owned by a feature under the same
feature directory, split by layer inside that feature.

```text
lib/
  main.dart
  app/
    app.dart
    routing/
    theme/
  core/
    config/
    errors/
    logging/
    network/
    persistence/
  shared/
    extensions/
    models/
    utils/
    widgets/
  features/
    <feature_name>/
      data/
        dto/
        <feature_name>_repository.dart
        <feature_name>_repository_provider.dart
        <feature_name>_service.dart
      domain/
        <feature_name>_use_case.dart
      ui/
        <feature_name>_screen.dart
        <feature_name>_state.dart
        <feature_name>_notifier.dart
        <feature_name>_provider.dart
        widgets/
```

Use `domain/` only when the feature has reusable or complex business rules.
Simple CRUD or simple view orchestration can stay in `ui/` notifier plus
`data/` repository.

Do not create global type-first folders such as `lib/services`,
`lib/repositories`, or `lib/providers` for feature-specific code. App-wide
infrastructure belongs in `core/`; generic UI and small reusable helpers belong
in `shared/`.

## 3. Layer Boundaries

The project uses three conceptual layers:

```text
UI -> Domain (optional) -> Data
```

Rules:

- UI never imports, instantiates, or calls a service directly.
- UI should not perform data mutation directly through repositories. It sends
  user events to a Riverpod notifier/controller or a use case.
- Repositories are the single source of truth for model data and data mutation.
- Services are stateless wrappers around external systems such as APIs, files,
  platform channels, SDK clients, or persistence engines.
- Domain use cases may coordinate multiple repositories or enforce business
  rules. They should not know about Flutter widgets.
- Data flows down to UI as state. Events flow up from UI through notifiers or
  use cases.

Allowed dependency direction:

```text
ui widget -> ui provider/notifier
ui provider/notifier -> domain use case
ui provider/notifier -> data repository provider
domain use case -> data repository
data repository -> service
service -> external API/SDK/storage
```

Disallowed:

```text
ui -> service
ui -> direct SDK/API/storage
service -> ui
repository -> ui
shared -> feature
```

## 4. Riverpod Rules

Use Riverpod as the state management and dependency injection mechanism.

App setup:

- Wrap the app with `ProviderScope` directly at `runApp`.
- Keep `ProviderScope` outside `MyApp` so tests can override providers cleanly.
- Add `ProviderObserver` only when useful for debugging or reporting.

Provider ownership:

- Define providers next to the layer they expose.
- Repository providers belong in `data/`.
- UI state notifiers and screen-facing providers belong in `ui/`.
- Cross-feature providers are rare; put them in `core/` only when they are truly
  app-wide.

Provider style:

- Prefer Riverpod generator annotations for new non-trivial providers and
  notifiers once the dependency setup is approved.
- Use top-level `final` providers for simple dependency wiring when codegen is
  not part of the agreed scope.
- Prefer `Notifier` or `AsyncNotifier` for screen state and user actions.
- Represent async UI state with `AsyncValue` and handle loading, error, and data
  states in the UI.
- Use `autoDispose` for parameterized providers unless there is an explicit
  cache/lifetime reason not to.
- Use Dart 3 records or small value classes for provider family parameters with
  multiple values. Avoid mutable `List` or `Map` parameters.

`Ref` usage:

- Use `ref.watch` in build methods and provider bodies when reactive updates are
  needed.
- Use `ref.read` in callbacks and notifier methods.
- Do not use `ref.watch` inside callbacks, listeners, or notifier methods.
- Use `ref.listen` for imperative effects such as snack bars, navigation, or
  reporting, and keep those effects out of pure build logic.
- Use `ref.onDispose` for cleanup only.

Testing:

- Create a fresh `ProviderContainer` or `ProviderScope` per test.
- Inject fakes with provider overrides.
- Prefer faking repositories or services instead of mocking generated notifiers.

## 5. Repository And Service Rules

Repository responsibilities:

- Own cached/current model state for the feature.
- Normalize DTOs or raw service responses into app models.
- Contain refresh, persistence, optimistic update, retry, and error mapping
  policy when those concerns exist.
- Expose clear methods or streams/futures for the rest of the app.

Service responsibilities:

- Wrap one external boundary.
- Expose async operations or streams.
- Avoid holding app state.
- Avoid importing Flutter UI or Riverpod UI providers.

If a feature needs both local and remote data, the repository decides merge and
priority rules. UI should receive one coherent state source.

## 6. Dart And Effective Dart Style

Naming:

- Classes, enums, typedefs, extensions, and type parameters use
  `UpperCamelCase`.
- Files, directories, and packages use `lowercase_with_underscores`.
- Variables, parameters, methods, and functions use `lowerCamelCase`.
- Import prefixes use `lowercase_with_underscores`.
- Acronyms longer than two letters are capitalized like words:
  `HttpClient`, not `HTTPClient`.
- Choose names by domain meaning first. Avoid abbreviations unless they are more
  common than the full phrase.

Imports:

- Prefer relative imports within `lib/`.
- Do not import another package's `src/`.
- Do not use paths that reach into or out of `lib/`.
- Keep import groups tidy: Dart SDK, Flutter/packages, then local imports.

Types and declarations:

- Annotate return types and parameter types on functions and methods.
- Annotate fields and top-level variables when inference is not obvious.
- Prefer `final` for values that do not change.
- Prefer `const` constructors and literals where supported.
- Prefer private declarations unless a symbol is intentionally part of a
  feature API.
- Use class modifiers deliberately: `final class` for concrete classes that are
  not extension points, `sealed class` for closed state/result hierarchies, and
  `abstract interface class` for repository/service contracts when an interface
  is useful.

Documentation:

- Public APIs should have `///` doc comments.
- Start docs with a single-sentence summary.
- Explain contract, intent, and edge cases instead of restating the name.
- Use `[identifier]` links for in-scope types, parameters, and members.
- Private helpers need docs only when the why is not obvious.

Formatting and linting:

- Let `dart format` format code. Do not hand-align style.
- Keep lines readable; prefer 80 characters when practical.
- Use braces for control flow.
- Use the configured Flutter lints as the baseline.
- Add Riverpod lint/custom lint only as part of an agreed dependency/setup
  change.

## 7. Dart 3 Usage Level

New code should be Dart 3 idiomatic, but not clever for its own sake.

Use by default:

- `sealed class` for closed UI states, command results, failures, and other
  finite state models.
- `switch` expressions for enum/sealed-class mapping when they improve
  exhaustiveness and clarity.
- Object/list/map patterns for parsing and validation when they reduce branching
  noise.
- `if-case` for local destructuring or guarded type checks.
- Records for small local multiple-return values or Riverpod family parameters.
- Class modifiers for API intent.

Avoid overuse:

- Do not use records for public, long-lived domain models. Use named classes.
- Do not deeply nest patterns if a small helper method is clearer.
- Do not convert every `if` into a `switch`; readability wins.

## 8. Validation Policy

Do not run broad format/analyze/test commands until the change scope is agreed.

Default validation order after scope approval:

1. Run the smallest relevant formatter command for changed Dart files.
2. Run the smallest relevant analyzer command.
3. Run targeted tests for the touched feature.
4. Broaden to full `flutter analyze` or full test suite only when the scope or
   risk justifies it.

For documentation-only changes, no Dart formatter/analyzer is required.

## 9. Feature Checklist

Before adding or changing a feature, confirm:

- The feature lives under `lib/features/<feature_name>/`.
- UI has no direct service/API/SDK/storage access.
- Data mutation goes through the repository SSOT.
- Riverpod providers are placed next to their owner layer.
- Async UI state handles loading, error, and data.
- Public API naming, imports, and docs follow Effective Dart.
- Dart 3 features are used where they make the code clearer or safer.
- Format/analyze/test commands match the agreed scope.
