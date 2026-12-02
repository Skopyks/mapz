# Словник моделі «Фітнес-помічник»

## Взаємодії та уточнення моделі після лабораторної №6

Дві основні взаємодії: [UC08](lab06/lab06_meal_sequence.puml), [UC07](lab06/lab06_workout_sequence.puml).
Фото винесено в [R01](lab06/lab06_photo_recognition.puml); повний аналіз — у [звіті](lab06/lab06_report.md).
Фінальна структурна модель тепер має 18 класів, 2 інтерфейси та 4 переліки.

### MealEntrySession — тимчасовий керівний клас

Належить NutritionModule. Зв’язки: owner → один User, draft → один Meal; для Meal допускається 0..1 активної сесії.

Атрибути:

- `-id : UUID`
- `-requestId : Optional<UUID>`
- `-recorded : Boolean`
- `-closed : Boolean`
- `--`

Операції:

- `+initialize(user : User, meal : Meal) : void`
- `+addManualItem(product : FoodProduct, massGrams : Decimal) : void`
- `+requestPhoto(image : Binary) : void`
- `+acceptRecognition(requestId : UUID, suggestions : List<FoodSuggestion>) : void`
- `+failRecognition(requestId : UUID, reason : String) : void`
- `+confirmSuggestion(suggestion : FoodSuggestion, product : FoodProduct, massGrams : Decimal) : void`
- `+submit() : Boolean`
- `+close() : void`

initialize() приймає авторизованого користувача та вже створений незбережений Meal. addManualItem() перевіряє вхід перед Meal.addItem(). requestPhoto() передає запит шлюзу та повертається без очікування розпізнавання.

acceptRecognition()/failRecognition() обробляють лише поточний requestId живої сесії. Успішне фото не створює MealItem без confirmSuggestion(). submit() повертає true і встановлює recorded лише після підтвердженого User.recordMeal(); false залишає форму для виправлення або повтору.

close() встановлює closed, скасовує реєстрацію незавершеного фото-запиту та звільняє контекст. Знищується сесія, а не збережений Meal. Скасування незбереженого Meal залишає щоденник без змін.

### FoodAIEndpoint — зовнішній інтерфейс

- `+recognize(image : Binary) : List<FoodSuggestion>`
- `+isAvailable() : Boolean`

Це контракт зовнішньої лінії життя FoodAI, не другий внутрішній генератор припущень. Шлюз виконує мережевий виклик через цей контракт.

### Розширення FoodRecognitionService

До наявних providerName, endpointUrl, timeoutSeconds, recognize(), isAvailable() додано:

- `-pendingRequests : Map<UUID, MealEntrySession>`
- `+requestRecognition(requestId : UUID, image : Binary, replyTo : MealEntrySession) : void`
- `+cancelRecognition(requestId : UUID) : void`

requestRecognition() запускається асинхронно та використовує наявний синхронний recognize(). Результат доставляється окремим callback acceptRecognition() або failRecognition(). Скасований або прострочений requestId не доставляє повідомлення в закриту сесію; завершені реєстрації прибираються.

### Послідовність і стани

- par у сценарії A містить лише незалежні читання початкового ProgressSummary і опису Meal.
- Повторні submit() працюють із тим самим Meal.id. Невизначений результат транзакції спершу перевіряється, а не повторюється з новим id.
- R01 продовжує вже надісланий запит; він не створює другого requestRecognition().
- Сценарій B дотримується всіх переходів Workout із лабораторної №5. complete() у Paused або без підходів відхиляється.
- Діаграма класів і її блок у lab02_report.md синхронізовані; життєвий цикл Workout не змінено.

## Машина станів Workout після лабораторної №5

Модель: [lab05/lab05_workout_state.puml](lab05/lab05_workout_state.puml). Звіт: [lab05/lab05_report.md](lab05/lab05_report.md).

