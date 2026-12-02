module fitness_mutation

abstract sig Status {}
one sig Planned, InProgress, Paused, Completed, Cancelled extends Status {}
sig Exercise {}
sig WorkoutDay { allowed: some Exercise }
sig Workout { basedOn: one WorkoutDay }
sig WorkoutSet {}

one sig Training {
  var status: Workout -> one Status,
  var owner: WorkoutSet -> lone Workout,
  var exercise: WorkoutSet -> lone Exercise,
  var reps: WorkoutSet -> lone Int,
  var loadGrams: WorkoutSet -> lone Int
}

fun recorded: set WorkoutSet { Training.owner.Workout }
fun setsOf[w: Workout]: set WorkoutSet { Training.owner.w }
fun terminal: set Status { Completed + Cancelled }

-- This is intentionally a predicate, NOT a global fact.
-- Otherwise invariant checks and the mutation experiment would be vacuous.
pred Inv {
  Training.owner.Workout in WorkoutSet
  Training.exercise.Exercise = recorded
  Training.reps.Int = recorded
  Training.loadGrams.Int = recorded
  all s: recorded | s.(Training.reps) >= 1 and s.(Training.loadGrams) >= 0
  all s: recorded | s.(Training.exercise) in s.(Training.owner).basedOn.allowed
  all w: Workout | w.(Training.status) = Planned implies no setsOf[w]
  all w: Workout | w.(Training.status) = Completed implies some setsOf[w]
}

pred Init {
  Training.status = Workout -> Planned
  no Training.owner
  no Training.exercise
  no Training.reps
  no Training.loadGrams
}

pred KeepSets {
  Training.owner' = Training.owner
  Training.exercise' = Training.exercise
  Training.reps' = Training.reps
  Training.loadGrams' = Training.loadGrams
}
pred SetStatus[w: Workout, t: Status] {
  Training.status' = Training.status ++ w -> t
  KeepSets
}
pred Start[w: Workout] {
  w.(Training.status) = Planned
  SetStatus[w, InProgress]
}
pred AddSet[w: Workout, s: WorkoutSet, e: Exercise, r, g: Int] {
  w.(Training.status) = InProgress
  s not in recorded
  e in w.basedOn.allowed
  -- r >= 1  -- MUTATION: the positive-repetition guard is removed.
  g >= 0
  Training.owner' = Training.owner + s -> w
  Training.exercise' = Training.exercise + s -> e
  Training.reps' = Training.reps + s -> r
  Training.loadGrams' = Training.loadGrams + s -> g
  Training.status' = Training.status
}
pred Pause[w: Workout] {
  w.(Training.status) = InProgress
  SetStatus[w, Paused]
}
pred Resume[w: Workout] {
  w.(Training.status) = Paused
  SetStatus[w, InProgress]
}
pred Complete[w: Workout] {
  w.(Training.status) = InProgress
  some setsOf[w]
  SetStatus[w, Completed]
}
pred Cancel[w: Workout] {
  w.(Training.status) in Planned + InProgress + Paused
  SetStatus[w, Cancelled]
}
pred Stutter {
  Training.status' = Training.status
  KeepSets
}
pred Step {
  Stutter
  or (some w: Workout | Start[w] or Pause[w] or Resume[w] or Complete[w] or Cancel[w])
  or (some w: Workout, s: WorkoutSet, e: Exercise, r, g: Int | AddSet[w,s,e,r,g])
}
fact Behaviour { Init and always Step }

assert Safety { always Inv }
assert TerminalIsStable {
  always all w: Workout, t: terminal | w.(Training.status) = t implies
    after w.(Training.status) = t
}

pred ReachPlanned { some w: Workout | eventually w.(Training.status) = Planned }
pred ReachAwaitingFirstSet {
  some w: Workout | eventually (w.(Training.status) = InProgress and no setsOf[w])
}
pred ReachRecordingSets {
  some w: Workout | eventually (w.(Training.status) = InProgress and some setsOf[w])
}
pred ReachPaused { some w: Workout | eventually w.(Training.status) = Paused }
pred ReachCompleted { some w: Workout | eventually w.(Training.status) = Completed }
pred ReachCancelled { some w: Workout | eventually w.(Training.status) = Cancelled }

pred FullScenario {
  some w: Workout, s: WorkoutSet, e: w.basedOn.allowed | {
    Start[w]; AddSet[w,s,e,1,0]; Pause[w]; Resume[w]; Complete[w]
  }
}

assert EventuallyTerminal {
  all w: Workout | eventually w.(Training.status) in terminal
}

-- Strong scheduling fairness: an operation that is enabled infinitely often
-- must be selected infinitely often. Terminal traces satisfy this vacuously
-- after termination because none of these guards remains enabled.
pred Fairness {
  all w: Workout |
    ((always eventually w.(Training.status) = Planned)
      implies (always eventually Start[w]))
    and ((always eventually w.(Training.status) = Paused)
      implies (always eventually Resume[w]))
    and ((always eventually (w.(Training.status) = InProgress and some setsOf[w]))
      implies (always eventually Complete[w]))
    and ((always eventually (w.(Training.status) = InProgress and some (WorkoutSet - recorded)))
      implies (always eventually (some s: WorkoutSet, e: Exercise, r,g: Int | AddSet[w,s,e,r,g])))
}

assert EventuallyTerminalWithFairness {
  Fairness implies (all w: Workout | eventually w.(Training.status) in terminal)
}
pred FairCompletedWitness { Fairness and ReachCompleted }

check Safety for 3 but exactly 2 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 3 Int, 6 steps expect 1
check TerminalIsStable for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 0
run ReachPlanned for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
run ReachAwaitingFirstSet for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
run ReachRecordingSets for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
run ReachPaused for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
run ReachCompleted for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
run ReachCancelled for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
run FullScenario for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
check EventuallyTerminal for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
check EventuallyTerminalWithFairness for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 0
run FairCompletedWitness for 2 but exactly 1 Workout, exactly 2 WorkoutSet,
  exactly 1 WorkoutDay, exactly 1 Exercise, 4 Int, 8 steps expect 1
