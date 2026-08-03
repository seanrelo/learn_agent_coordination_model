module agents

-- ============================================================
-- Structural model of a generic multi-agent system
-- Entities: Agent (Orchestrator/Worker), Tool, Task, Memory, Message
-- ============================================================

sig Tool {}

abstract sig Status {}
one sig Pending, InProgress, Done, Failed extends Status {}

sig Memory {}

abstract sig Agent {
  tools:        set Tool,     -- capabilities this agent can invoke
  memory:       lone Memory,  -- private state/context, at most one store
  supervisor:   lone Agent,   -- who this agent reports to (none = root)
  subordinates: set Agent,    -- agents delegated to by this agent
  handles:      set Task      -- tasks currently owned/executed by this agent
}

sig Orchestrator extends Agent {}
sig Worker extends Agent {}

sig Task {
  dependsOn:  set Task,  -- must complete before this task can start
  parent:     lone Task, -- decomposition into subtasks
  assignedTo: lone Agent,
  status:     one Status
}

sig Message {
  from:  one Agent,
  to:    one Agent,
  about: lone Task  -- optional reference to the task being discussed
}

-- ------------------------------------------------------------
-- Structural invariants
-- ------------------------------------------------------------

-- supervisor/subordinates are two views of the same edge
fact HierarchyConsistency {
  all a, b: Agent | b in a.subordinates iff a = b.supervisor
}

-- delegation graph has no cycles (an agent can't (in)directly supervise itself)
fact DelegationIsAcyclic {
  no a: Agent | a in a.^subordinates
}

-- task decomposition forms a forest, not a graph with cycles
fact TaskHierarchyIsForest {
  no t: Task | t in t.^parent
}

-- task dependency graph has no cycles
fact DependenciesAreAcyclic {
  no t: Task | t in t.^dependsOn
}

-- "handles" and "assignedTo" must agree (bidirectional consistency)
fact AssignmentConsistency {
  all a: Agent, t: Task | t in a.handles iff t.assignedTo = a
}

-- an agent never messages itself
fact NoSelfMessaging {
  no m: Message | m.from = m.to
}

-- each memory store belongs to exactly one agent
fact MemoryIsExclusive {
  all m: Memory | one a: Agent | a.memory = m
}

-- orchestrators coordinate, they don't execute tasks directly
fact OrchestratorsDoNotExecute {
  all o: Orchestrator | no o.handles
}

-- workers are leaves in the delegation hierarchy
fact WorkersHaveNoSubordinates {
  all w: Worker | no w.subordinates
}

-- ------------------------------------------------------------
-- Well-formedness checks
-- ------------------------------------------------------------

assert HierarchyStaysAcyclic {
  no a: Agent | a in a.^subordinates
}
check HierarchyStaysAcyclic for 6

assert AssignedTasksHaveAnAgent {
  all t: Task | some t.assignedTo implies t.assignedTo in Agent
}
check AssignedTasksHaveAnAgent for 6

assert NoOrphanDependency {
  all t: Task | t.dependsOn in Task
}
check NoOrphanDependency for 6

-- ------------------------------------------------------------
-- Example scenario: instantiate a small valid system
-- ------------------------------------------------------------

pred ValidSystem {
  some o: Orchestrator | some o.subordinates
  some w: Worker | some w.tools and some w.handles
  some t: Task | some t.dependsOn
}
run ValidSystem for 3 but 4 Agent, 5 Task, 3 Tool, 2 Memory