- Збережено WorkoutStatus: Planned, InProgress, Paused, Completed, Cancelled.
- InProgress — складений стан із послідовними підстанами AwaitingFirstSet та RecordingSets.
- AwaitingFirstSet означає відсутність виконаних підходів; RecordingSets — наявність хоча б одного.
- WorkoutHistory — неглибока історія всередині InProgress; pause() запам’ятовує підстан, resume() повертається до нього.
- startedAt задається лише на переході start(); entry InProgress при відновленні змінює тільки status.
- validSet — предикат параметрів addSet(): repetitions > 0, weightKg ≥ 0, exercise належить обраному WorkoutDay.
- Перше addSet() переходить AwaitingFirstSet → RecordingSets; наступні є внутрішніми переходами RecordingSets.
- complete() доступне лише з RecordingSets за непорожніх sets і validate() = true.
- Під час Paused немає переходів для addSet() та complete(); спочатку потрібне resume().
- cancel() доступне з Planned, InProgress та Paused.
- Completed і Cancelled встановлюють endedAt та завершують машину станів; запис та підходи не видаляються.
- Неприпустима подія або хибний guard відхиляються без зміни даних. validate()/describe() є запитами та не змінюють стан.
- now означає поточний час; newSet — результат створення WorkoutSet тілом існуючого addSet(), а не новий атрибут.
- Діаграма класів лабораторної №2 не змінювалася: підстани деталізують InProgress та фіксуються в цьому словнику.

## Діяльність UC08 після лабораторної №4

Модель: [lab04/lab04_meal_activity.puml](lab04/lab04_meal_activity.puml). Звіт: [lab04/lab04_report.md](lab04/lab04_report.md).

- Доріжки: «Зареєстрований користувач», «Система», «Сервіс розпізнавання їжі (ШІ)».
- PhotoRecognitionRequested — сигнал запиту фото-розпізнавання (A09 → A10).
- FoodRecognitionFinished — повідомлення про результат або помилку розпізнавання (A12 → A13).
- timeoutSeconds — наявне поле FoodRecognitionService; локальна подія його спливу завершує очікування A13 незалежно від FoodAI.
- Події корелюються з поточним запитом; пізній результат після тайм-ауту ігнорується.
- «Meal [чернетка]», «Meal [перевірений]», «Meal [збережений]» — предикати процесу, а не нове поле status.
- «FoodSuggestion [не підтверджено]» означає, що користувач ще не перевірив продукт та масу.
- A24 відповідає перевіркам Meal та MealItem; A27 — Meal.calculateNutrition(); A28 — транзакційному User.recordMeal().
- Перший fork/end fork синхронізує вибір дати й підготовку довідника.
- Фото-виклик використовує незалежну зовнішню гілку з detach та end merge, щоб тайм-аут не залежав від її завершення.
- Повторні спроби збереження стосуються того самого Meal.id; невизначений результат слід перевірити перед повтором, щоб не створити дублікат.
- Жодного доменного класу чи його сигнатури в лабораторній №4 не змінено.

## Архітектурні назви після лабораторної №3

Доменні класи та їхні операції не змінено. Три структурні подання:
[об’єкти](lab03/lab03_objects.puml), [компоненти](lab03/lab03_components.puml), [розгортання](lab03/lab03_deployment.puml).

### Компоненти

| Назва | Відповідальність | Надає | Потребує |
|---|---|---|---|
| WebClient | Клієнтський інтерфейс для всіх UC | — | IAccounts, ITraining, INutrition, IProgress |
| AccountsModule | Облікові записи, права і профіль, UC01, UC02, UC04, UC05 | IAccounts | IStorage; IDomainTypes як залежність бібліотеки |
| TrainingModule | Каталог, плани й результати, UC03, UC06, UC07, UC12 | ITraining | IAccounts, IStorage; IDomainTypes |
| NutritionModule | Прийоми їжі та їх КБЖУ, UC08, UC09, UC10 | INutrition | IAccounts, IStorage, IFoodRecognition; IDomainTypes |
| ProgressModule | Підсумки за період, UC11 | IProgress | IAccounts, IStorage; IDomainTypes |
| PersistenceModule | Завантаження й атомарне збереження стану | IStorage | Доступ до PostgreSQL показано на діаграмі розгортання |
| FoodAIGateway | Адаптація виклику зовнішнього сервісу UC10 | IFoodRecognition | IFoodAI |
| DomainKernel | Спільні доменні типи та контракти | IDomainTypes | — |
| FoodAI (зовнішній) | Розпізнавання фото; актор FoodAI з лабораторної №1 | IFoodAI | — |

