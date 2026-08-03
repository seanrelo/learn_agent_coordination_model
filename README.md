# Agent Coordination Model

A formal [Alloy](https://alloytools.org/) specification of the structure of a generic multi-agent system — orchestrators, workers, tools, tasks, memory, and messages — along with the structural invariants that any valid instance of such a system must satisfy.

The model lives in [`agents.als`](agents.als).

## Requirements

- Java 17+ (`java -version` to check)
- The Alloy Analyzer, distributed as a single jar. Download the latest `org.alloytools.alloy.dist.jar` from the [Alloy releases page](https://github.com/AlloyTools/org.alloytools.alloy/releases) if you don't already have it.

## Running the model

From the repository root, run every `check` and `run` command declared in the file:

```bash
java -jar /path/to/org.alloytools.alloy.dist.jar exec agents.als
```

This prints one line per command, e.g.:

```
00. check HierarchyStaysAcyclic     0       UNSAT
01. check AssignedTasksHaveAnAgent     0       UNSAT
02. check NoOrphanDependency       0       UNSAT
03. run   ValidSystem              0    1/1     SAT
```

- `UNSAT` on a `check` means Alloy searched for a counterexample within the given scope and found none — the assertion holds.
- `SAT` on a `run` means Alloy found a concrete instance satisfying the predicate.

To explore the model interactively (e.g. to visualize the instance found by `ValidSystem`), open it in the Alloy Analyzer GUI instead:

```bash
java -jar /path/to/org.alloytools.alloy.dist.jar agents.als
```

## What the model describes

The specification defines a small set of entities and the rules governing how they relate:

- **`Agent`** (abstract) — either an `Orchestrator` or a `Worker`. Each agent has a set of `tools` it can invoke, at most one `memory` store, at most one `supervisor`, a set of `subordinates`, and a set of `Task`s it currently `handles`.
- **`Task`** — has dependencies (`dependsOn`), an optional parent (for decomposition into subtasks), an optional assigned agent, and a `status` (`Pending`, `InProgress`, `Done`, or `Failed`).
- **`Message`** — sent `from` one agent `to` another, optionally `about` a task.
- **`Tool`** and **`Memory`** — capabilities and private state, respectively.

### Invariants enforced by the model

- Supervisor/subordinate links are consistent in both directions, and the delegation hierarchy is acyclic (no agent can transitively supervise itself).
- Task decomposition (`parent`) and task dependencies (`dependsOn`) each form acyclic graphs.
- `handles` and `assignedTo` always agree — a task is handled by an agent if and only if it's assigned to that agent.
- Memory stores are exclusive: each one belongs to exactly one agent.
- Orchestrators coordinate but never execute tasks directly (`handles` is always empty for an `Orchestrator`).
- Workers are leaves in the delegation hierarchy (no `subordinates`).
- No agent ever sends itself a message.

These are declared as Alloy `fact`s, so they constrain every instance Alloy considers — not just checked after the fact.

### Well-formedness checks

Three `assert`/`check` pairs confirm properties that should follow from the facts above (e.g. that the delegation hierarchy really does stay acyclic), each checked exhaustively up to a bounded scope of 6.

### Example scenario

The `ValidSystem` predicate describes a small, non-trivial valid instance (an orchestrator with subordinates, a worker with both tools and tasks, and a task with dependencies), and the accompanying `run` command asks Alloy to construct a concrete example of it.

## Extending the model

When adding new fields or entities, check whether existing `fact`s need updating to keep them consistent, and add a corresponding `assert`/`check` or `run` example so the new behavior is exercised rather than just declared.
