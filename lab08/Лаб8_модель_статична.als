module fitness_static

abstract sig Status {}
one sig Planned, InProgress, Paused, Completed, Cancelled extends Status {}

sig User {
  profile: lone FitnessProfile,
  records: set TrackedEntry
}
sig FitnessProfile {}
abstract sig TrackedEntry {}
sig Workout extends TrackedEntry {
  basedOn: one WorkoutDay,
  status: one Status,
  sets: set WorkoutSet
}
sig Meal extends TrackedEntry {}
sig WorkoutDay { plannedExercises: some PlannedExercise }
sig PlannedExercise { exercise: one Exercise }
sig Exercise {}
sig WorkoutSet {
  exercise: one Exercise,
  repetitions: one Int,
  loadGrams: one Int
}

fact CompositionOwners {
  all s: WorkoutSet | one sets.s
  all p: PlannedExercise | one plannedExercises.p
  all f: FitnessProfile | one profile.f
}
fact RecordedEntryOwner { all t: TrackedEntry | one records.t }
fact ValidResults {
  all s: WorkoutSet | s.repetitions >= 1 and s.loadGrams >= 0
}
fact ExerciseBelongsToDay {
  all w: Workout | w.sets.exercise in w.basedOn.plannedExercises.exercise
}
fact StatusConsistency {
  all w: Workout | w.status = Planned implies no w.sets
  all w: Workout | w.status = Completed implies some w.sets
}

pred showRepeatedExercise {
  one Workout
  no Meal
  some w: Workout | w.status = Completed and #w.sets = 2
  one Exercise
}
pred showWorkoutAndMeal {
  one Workout
  one Meal
  some FitnessProfile
  some w: Workout | w.status = InProgress and some w.sets
}

assert UniqueSetOwner {
  all s: WorkoutSet | one w: Workout | s in w.sets
}
assert CompletedHasValidSet {
  all w: Workout | w.status = Completed implies
    some s: w.sets | s.repetitions >= 1 and s.loadGrams >= 0
}
-- Deliberately too strong: repeated sets of the same exercise are valid.
assert NoRepeatedExercisePerWorkout {
  all w: Workout | all disj a, b: w.sets | a.exercise != b.exercise
}

run showRepeatedExercise for 6 but 4 Int, exactly 1 User,
  exactly 1 WorkoutDay, exactly 1 PlannedExercise, exactly 2 WorkoutSet expect 1
run showWorkoutAndMeal for 6 but 4 Int, exactly 1 User,
  exactly 1 WorkoutDay, exactly 2 PlannedExercise, exactly 2 Exercise,
  exactly 1 WorkoutSet expect 1
check UniqueSetOwner for 6 but 4 Int expect 0
check CompletedHasValidSet for 6 but 4 Int expect 0
check NoRepeatedExercisePerWorkout for 6 but 4 Int,
  exactly 1 Workout, exactly 2 WorkoutSet, exactly 1 Exercise expect 1