### Архітектурні контракти

| Назва | Провайдер | Споживачі |
|---|---|---|
| IAccounts | AccountsModule | WebClient, TrainingModule, NutritionModule, ProgressModule |
| ITraining | TrainingModule | WebClient |
| INutrition | NutritionModule | WebClient |
| IProgress | ProgressModule | WebClient |
| IStorage | PersistenceModule | AccountsModule, TrainingModule, NutritionModule, ProgressModule |
| IFoodRecognition | FoodAIGateway | NutritionModule |
| IFoodAI | FoodAI | FoodAIGateway |
| IDomainTypes | DomainKernel | AccountsModule, TrainingModule, NutritionModule, ProgressModule |

IDomainTypes — бібліотечний контракт спільних типів. NutritionCalculable залишається окремим доменним інтерфейсом з лабораторної №2. IStorage описує інфраструктурний контракт, а не неоголошені доменні методи.

### Вузли та артефакти запроєктованого розгортання

| Alias вузла | Призначення | Артефакти |
|---|---|---|
| ClientNode | Пристрій клієнта; Browser — вкладене середовище | frontend-bundle.js, завантажена копія |
| WebNode | Вебсервер Nginx | frontend-bundle.js, index.html, nginx.conf |
| AppNode | Сервер застосунку; AppRuntime — контейнер | fitness-api:lab03 |
| DbNode | Сервер бази; PgRuntime — PostgreSQL | fitness-schema.sql, fitness-db |
| FoodAINode | Зовнішній провайдер | recognition-api, належить провайдеру |

Клієнт–вебсервер: HTTPS 443; вебсервер–застосунок: HTTPS 8443; застосунок–БД: PostgreSQL поверх TLS 5432; застосунок–FoodAI: HTTPS 443.

Це проєктна модель: згадані образи, сервери та SQL-артефакти не створювалися в лабораторній №3.

Основний довідник після лабораторної №2: [lab02/lab02_classes.puml](lab02/lab02_classes.puml).
Назви класів, атрибутів, операцій та станів нижче використовуються в наступних роботах.

## Актори та ролі

| Актор з лабораторної №1 | Значення у моделі класів |
|---|---|
| Visitor | Зовнішня роль відвідувача; окремий збережений об’єкт не потрібний |
| Member | Авторизований User з персональними функціями |
| Admin | User з role = UserRole.Admin; керування каталогом перевіряє це право |
| FoodAI | Зовнішній сервіс; FoodRecognitionService — шлюз нашого застосунку до нього |

## Класи, атрибути та операції

### User

Обліковий запис; ролі Member і Admin визначають права, а не окремі класи.

Атрибути:

- `-id : UUID`
- `-name : String`
- `-email : String`
- `-passwordHash : String`
- `-role : UserRole`
- `-active : Boolean`

Операції:

- `+{static} register(name : String, email : String, password : String) : User`
- `+{static} authenticate(email : String, password : String) : Optional<User>`
- `+updateProfile(profile : FitnessProfile) : void`
- `+createWorkoutPlan(title : String, days : List<WorkoutDay>) : WorkoutPlan`
- `+startWorkout(day : WorkoutDay, date : Date) : Workout`
- `+recordMeal(meal : Meal) : void`
- `+getProgress(from : Date, to : Date) : ProgressSummary`

### FitnessProfile

Параметри тіла, фітнес-ціль і розрахункова добова норма КБЖУ.

Атрибути:

- `-heightCm : Decimal`
- `-weightKg : Decimal`
- `-birthDate : Date`
- `-goal : FitnessGoal`
- `-activityFactor : Decimal`
- `-dailyTarget : NutritionTotals`

Операції:

- `+updateMeasurements(heightCm : Decimal, weightKg : Decimal) : void`
- `+setGoal(goal : FitnessGoal) : void`
- `+calculateDailyTarget() : NutritionTotals`
- `+validate() : Boolean`

### ExerciseCatalog

