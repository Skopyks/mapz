# Лабораторна робота №2. Побудова діаграми класів предметної області

**Студент:** Хробуст Богдан Павлович  
**Група:** ІПЗ-23-4  
**Предметна область:** вебзастосунок «Фітнес-помічник»

## 1. Мета

Побудувати структурну UML-модель фітнес-помічника на основі варіантів використання лабораторної №1. Визначити класи, типізовані атрибути й операції, множинності, обґрунтувати асоціації, агрегацію, композиції, узагальнення та реалізацію інтерфейсу.

## 2. Вихідні дані

Використано [діаграму варіантів використання](../lab01/lab01_usecase.puml) з UC01–UC12 та [специфікації UC06, UC07, UC08](../lab01/lab01_report.md). Система забезпечує персональні плани тренувань, запис результатів, облік харчування, розрахунок КБЖУ, перегляд прогресу й адміністрування каталогу вправ. Розпізнавання їжі за фото є необов’язковим розширенням.

Основний інструмент — PlantUML. Назви в моделі записані латиницею, класи — PascalCase, атрибути та операції — camelCase. Повний довідник міститься в [glossary.md](../glossary.md).

## 3. Виконання

### 3.1. Перелік класів

Модель містить **18 класів: 17 конкретних та 1 абстрактний**, **2 інтерфейси** і **4 переліки**. Це перевищує мінімум 6–8 класів, оскільки розділено плани та фактичні результати, продукти та позиції прийому їжі, зовнішні припущення та підтверджені дані.

| Клас | Вид | Призначення | Власні атрибути | Власні операції |
|---|---|---|---:|---:|
| User | Клас | Обліковий запис; ролі Member і Admin визначають права, а не окремі класи. | 6 | 7 |
| FitnessProfile | Клас | Параметри тіла, фітнес-ціль і розрахункова добова норма КБЖУ. | 6 | 4 |
| ExerciseCatalog | Клас | Логічна колекція довідкових вправ; не володіє їхнім життєвим циклом. | 3 | 4 |
| Exercise | Клас | Довідкова вправа, яку можна використовувати в багатьох планах і записах. | 5 | 2 |
| WorkoutPlan | Клас | План користувача з тренувальними днями. | 4 | 4 |
| WorkoutDay | Клас | Один день усередині конкретного плану. | 3 | 3 |
| PlannedExercise | Клас | Призначення довідкової вправи конкретному дню з плановими параметрами. | 4 | 2 |
| TrackedEntry | Абстрактний клас | Спільні дані та контракт перевірки персонального запису; екземпляри створюються лише як Workout або Meal. | 3 | 2 |
| Workout | Клас | Фактично виконуване тренування зі станом і підходами. | 4 | 8 |
| WorkoutSet | Клас | Один виконаний підхід конкретної вправи у тренуванні. | 4 | 3 |
| Meal | Клас | Прийом їжі з позиціями та датою; нащадок TrackedEntry. | 3 | 7 |
| MealItem | Клас | Маса конкретного продукту в прийомі їжі та знімок його харчової цінності. | 4 | 3 |
| FoodProduct | Клас | Довідковий або введений з етикетки продукт із КБЖУ на 100 г. | 4 | 2 |
| NutritionTotals | value object | Значення КБЖУ: енергія в ккал та макронутрієнти в грамах. | 4 | 3 |
| ProgressSummary | Клас | Обчислюваний підсумок за період; не є додатковим збереженим записом. | 5 | 2 |
| FoodRecognitionService | gateway | Шлюз FoodAI з кореляцією асинхронних запитів; не зберігає Meal. | 4 | 4 |
| MealEntrySession | control | Тимчасова сесія редагування Meal, кореляція фото та повторні спроби збереження. | 4 | 8 |
| FoodSuggestion | Клас | Тимчасове припущення розпізнавання: назва, оцінена маса і впевненість. | 3 | 2 |

У кожному класі визначено щонайменше три власні атрибути і дві власні операції, навіть без урахування успадкованих. NutritionCalculable є інтерфейсом, тому має два методи контракту і не містить атрибутів стану. Переліки задають допустимі значення, а не є класами зі штучними атрибутами.

