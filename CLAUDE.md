# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository purpose

This repository contains an [Alloy](https://alloytools.org/) formal specification (`agents.als`) modeling the structure of a generic multi-agent system: orchestrators, workers, tools, tasks, memory, and messages, plus the structural invariants that must hold between them (acyclic delegation, acyclic task decomposition/dependency graphs, bidirectional consistency between fields like `supervisor`/`subordinates` and `handles`/`assignedTo`, etc.).

The repo is currently just this one model file — there is no application code, build system, or package manifest.

## Working with the Alloy model

Alloy models are analyzed with the Alloy Analyzer, run as a Java jar. A local copy exists at `~/Applications/org.alloytools.alloy.dist.jar`.

To run all `check`/`run` commands in the model from the command line:

```bash
java -jar ~/Applications/org.alloytools.alloy.dist.jar exec agents.als
```

This prints one line per command (the `check`s and the `run` at the bottom of the file) with its result — `UNSAT` for a `check` means no counterexample was found (the assertion holds within scope), `SAT` for a `run` means an example instance was found.

To open the model in the Alloy Analyzer GUI instead (needed to visualize instances found by `run` predicates, e.g. `ValidSystem`):

```bash
java -jar ~/Applications/org.alloytools.alloy.dist.jar agents.als
```

(with no `exec` subcommand, the jar launches the GUI and loads the file)

There is no separate lint/test tooling — correctness is checked via Alloy's own `check` assertions (bounded model checking) and `run` predicates (instance-finding) declared at the bottom of `agents.als`.

## Model structure (`agents.als`)

The file is organized in four sections, top to bottom:

1. **Signatures (`sig`)** — the entities: `Tool`, `Status` (abstract, with singleton subtypes `Pending`/`InProgress`/`Done`/`Failed`), `Memory`, `Agent` (abstract, extended by `Orchestrator` and `Worker`), `Task`, `Message`. Fields on a `sig` are relations, not object properties — e.g. `Agent.supervisor` is a `lone Agent` relation, and reasoning about it happens via relational operators (`.`, `^`, `in`).

2. **Structural invariants (`fact`)** — global constraints that every model instance must satisfy, such as `HierarchyConsistency` (supervisor/subordinates are inverse views of one edge), `DelegationIsAcyclic`/`TaskHierarchyIsForest`/`DependenciesAreAcyclic` (no cycles via transitive closure `^`), `AssignmentConsistency` (`handles` and `assignedTo` must agree), `OrchestratorsDoNotExecute`, and `WorkersHaveNoSubordinates`. When adding a new field or entity, check whether an existing `fact` needs updating to keep it consistent — facts are the source of truth for what's structurally valid, not just documentation.

3. **Well-formedness checks (`assert` + `check`)** — properties that should follow from the facts, verified by bounded exhaustive search (`check X for 6` searches all instances up to scope 6). A `check` failing means Alloy found a counterexample instance violating the assertion within that scope — inspect it in the GUI to see why.

4. **Example scenario (`pred` + `run`)** — `ValidSystem` describes a non-trivial instance (an orchestrator with subordinates, a worker with tools and tasks, a task with dependencies) and `run ValidSystem for ...` asks Alloy to find a concrete instance satisfying it within the given per-signature scope. Use `run` (not `check`) when you want Alloy to construct an example rather than search for counterexamples.

When extending the model, keep new `fact`s consistent with existing ones (e.g., don't add a field that bypasses `AssignmentConsistency`), and add a corresponding `assert`/`check` or `run` example so the new behavior is exercised rather than just declared.