Логічна колекція довідкових вправ; не володіє їхнім життєвим циклом.

Атрибути:

- `-id : UUID`
- `-title : String`
- `-updatedAt : DateTime`

Операції:

- `+search(query : String) : List<Exercise>`
- `+addExercise(exercise : Exercise, actor : User) : void`
- `+updateExercise(exercise : Exercise, actor : User) : void`
- `+deactivateExercise(exerciseId : UUID, actor : User) : void`

### Exercise

Довідкова вправа, яку можна використовувати в багатьох планах і записах.

Атрибути:

- `-id : UUID`
- `-name : String`
- `-muscleGroup : String`
- `-equipment : String`
- `-active : Boolean`

Операції:

- `+updateDetails(name : String, muscleGroup : String, equipment : String) : void`
- `+deactivate() : void`

### WorkoutPlan

План користувача з тренувальними днями.

Атрибути:

- `-id : UUID`
- `-title : String`
- `-createdAt : DateTime`
- `-archived : Boolean`

Операції:

- `+rename(title : String) : void`
- `+addDay(day : WorkoutDay) : void`
- `+archive() : void`
- `+validate() : Boolean`

### WorkoutDay

Один день усередині конкретного плану.

Атрибути:

- `-id : UUID`
- `-title : String`
- `-dayNumber : Int`

Операції:

- `+addExercise(exercise : Exercise, sets : Int, repetitions : Int, restSeconds : Int) : PlannedExercise`
- `+removeExercise(plannedExerciseId : UUID) : void`
- `+validate() : Boolean`

### PlannedExercise

Призначення довідкової вправи конкретному дню з плановими параметрами.

Атрибути:

- `-id : UUID`
- `-sets : Int`
- `-repetitions : Int`
- `-restSeconds : Int`

Операції:

- `+updateTargets(sets : Int, repetitions : Int, restSeconds : Int) : void`
- `+validate() : Boolean`

### TrackedEntry — абстрактний клас

Спільні дані та контракт перевірки персонального запису; екземпляри створюються лише як Workout або Meal.

Атрибути:

- `#id : UUID`
- `#createdAt : DateTime`
- `#note : String`

Операції:

- `+{abstract} validate() : Boolean`
- `+{abstract} describe() : String`

### Workout

Фактично виконуване тренування зі станом і підходами.

Атрибути:

- `-performedOn : Date`
- `-status : WorkoutStatus`
- `-startedAt : Optional<DateTime>`
- `-endedAt : Optional<DateTime>`

Операції:

- `+start() : void`
- `+pause() : void`
- `+resume() : void`
- `+complete() : void`
- `+cancel() : void`
- `+addSet(exercise : Exercise, repetitions : Int, weightKg : Decimal) : WorkoutSet`
- `+validate() : Boolean`
- `+describe() : String`

### WorkoutSet

Один виконаний підхід конкретної вправи у тренуванні.

Атрибути:

- `-id : UUID`
- `-repetitions : Int`
- `-weightKg : Decimal`
- `-performedAt : DateTime`

Операції:

- `+updateResult(repetitions : Int, weightKg : Decimal) : void`
- `+calculateVolume() : Decimal`
- `+validate() : Boolean`

### Meal

Прийом їжі з позиціями та датою; нащадок TrackedEntry.

Атрибути:

- `-consumedOn : Date`
- `-mealType : MealType`
- `-photoUsed : Boolean`

Операції:

- `+addItem(product : FoodProduct, massGrams : Decimal) : MealItem`
- `+addRecognizedItem(suggestion : FoodSuggestion, product : FoodProduct, confirmedMassGrams : Decimal) : MealItem`
- `+removeItem(itemId : UUID) : void`
- `+calculateNutrition() : NutritionTotals`
- `+hasValidNutrition() : Boolean`
- `+validate() : Boolean`
- `+describe() : String`

### MealItem

Маса конкретного продукту в прийомі їжі та знімок його харчової цінності.

Атрибути:

- `-id : UUID`
- `-massGrams : Decimal`
- `-productNameSnapshot : String`
- `-per100gSnapshot : NutritionTotals`

Операції:

- `+updateMass(massGrams : Decimal) : void`
- `+calculateNutrition() : NutritionTotals`
- `+hasValidNutrition() : Boolean`

### FoodProduct

Довідковий або введений з етикетки продукт із КБЖУ на 100 г.

Атрибути:

- `-id : UUID`
- `-name : String`
- `-per100g : NutritionTotals`
- `-custom : Boolean`

Операції:

- `+updateNutrition(per100g : NutritionTotals) : void`
- `+nutritionFor(massGrams : Decimal) : NutritionTotals`

### NutritionTotals

Значення КБЖУ: енергія в ккал та макронутрієнти в грамах.

Атрибути:

- `-caloriesKcal : Decimal`
- `-proteinG : Decimal`
- `-fatG : Decimal`
- `-carbsG : Decimal`

Операції:

- `+add(other : NutritionTotals) : NutritionTotals`
- `+scale(factor : Decimal) : NutritionTotals`
- `+isNonNegative() : Boolean`

### ProgressSummary

Обчислюваний підсумок за період; не є додатковим збереженим записом.

Атрибути:

- `-periodStart : Date`
- `-periodEnd : Date`
- `-completedWorkouts : Int`
- `-totalVolumeKg : Decimal`
- `-dailyNutrition : Map<Date, NutritionTotals>`

Операції:

- `+refresh(workouts : List<Workout>, meals : List<Meal>) : void`
- `+averageDailyCalories() : Decimal`

### FoodRecognitionService

Модель шлюзу до зовнішнього FoodAI; не зберігає прийом їжі самостійно.

Атрибути:

- `-providerName : String`
- `-endpointUrl : String`
- `-timeoutSeconds : Int`
- `-pendingRequests : Map<UUID, MealEntrySession>`

Операції:

- `+recognize(image : Binary) : List<FoodSuggestion>`
- `+isAvailable() : Boolean`
- `+requestRecognition(requestId : UUID, image : Binary, replyTo : MealEntrySession) : void`
- `+cancelRecognition(requestId : UUID) : void`

### FoodSuggestion

Тимчасове припущення розпізнавання: назва, оцінена маса і впевненість.

Атрибути:

- `-productName : String`
- `-estimatedMassGrams : Decimal`
- `-confidence : Decimal`

Операції:

- `+correct(productName : String, massGrams : Decimal) : void`
- `+validate() : Boolean`

### NutritionCalculable — інтерфейс

Контракт розрахунку КБЖУ, який реалізують Meal і MealItem. Інтерфейс не містить стану.

- `+calculateNutrition() : NutritionTotals`
- `+hasValidNutrition() : Boolean`

## Переліки

| Тип | Допустимі значення |
|---|---|
| UserRole | `Member`, `Admin` |
| FitnessGoal | `LoseWeight`, `MaintainWeight`, `GainMuscle` |
| WorkoutStatus | `Planned`, `InProgress`, `Paused`, `Completed`, `Cancelled` |
| MealType | `Breakfast`, `Lunch`, `Dinner`, `Snack` |

## Зв’язки

| Ціле / джерело | Множинність джерела | Вид | Множинність цілі | Частина / ціль | Роль |
|---|---|---|---|---|---|
| User | 1 | Композиція | 0..1 | FitnessProfile | profile |
| User | 1 | Асоціація | 0..* | WorkoutPlan | owns |
| WorkoutPlan | 1 | Композиція | 1..* | WorkoutDay | days |
| WorkoutDay | 1 | Композиція | 1..* | PlannedExercise | plannedExercises |
| PlannedExercise | 0..* | Асоціація | 1 | Exercise | exercise |
| ExerciseCatalog | 0..1 | Агрегація | 0..* | Exercise | lists |
| User | 1 | Асоціація | 0..* | TrackedEntry | records |
| Workout | 0..* | Асоціація | 1 | WorkoutDay | basedOn |
| Workout | 1 | Композиція | 0..* | WorkoutSet | sets |
| WorkoutSet | 0..* | Асоціація | 1 | Exercise | exercise |
| Meal | 1 | Композиція | 0..* | MealItem | items |
| MealItem | 0..* | Асоціація | 1 | FoodProduct | product |