**Абстракція:** TrackedEntry містить спільні id, createdAt і note; validate() та describe() мають абстрактний контракт. Не створюється «просто запис»: створюється Workout або Meal.

**Інтерфейс:** NutritionCalculable задає calculateNutrition() і hasValidNutrition(). MealItem обчислює КБЖУ однієї порції, Meal — суму позицій; обидва можуть використовуватися через спільний контракт.

**Видимість:** дані конкретних класів приватні (-), спільні поля TrackedEntry захищені (#), операції публічні (+). Статичні register() і authenticate() працюють до отримання екземпляра авторизованого користувача.

### 3.2. Діаграма класів

Файл: [lab02_classes.puml](lab02_classes.puml).

```plantuml
@startuml
title Fitness Assistant - Class Model
top to bottom direction
skinparam shadowing false
skinparam classAttributeIconSize 0
skinparam packageStyle rectangle
skinparam linetype polyline
skinparam nodesep 45
skinparam ranksep 70
hide empty members

package Accounts {
  class User {
    -id : UUID
    -name : String
    -email : String
    -passwordHash : String
    -role : UserRole
    -active : Boolean
    --
    +{static} register(name : String, email : String, password : String) : User
    +{static} authenticate(email : String, password : String) : Optional<User>
    +updateProfile(profile : FitnessProfile) : void
    +createWorkoutPlan(title : String, days : List<WorkoutDay>) : WorkoutPlan
    +startWorkout(day : WorkoutDay, date : Date) : Workout
    +recordMeal(meal : Meal) : void
    +getProgress(from : Date, to : Date) : ProgressSummary
  }

  class FitnessProfile {
    -heightCm : Decimal
    -weightKg : Decimal
    -birthDate : Date
    -goal : FitnessGoal
    -activityFactor : Decimal
    -dailyTarget : NutritionTotals
    --
    +updateMeasurements(heightCm : Decimal, weightKg : Decimal) : void
    +setGoal(goal : FitnessGoal) : void
    +calculateDailyTarget() : NutritionTotals
    +validate() : Boolean
  }

}

package Training {
  class ExerciseCatalog {
    -id : UUID
    -title : String
    -updatedAt : DateTime
    --
    +search(query : String) : List<Exercise>
    +addExercise(exercise : Exercise, actor : User) : void
    +updateExercise(exercise : Exercise, actor : User) : void
    +deactivateExercise(exerciseId : UUID, actor : User) : void
  }

  class Exercise {
    -id : UUID
    -name : String
    -muscleGroup : String
    -equipment : String
    -active : Boolean
    --
    +updateDetails(name : String, muscleGroup : String, equipment : String) : void
    +deactivate() : void
  }

  class WorkoutPlan {
    -id : UUID
    -title : String
    -createdAt : DateTime
    -archived : Boolean
    --
    +rename(title : String) : void
    +addDay(day : WorkoutDay) : void
    +archive() : void
    +validate() : Boolean
  }

  class WorkoutDay {
    -id : UUID
    -title : String
    -dayNumber : Int
    --
    +addExercise(exercise : Exercise, sets : Int, repetitions : Int, restSeconds : Int) : PlannedExercise
    +removeExercise(plannedExerciseId : UUID) : void
    +validate() : Boolean
  }

  class PlannedExercise {
    -id : UUID
    -sets : Int
    -repetitions : Int
    -restSeconds : Int
    --
    +updateTargets(sets : Int, repetitions : Int, restSeconds : Int) : void
    +validate() : Boolean
  }

}

package Tracking {
  abstract class TrackedEntry {
    #id : UUID
    #createdAt : DateTime
    #note : String
    --
    +{abstract} validate() : Boolean
    +{abstract} describe() : String
  }

  class Workout {
    -performedOn : Date
    -status : WorkoutStatus
    -startedAt : Optional<DateTime>
    -endedAt : Optional<DateTime>
    --
    +start() : void
    +pause() : void
    +resume() : void
    +complete() : void
    +cancel() : void
    +addSet(exercise : Exercise, repetitions : Int, weightKg : Decimal) : WorkoutSet
    +validate() : Boolean
    +describe() : String
  }

  class WorkoutSet {
    -id : UUID
    -repetitions : Int
    -weightKg : Decimal
    -performedAt : DateTime
    --
    +updateResult(repetitions : Int, weightKg : Decimal) : void
    +calculateVolume() : Decimal
    +validate() : Boolean
  }

  class ProgressSummary {
    -periodStart : Date
    -periodEnd : Date
    -completedWorkouts : Int
    -totalVolumeKg : Decimal
    -dailyNutrition : Map<Date, NutritionTotals>
    --
    +refresh(workouts : List<Workout>, meals : List<Meal>) : void
    +averageDailyCalories() : Decimal
  }

}

package Nutrition {
  class Meal {
    -consumedOn : Date
    -mealType : MealType
    -photoUsed : Boolean
    --
    +addItem(product : FoodProduct, massGrams : Decimal) : MealItem
    +addRecognizedItem(suggestion : FoodSuggestion, product : FoodProduct, confirmedMassGrams : Decimal) : MealItem
    +removeItem(itemId : UUID) : void
    +calculateNutrition() : NutritionTotals
    +hasValidNutrition() : Boolean
    +validate() : Boolean
    +describe() : String
  }

  class MealItem {
    -id : UUID
    -massGrams : Decimal
    -productNameSnapshot : String
    -per100gSnapshot : NutritionTotals
    --
    +updateMass(massGrams : Decimal) : void
    +calculateNutrition() : NutritionTotals
    +hasValidNutrition() : Boolean
  }

  class FoodProduct {
    -id : UUID
    -name : String
    -per100g : NutritionTotals
    -custom : Boolean
    --
    +updateNutrition(per100g : NutritionTotals) : void
    +nutritionFor(massGrams : Decimal) : NutritionTotals
  }

  class NutritionTotals <<value object>> {
    -caloriesKcal : Decimal
    -proteinG : Decimal
    -fatG : Decimal
    -carbsG : Decimal
    --
    +add(other : NutritionTotals) : NutritionTotals
    +scale(factor : Decimal) : NutritionTotals
    +isNonNegative() : Boolean
  }

  interface NutritionCalculable {
    +calculateNutrition() : NutritionTotals
    +hasValidNutrition() : Boolean
  }
}

package Integration {
  class FoodRecognitionService <<gateway>> {
    -providerName : String
    -endpointUrl : String
    -timeoutSeconds : Int
    -pendingRequests : Map<UUID, MealEntrySession>
    --
    +recognize(image : Binary) : List<FoodSuggestion>
    +isAvailable() : Boolean
    +requestRecognition(requestId : UUID, image : Binary, replyTo : MealEntrySession) : void
    +cancelRecognition(requestId : UUID) : void
  }

  class FoodSuggestion {
    -productName : String
    -estimatedMassGrams : Decimal
    -confidence : Decimal
    --
    +correct(productName : String, massGrams : Decimal) : void
    +validate() : Boolean
  }

}

package Application {
  class MealEntrySession <<control>> {
    -id : UUID
    -requestId : Optional<UUID>
    -recorded : Boolean
    -closed : Boolean
    --
    +initialize(user : User, meal : Meal) : void
    +addManualItem(product : FoodProduct, massGrams : Decimal) : void
    +requestPhoto(image : Binary) : void
    +acceptRecognition(requestId : UUID, suggestions : List<FoodSuggestion>) : void
    +failRecognition(requestId : UUID, reason : String) : void
    +confirmSuggestion(suggestion : FoodSuggestion, product : FoodProduct, massGrams : Decimal) : void
    +submit() : Boolean
    +close() : void
  }
}

interface FoodAIEndpoint <<external>> {
  +recognize(image : Binary) : List<FoodSuggestion>
  +isAvailable() : Boolean
}

package Types {
  enum UserRole {
    Member
    Admin
  }
  enum FitnessGoal {
    LoseWeight
    MaintainWeight
    GainMuscle
  }
  enum WorkoutStatus {
    Planned
    InProgress
    Paused
    Completed
    Cancelled
  }
  enum MealType {
    Breakfast
    Lunch
    Dinner
    Snack
  }
}

User "1" *-- "0..1" FitnessProfile : profile
User "1" -- "0..*" WorkoutPlan : owns
WorkoutPlan "1" *-- "1..*" WorkoutDay : days
WorkoutDay "1" *-- "1..*" PlannedExercise : plannedExercises
PlannedExercise "0..*" --> "1" Exercise : exercise
ExerciseCatalog "0..1" o-- "0..*" Exercise : lists
User "1" -- "0..*" TrackedEntry : records
Workout "0..*" --> "1" WorkoutDay : basedOn
Workout "1" *-- "0..*" WorkoutSet : sets
WorkoutSet "0..*" --> "1" Exercise : exercise
Meal "1" *-- "0..*" MealItem : items
MealItem "0..*" --> "1" FoodProduct : product
TrackedEntry <|-- Workout
TrackedEntry <|-- Meal
NutritionCalculable <|.. Meal
NutritionCalculable <|.. MealItem
User ..> ProgressSummary : getProgress()
Meal ..> FoodSuggestion : confirmed input
FoodRecognitionService ..> FoodSuggestion : returns
NutritionCalculable ..> NutritionTotals : returns
MealEntrySession "0..*" --> "1" User : owner
MealEntrySession "0..1" --> "1" Meal : draft
MealEntrySession ..> FoodRecognitionService : async recognition
FoodRecognitionService ..> FoodAIEndpoint : external API
FoodRecognitionService ..> MealEntrySession : correlated callback

note bottom of Workout
  Completed requires at least one valid set.
  basedOn belongs to the same user's plan.
  Referenced days are archived, not deleted.
end note

note bottom of Meal
  recordMeal() requires a nonempty valid meal.
  Photo suggestions require user confirmation.
  MealItem keeps a nutrition snapshot.
end note
@enduml
```

Пакети Accounts, Training, Tracking, Nutrition та Integration групують модель за відповідальністю; Types містить переліки. NutritionTotals — об’єкт-значення, тому не має штучного id. Колекції на кінцях зв’язків не дублюються у секціях атрибутів: наприклад, days уже представлено композицією WorkoutPlan–WorkoutDay.

На схемі показано всі сутності та їхні операції. Параметри з типами посилань задають додаткові залежності використання; не кожну з них продубльовано пунктирною стрілкою, щоб не перевантажувати схему.

### 3.3. Атрибути, типи та одиниці вимірювання

UUID позначає унікальний ідентифікатор, String — текст, Boolean — логічне значення, Int — ціле число, Decimal — десяткове число, Date — дату, DateTime — дату й час. List<T>, Optional<T> і Map<K, V> позначають колекцію, необов’язкове значення та словник; Binary — дані фото.

| Дані | Тип / одиниця | Приклад перевірки |
|---|---|---|
| heightCm, weightKg | Decimal; см, кг | Додатні значення |
| sets, repetitions | Int | Значення > 0 |
| restSeconds | Int; секунди | Значення ≥ 0 |
| massGrams | Decimal; грами | Значення > 0 |
| per100g, per100gSnapshot | NutritionTotals на 100 г | Усі складові ≥ 0 |
| caloriesKcal | Decimal; ккал | Значення ≥ 0 |
| proteinG, fatG, carbsG | Decimal; грами | Значення ≥ 0 |
| confidence | Decimal | 0 ≤ confidence ≤ 1 |
| status | WorkoutStatus | Лише значення оголошеного переліку |

MealType, UserRole та FitnessGoal також обмежені оголошеними значеннями. Розрахунок добової цілі представлений контрактом FitnessProfile.calculateDailyTarget(); формула і коефіцієнти розрахунку не реалізуються цією лабораторною та мають бути визначені перед кодогенерацією.

### 3.4. Обґрунтування кожного відношення «ціле–частина»

| Ціле | Частина | Тип | Тест життєвого циклу та обґрунтування |
|---|---|---|---|
| User | FitnessProfile | Композиція | Профіль — персональна частина облікового запису; не переноситься між користувачами та видаляється при фізичному видаленні облікового запису. Новий користувач може ще не заповнити профіль. |
| WorkoutPlan | WorkoutDay | Композиція | День є частиною конкретного плану; без нього втрачає контекст і при фізичному видаленні плану видаляється. Архівування плану не є видаленням. |
| WorkoutDay | PlannedExercise | Композиція | Планові підходи, повторення і відпочинок визначені для вправи саме в цьому дні; при видаленні дня призначення видаляється, довідкова Exercise зберігається. |
| ExerciseCatalog | Exercise | Агрегація | Exercise має власний ідентифікатор і використовується в планах та історії незалежно від поточного каталогу. Видалення каталогу або вилучення з нього не видаляє вправу; 0 біля каталогу дозволяє її існування поза колекцією. |
| Workout | WorkoutSet | Композиція | Фактичний підхід існує тільки як частина конкретного тренування. До виконання підходів може бути 0; для завершення потрібен хоча б один. |
| Meal | MealItem | Композиція | Позиція має сенс лише всередині конкретного прийому їжі; при видаленні Meal видаляється. Під час заповнення позицій може бути 0, але перед записом потрібна хоча б одна. |

Агрегацію використано лише для ExerciseCatalog–Exercise, де явно потрібне незалежне існування частин. В інших випадках незалежність життєвого циклу сама по собі не вимагає ромба: User–WorkoutPlan та MealItem–FoodProduct залишено звичайними асоціаціями.

Порожній і зафарбований ромби розміщені біля цілого. Кожна композиційна частина належить рівно одному цілому та не ділиться між двома власниками. Якщо треба повторити день у новому плані, створюється копія дня й призначень, а довідкові Exercise можуть бути спільними.

Фізичне видалення і зміна стану розрізняються: archive() та deactivate() не руйнують історію. Якщо на день, вправу або продукт є історичні посилання, фізичне видалення заборонене.

### 3.5. Множинність та інші відношення

| Джерело | Множинність джерела | Тип | Множинність цілі | Ціль | Пояснення |
|---|---|---|---|---|---|
| User | 1 | Композиція | 0..1 | FitnessProfile | Роль profile; життєвий цикл пояснено в п. 3.4. |
| User | 1 | Асоціація | 0..* | WorkoutPlan | Кожний план має рівно одного автора; користувач може не мати планів або мати декілька. |
| WorkoutPlan | 1 | Композиція | 1..* | WorkoutDay | Роль days; життєвий цикл пояснено в п. 3.4. |
| WorkoutDay | 1 | Композиція | 1..* | PlannedExercise | Роль plannedExercises; життєвий цикл пояснено в п. 3.4. |
| PlannedExercise | 0..* | Асоціація | 1 | Exercise | Кожне призначення посилається на одну довідкову вправу; та може використовуватись у багатьох призначеннях. |
| ExerciseCatalog | 0..1 | Агрегація | 0..* | Exercise | Роль lists; життєвий цикл пояснено в п. 3.4. |
| User | 1 | Асоціація | 0..* | TrackedEntry | Кожний запис має одного користувача; зв’язок поширюється на обидва нащадки TrackedEntry. |
| Workout | 0..* | Асоціація | 1 | WorkoutDay | Тренування походить від одного дня власного плану; день можна виконувати багато разів. |
| Workout | 1 | Композиція | 0..* | WorkoutSet | Роль sets; життєвий цикл пояснено в п. 3.4. |
| WorkoutSet | 0..* | Асоціація | 1 | Exercise | Підхід указує одну виконану вправу; видалення підходу не видаляє довідкову вправу. |
| Meal | 1 | Композиція | 0..* | MealItem | Роль items; життєвий цикл пояснено в п. 3.4. |
| MealItem | 0..* | Асоціація | 1 | FoodProduct | Продукт може входити до багатьох прийомів їжі та існувати без них. Посилання доповнено знімком назви й КБЖУ для історії. |

Число біля кожного класу читається для одного об’єкта на протилежному кінці. Наприклад, User "1" -- "0..*" WorkoutPlan означає багато можливих планів у користувача та рівно одного користувача в кожного плану.

Множинності 1..* у плані описують коректно збережену структуру, яку createWorkoutPlan() приймає після перевірки; порожня екранна форма ще не є збереженим планом. Для Workout.sets та Meal.items множинність 0..* враховує процес введення. Умови успішного завершення суворіші: complete() вимагає хоча б одного коректного підходу, recordMeal() — хоча б однієї коректної позиції.

**Узагальнення:** Workout і Meal успадковують TrackedEntry. Суцільна лінія з порожнім трикутником спрямована до предка.

**Реалізація:** Meal і MealItem реалізують NutritionCalculable. Пунктир із порожнім трикутником спрямований до інтерфейсу. Обидві операції контракту є у класах-реалізаціях з однаковими сигнатурами.

На узагальненні, реалізації та залежностях множинності не ставляться: вони описують типи або використання, а не кількість зв’язаних об’єктів.

### 3.6. Основні інваріанти та рішення

1. User.email унікальний. passwordHash не є відкритим паролем; authenticate() повертає користувача лише при успішній перевірці й active = true.
2. Адміністратор — роль User.role = Admin. Методи зміни ExerciseCatalog перевіряють роль перед виконанням.
3. План містить не менше одного дня; кожний день — не менше однієї вправи з додатними sets і repetitions та невід’ємним restSeconds.
4. Workout.basedOn належить плану того самого користувача. Записані WorkoutSet стосуються вправ цього дня. Пропущена вправа не потребує фіктивного підходу.
5. Нове тренування переходить Planned → InProgress через start(). pause() і resume() керують паузою; complete() доступне з InProgress за наявності коректних підходів. Незавершене тренування можна cancel(). Completed та Cancelled — кінцеві стани.
6. При створенні MealItem копіюються назва і харчова цінність продукту. Перерахунок маси використовує per100gSnapshot, тому зміна довідника FoodProduct не змінить старі підсумки.
7. КБЖУ позиції дорівнює per100gSnapshot.scale(massGrams / 100); КБЖУ Meal — сумі позицій через NutritionTotals.add(). Збереження всього Meal і оновлення денного підсумку є однією логічною операцією.
8. FoodRecognitionService повертає FoodSuggestion, а не готові збережені MealItem. Користувач підтверджує продукт і масу, після чого викликається addRecognizedItem(). Відмова сервісу допускає ручне введення.
9. ProgressSummary враховує лише Completed-тренування та записані прийоми їжі за включним періодом. Середня добова калорійність рахується за всі календарні дні, зокрема без записів. Це показник записаного харчування, а не оцінка фактичного споживання в дні без даних.

### 3.7. Перевірка відповідності умові

| Вимога | Виконання |
|---|---|
| Щонайменше 6–8 класів | 18 класів, включно з абстрактним |
| Абстрактний клас | TrackedEntry, 3 поля і 2 абстрактні методи |
| Інтерфейс | NutritionCalculable, 2 методи |
| 3 атрибути й 2 методи на клас | У кожному з 18 класів; деталізація в п. 3.1 |
| Усі базові типи зв’язків | Асоціації, 1 агрегація, 5 композицій, 2 узагальнення, 2 реалізації |
| Множинності | На обох кінцях усіх 14 асоціативних зв’язків |
| Обґрунтування «ціле–частина» | Для всіх 6 випадків у п. 3.4 |
| Трасованість Use Case | Усі 12 сценаріїв зіставлено нижче |
| Повнота іменників специфікацій | Таблиця понять у п. 4.2 |
| Вихідний файл і код у звіті | lab02_classes.puml та ідентичний блок PlantUML |
| Актуальний словник | Оновлено ../glossary.md |

Статична перевірка файлів охоплює кількість атрибутів і методів, оголошення типів, існування кінців зв’язків, множинності, сигнатури реалізацій інтерфейсу, внутрішні посилання та точний збіг PlantUML-коду зі звітом. Вона не замінює перевірку візуалізації в редакторі PlantUML.

## 4. Узгодженість з попередніми лабами

### 4.1. Відповідність «Use Case → класи та операції»

| Use Case з лабораторної №1 | Задіяні класи | Відповідні операції / дані |
|---|---|---|
| UC01 Зареєструватися | User | User.register(name, email, password); name, email, passwordHash, role, active |
| UC02 Увійти в систему | User | User.authenticate(email, password): Optional<User> |
| UC03 Переглянути каталог вправ | ExerciseCatalog, Exercise | ExerciseCatalog.search(query); Exercise.name, muscleGroup, equipment, active |
| UC04 Оновити профіль і фітнес-ціль | User, FitnessProfile | User.updateProfile(profile), FitnessProfile.updateMeasurements(...), setGoal(goal) |
| UC05 Розрахувати добову норму КБЖУ | FitnessProfile, NutritionTotals | FitnessProfile.calculateDailyTarget(); dailyTarget |
| UC06 Скласти план тренувань | User, WorkoutPlan, WorkoutDay, PlannedExercise, Exercise | User.createWorkoutPlan(...), WorkoutPlan.addDay(day), WorkoutDay.addExercise(...) |
| UC07 Записати результати тренування | Workout, WorkoutSet, WorkoutDay, Exercise | User.startWorkout(...), Workout.addSet(...), complete(); performedOn, status, note |
| UC08 Додати прийом їжі до щоденника | User, Meal, MealItem, FoodProduct | Meal.addItem(...), User.recordMeal(meal); consumedOn, mealType, massGrams |
| UC09 Розрахувати КБЖУ прийому їжі | NutritionCalculable, Meal, MealItem, FoodProduct, NutritionTotals | Meal.calculateNutrition(), MealItem.calculateNutrition(); NutritionTotals.scale(), add() |
| UC10 Розпізнати їжу за фотографією | FoodRecognitionService, FoodSuggestion, Meal, FoodProduct | recognize(image), FoodSuggestion.correct(...), Meal.addRecognizedItem(...); photoUsed |
| UC11 Переглянути прогрес | User, ProgressSummary, Workout, Meal | User.getProgress(from, to), ProgressSummary.refresh(...), averageDailyCalories() |
| UC12 Керувати каталогом вправ | User, ExerciseCatalog, Exercise | User.role = Admin; ExerciseCatalog.addExercise(...), updateExercise(...), deactivateExercise(...) |

Актор і клас не зобов’язані відповідати один одному один-до-одного. Visitor не потребує збереженого об’єкта. Member і Admin моделюються ролями User. FoodAI залишається зовнішньою системою, а FoodRecognitionService — внутрішнім шлюзом до неї. Окремі класи-пустишки для акторів не додано.

### 4.2. Перевірка ключових іменників текстових специфікацій

| Поняття з лабораторної №1 | Представлення в моделі |
|---|---|
| Користувач, авторизація | User; email, passwordHash, role, active |
| Профіль, маса тіла, зріст, фітнес-ціль | FitnessProfile; heightCm, weightKg, birthDate, goal, activityFactor |
| План тренувань і його назва | WorkoutPlan; title, createdAt, archived |
| Тренувальний день | WorkoutDay; title, dayNumber; композиція з WorkoutPlan |
| Вправа, каталог, пошуковий запит | Exercise, ExerciseCatalog; параметр query у search() |
| Заплановані підходи, повторення, відпочинок | PlannedExercise; sets, repetitions, restSeconds |
| Фактичне тренування, дата, статус, примітка | Workout; performedOn, status; успадковане TrackedEntry.note |
| Виконаний підхід, повторення, робоча вага | WorkoutSet; repetitions, weightKg, performedAt |
| Прийом їжі, тип, дата | Meal; mealType, consumedOn |
| Продукт, етикетка, харчова цінність на 100 г | FoodProduct; name, custom, per100g; введення з етикетки створює custom-продукт |
| Позиція і маса продукту | MealItem; massGrams, productNameSnapshot, per100gSnapshot |
| Калорії, білки, жири, вуглеводи | NutritionTotals; caloriesKcal, proteinG, fatG, carbsG |
| Фото, зовнішній сервіс, розпізнані припущення | Параметр image: Binary; FoodRecognitionService, FoodSuggestion; photoUsed |
| Денний підсумок і прогрес за період | ProgressSummary; dailyNutrition, completedWorkouts, totalVolumeKg |

Екран, кнопка «Зберегти», повідомлення про помилку та пошукова форма — елементи інтерфейсу, а не сутності предметної області. Їхні дії відображені операціями; окремі класи для кожної кнопки не потрібні.

### 4.3. Що уточнено порівняно з лабораторною №1

| Елемент | Де вже є | Що уточнено |
|---|---|---|
| UC01–UC12, актори, include/extend | lab01_usecase.puml | Склад функцій і напрямки зв’язків збережено |
| План, дні та вправи | UC06 | Розділено WorkoutPlan, WorkoutDay, PlannedExercise та довідкову Exercise |
| Результати, дата, статус, примітка | UC07 | Workout і WorkoutSet; статус Completed включено до WorkoutStatus |
| Прийом їжі, продукти та маса | UC08 | Meal, MealItem, FoodProduct; додано знімок даних для історії |
| Фото як необов’язкове розширення | UC10 extend UC08 | FoodSuggestion відокремлює непідтверджений результат від запису щоденника |
| Добові підсумки та прогрес | UC09, UC11 | NutritionTotals та обчислюваний ProgressSummary |
| Тестові User і Workout | lab01_test.puml | Це перевірка середовища; основною моделлю класів є lab02_classes.puml. Тестовий createWorkout() деталізовано як startWorkout(), id Workout успадковується з TrackedEntry |
| Словник | ../glossary.md | Додано всі класи, атрибути, операції, переліки й інваріанти |

Додані класи деталізують уже наявні сценарії та не вводять нового актора чи нової користувацької функції, тому зміна Use Case діаграми не потрібна.

## 5. Використання ШІ

ChatGPT використано для чернетки моделі класів і пояснень. Уточнено множинності, композиції та розділення довідкових сутностей і записів користувача.

## 6. Висновки

Створено UML-модель фітнес-помічника з 18 класами, двома інтерфейсами і чотирма переліками. Відокремлено планування тренувань від фактичних результатів та довідкові продукти від записаних порцій.

Для п’яти композицій і однієї агрегації визначено життєвий цикл частин. Уточнено множинності та обмеження завершення тренування й збереження харчування. Об’єкт NutritionTotals і контракт NutritionCalculable узгоджують розрахунки КБЖУ, а знімки даних захищають історію від змін довідника.

Усі 12 варіантів використання лабораторної №1 мають відповідні класи або операції. Оновлений glossary.md і lab02_classes.puml є довідником назв для наступних лабораторних робіт.

## 7. Джерела

1. Умова лабораторної роботи №2 «Побудова діаграми класів предметної області», надана викладачем.
2. Рекомендації до лабораторних МАПЗ, надані викладачем.
3. [Матеріали лабораторної №1](../lab01/lab01_report.md).
4. [Офіційна документація PlantUML: Class Diagram](https://plantuml.com/class-diagram).

## 8. Уточнення під час лабораторної №6

До фінальної моделі додано MealEntrySession (4 поля, 8 методів), зовнішній інтерфейс FoodAIEndpoint (recognize та isAvailable) і реєстр pendingRequests у FoodRecognitionService. Шлюз отримав requestRecognition(requestId, image, replyTo): void та cancelRecognition(requestId): void для корельованих асинхронних callbacks.

Сесія має одного User і один Meal; для Meal допускається 0..1 активної сесії. Це дві нові асоціації, тому їх у моделі тепер 14. Нові елементи деталізують уже наявні UC08–UC10 та не змінюють стани Workout.

Після уточнення — 18 класів, 2 інтерфейси і 4 переліки. Код у п. 3.2 синхронізовано з вихідним .puml; повні сигнатури наведено у glossary.md. Підстави уточнення та простежуваність повідомлень містяться у [звіті лабораторної №6](../lab06/lab06_report.md).