Workout і Meal успадковують TrackedEntry. Meal і MealItem реалізують NutritionCalculable.
User отримує ProgressSummary як результат обчислення. FoodRecognitionService повертає FoodSuggestion.

## Use Case та трасованість

| Use Case | Класи | Операції / дані |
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

## Типи та одиниці

- UUID — унікальний ідентифікатор; String — текст; Boolean — логічне значення.
- Int — ціле число; Decimal — десяткове число.
- Date — календарна дата; DateTime — дата та час.
- Binary — байтові дані фотографії; на діаграмі не задається конкретний транспортний протокол.
- List<T>, Optional<T>, Map<K, V> — колекція, необов’язкове значення, словник.
- heightCm — сантиметри; weightKg — кілограми; restSeconds — секунди.
- massGrams, proteinG, fatG, carbsG — грами; caloriesKcal — кілокалорії.
- per100g і per100gSnapshot — КБЖУ на 100 г продукту.
- totalVolumeKg — сума weightKg × repetitions усіх підходів завершених тренувань за період.

## Інваріанти та життєвий цикл

1. Email користувача унікальний; passwordHash зберігає хеш, а не відкритий пароль. Неактивний обліковий запис не автентифікується.
2. Каталог змінює лише активний User з role = Admin. Visitor може читати активні вправи без входу.
3. Успішно збережений WorkoutPlan має хоча б один WorkoutDay; кожний день — хоча б один PlannedExercise. Проміжні неповні форми не є збереженими об’єктами цієї моделі.
4. PlannedExercise.sets і repetitions — додатні цілі; restSeconds ≥ 0; dayNumber > 0 та унікальний у межах плану.
5. TrackedEntry має одного власника. Workout.basedOn належить плану того самого User. Виконані вправи належать обраному дню; пропущені вправи можуть не мати підходів.
6. WorkoutSet.repetitions > 0, weightKg ≥ 0. Для Completed потрібен хоча б один коректний підхід; endedAt не раніше startedAt.
7. Основні переходи Workout: Planned → InProgress через start(); InProgress → Paused через pause(); Paused → InProgress через resume(); InProgress → Completed через complete(); незавершені стани → Cancelled через cancel(). Completed і Cancelled — кінцеві стани.
8. User.recordMeal() зберігає лише власний Meal з хоча б одним MealItem, додатною масою кожної позиції і невід’ємними КБЖУ.
9. MealItem.calculateNutrition() = per100gSnapshot.scale(massGrams / 100). Meal.calculateNutrition() додає значення всіх позицій.
10. При додаванні продукту MealItem копіює його назву та per100g. Подальше редагування FoodProduct не змінює старі прийоми їжі. Зміна маси перераховує значення за тим самим знімком.
11. FoodSuggestion.confidence належить [0, 1], estimatedMassGrams > 0. Система не зберігає результат FoodAI без перевірки продукту та маси користувачем; за відмови сервісу залишається ручний ввід.
12. Видалення композиційного цілого видаляє його частини. Архівування WorkoutPlan, деактивація Exercise або User не є фізичним видаленням.
13. WorkoutDay та Exercise, на які посилаються збережені тренування, фізично не видаляються; FoodProduct, на який посилаються MealItem, теж зберігається. Так зберігається історична цілісність.
14. Період ProgressSummary включає обидві дати; periodStart ≤ periodEnd. Враховуються Completed-тренування та записані прийоми їжі. averageDailyCalories() ділить суму калорій на всі календарні дні періоду, зокрема дні без записів.
15. NutritionTotals — об’єкт-значення без власного ідентифікатора; add() і scale() повертають нове значення. FoodSuggestion та ProgressSummary — тимчасові результати обчислень.

## Узгодженість із лабораторною №1

UC01–UC12 і вихідна Use Case діаграма збережені. Тестові User–Workout у lab01_test.puml перевіряють середовище і не є основною діаграмою класів. Атрибути id, createdAt, note для Workout тепер визначені в TrackedEntry; для початку тренування використовується User.startWorkout(), для завершення — Workout.complete(). Старий тестовий createWorkout() не є контрактом предметної моделі.
