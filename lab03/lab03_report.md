# Лабораторна робота №3. Побудова діаграм об’єктів, компонентів та розгортання

**Студент:** Хробуст Богдан Павлович  
**Група:** ІПЗ-23-4  
**Предметна область:** вебзастосунок «Фітнес-помічник»

## 1. Мета

Доповнити модель класів конкретним знімком стану об’єктів, визначити модулі системи та їхні надані й необхідні інтерфейси, а також змоделювати розміщення програмних артефактів на вузлах інфраструктури.

## 2. Вихідні дані

Використано [Use Case модель лабораторної №1](../lab01/lab01_usecase.puml), [специфікацію UC08](../lab01/lab01_report.md), [діаграму класів лабораторної №2](../lab02/lab02_classes.puml) та [словник моделі](../glossary.md).

Для діаграми об’єктів обрано сценарій UC08 «Додати прийом їжі до щоденника» з обов’язковим UC09 «Розрахувати КБЖУ прийому їжі». Знімок показує успішно записаний сніданок після ручного введення. Розширення UC10 у цьому прикладі не виконується.

Для архітектурних діаграм обрано вебклієнт і модульний серверний застосунок з окремою базою даних. Це запроєктоване розгортання; реальні сервери, образи й зовнішній сервіс у межах роботи не запускалися.

## 3. Виконання

### 3.1. Діаграма об’єктів

Файл: [lab03_objects.puml](lab03_objects.puml).

Обрано **п’ять класів**: User, Meal, MealItem, FoodProduct, NutritionTotals. Показано **шість об’єктів**: для NutritionTotals існують окремо поточне значення продукту і копія, збережена в позиції прийому їжі.

Умовний момент знімка — 1 грудня 2026 року, 08:15 за часовим поясом +01:00. Значення є демонстраційними; назва користувача, адреса example.net та UUID вигадані. Харчова цінність — навчальні дані, а не характеристика конкретної торгової марки.

```plantuml
@startuml
title Fitness Assistant - Breakfast Snapshot
left to right direction
skinparam shadowing false

object "<u>member1 : User</u>" as member1 {
  id = "11111111-1111-4111-8111-111111111111"
  name = "Demo Athlete"
  email = "athlete@example.net"
  role = UserRole.Member
  active = true
}

object "<u>breakfast1 : Meal</u>" as breakfast1 {
  id = "22222222-2222-4222-8222-222222222222"
  createdAt = "2026-12-01T08:15:00+01:00"
  note = "Breakfast after morning walk"
  consumedOn = "2026-12-01"
  mealType = MealType.Breakfast
  photoUsed = false
}

object "<u>oatsItem1 : MealItem</u>" as oatsItem1 {
  id = "33333333-3333-4333-8333-333333333333"
  massGrams = 80.0
  productNameSnapshot = "Oat flakes"
  per100gSnapshot = snapshotNutrition
}

object "<u>oats1 : FoodProduct</u>" as oats1 {
  id = "44444444-4444-4444-8444-444444444444"
  name = "Oat flakes"
  per100g = productNutrition
  custom = false
}

object "<u>productNutrition : NutritionTotals</u>" as productNutrition {
  caloriesKcal = 360.0
  proteinG = 12.0
  fatG = 8.0
  carbsG = 60.0
}

object "<u>snapshotNutrition : NutritionTotals</u>" as snapshotNutrition {
  caloriesKcal = 360.0
  proteinG = 12.0
  fatG = 8.0
  carbsG = 60.0
}

member1 -- breakfast1 : records
breakfast1 -- oatsItem1 : items
oatsItem1 -- oats1 : product

note bottom of oatsItem1
  Snapshot copy equals productNutrition at creation.
  80 g gives 288 kcal, 9.6 g protein,
  6.4 g fat and 48 g carbs.
  NutritionTotals references are shown in slots.
end note

note bottom of member1
  Partial view of User: passwordHash is omitted.
  This is a hypothetical example.
end note
@enduml
```

Заголовки мають вигляд «ім’я : Клас» і підкреслені. Слоти містять значення, а не типи. Посилання на об’єкти-значення записано у слотах per100g і per100gSnapshot; це не нові асоціації. У User наведено частину атрибутів: відсутність passwordHash у знімку не означає відсутності поля у класі.

| Об’єкт | Клас | Відповідність атрибутів лабораторній №2 |
|---|---|---|
| member1 | User | UUID, name, email, UserRole.Member, active: Boolean |
| breakfast1 | Meal | consumedOn: Date, MealType.Breakfast, photoUsed: Boolean; id, createdAt, note успадковано від TrackedEntry |
| oatsItem1 | MealItem | UUID, додатна massGrams, назва-знімок і per100gSnapshot: NutritionTotals |
| oats1 | FoodProduct | UUID, name, per100g: NutritionTotals, custom: Boolean |
| productNutrition | NutritionTotals | Чотири невід’ємні Decimal |
| snapshotNutrition | NutritionTotals | Окрема копія тих самих значень при створенні MealItem |

Дата та час наведені ISO-рядками як читабельне представлення значень Date і DateTime; це не зміна типів класів.

#### Відповідність лінків асоціаціям

| Лінк знімка | Відношення класів із лабораторної №2 | Перевірка |
|---|---|---|
| member1 — breakfast1 : records | User "1" — "0..*" TrackedEntry | Meal є нащадком TrackedEntry; один власник і один показаний прийом їжі дозволені |
| breakfast1 — oatsItem1 : items | Meal "1" ◆— "0..*" MealItem | Показано одну позицію з одним власником; виконано умову непорожнього збереженого Meal |
| oatsItem1 — oats1 : product | MealItem "0..*" → "1" FoodProduct | Позиція посилається на рівно один продукт |

На діаграмі об’єктів зв’язки показано простими лінками без множинностей: конкретна кількість уже задана екземплярами. Сила володіння зберігається у моделі класів та поясненні; нових типових зв’язків знімок не вводить.

#### Перевірка розрахунку

Для 80 г продукту коефіцієнт становить 80 / 100 = 0,8:

| Показник | На 100 г | У позиції 80 г |
|---|---:|---:|
| Енергія, ккал | 360 | 288 |
| Білки, г | 12 | 9,6 |
| Жири, г | 8 | 6,4 |
| Вуглеводи, г | 60 | 48 |

MealItem.calculateNutrition() використовує per100gSnapshot.scale(0.8), а Meal.calculateNutrition() підсумовує позиції. Позиція одна, тому підсумок сніданку збігається з її КБЖУ. Результати є обчислюваними значеннями й не додаються у знімок як неоголошені атрибути класу Meal.

Якщо завтра довідковий FoodProduct.per100g зміниться, snapshotNutrition залишиться попереднім. Знімок перевіряє саме рішення лабораторної №2 про збереження історії.

### 3.2. Діаграма компонентів

Файл: [lab03_components.puml](lab03_components.puml).

Визначено **вісім внутрішніх компонентів** і **один зовнішній компонент FoodAI**. Компоненти є логічними модулями, а не дев’ятьма окремими серверами. Основні бізнес-можливості розділено між AccountsModule, TrainingModule, NutritionModule та ProgressModule; технічні обов’язки — між WebClient, PersistenceModule, FoodAIGateway та DomainKernel.

```plantuml
@startuml
title Fitness Assistant - Component Model
left to right direction
skinparam shadowing false
skinparam componentStyle uml2

package "Fitness Assistant" {
  component "WebClient" as WebClient
  component "AccountsModule" as AccountsModule
  component "TrainingModule" as TrainingModule
  component "NutritionModule" as NutritionModule
  component "ProgressModule" as ProgressModule
  component "PersistenceModule" as PersistenceModule
  component "FoodAIGateway" as FoodAIGateway
  component "DomainKernel" as DomainKernel
  interface "IDomainTypes" as IDomainTypes
}
component "FoodAI" as FoodAI <<external>>

AccountsModule -0)- WebClient : IAccounts
TrainingModule -0)- WebClient : ITraining
NutritionModule -0)- WebClient : INutrition
ProgressModule -0)- WebClient : IProgress
AccountsModule -0)- TrainingModule : IAccounts
AccountsModule -0)- NutritionModule : IAccounts
AccountsModule -0)- ProgressModule : IAccounts

PersistenceModule -0)- AccountsModule : IStorage
PersistenceModule -0)- TrainingModule : IStorage
PersistenceModule -0)- NutritionModule : IStorage
PersistenceModule -0)- ProgressModule : IStorage

FoodAIGateway -0)- NutritionModule : IFoodRecognition
FoodAI -0)- FoodAIGateway : IFoodAI

DomainKernel -- IDomainTypes
AccountsModule ..> IDomainTypes : <<use>>
TrainingModule ..> IDomainTypes : <<use>>
NutritionModule ..> IDomainTypes : <<use>>
ProgressModule ..> IDomainTypes : <<use>>

note bottom of PersistenceModule
  Application modules use storage contracts.
  Browser has no direct database access.
end note

note bottom of DomainKernel
  Shared domain types and contracts.
  These dependencies are library imports.
end note

legend bottom
  A -0)- B : IX
  A provides IX; B requires IX.
  Components are logical modules, not separate servers.
endlegend
@enduml
```

З’єднання A -0)- B : IX показує наданий кружечок біля A та необхідну розетку біля B: B використовує контракт IX компонента A. Пунктирні залежності до IDomainTypes показують використання спільних типів під час побудови застосунку. Це бібліотечні залежності, а не додаткові мережеві виклики.

#### Компоненти, інтерфейси та охоплення класів

| Компонент | Відповідальність | Класи / контракти з лабораторної №2 | Надає | Потребує |
|---|---|---|---|---|
| WebClient | Клієнтський інтерфейс для всіх UC | Немає серверних сутностей; відображає дані User, планів, тренувань, Meal і ProgressSummary | — | IAccounts, ITraining, INutrition, IProgress |
| AccountsModule | Облікові записи, права і профіль, UC01, UC02, UC04, UC05 | User, FitnessProfile; використовує NutritionTotals | IAccounts | IStorage; IDomainTypes як залежність бібліотеки |
| TrainingModule | Каталог, плани й результати, UC03, UC06, UC07, UC12 | ExerciseCatalog, Exercise, WorkoutPlan, WorkoutDay, PlannedExercise, Workout, WorkoutSet; User як власник і виконавець | ITraining | IAccounts, IStorage; IDomainTypes |
| NutritionModule | Прийоми їжі та їх КБЖУ, UC08, UC09, UC10 | Meal, MealItem, FoodProduct; User; контракт NutritionCalculable і значення NutritionTotals | INutrition | IAccounts, IStorage, IFoodRecognition; IDomainTypes |
| ProgressModule | Підсумки за період, UC11 | ProgressSummary; User, Workout, Meal, NutritionTotals | IProgress | IAccounts, IStorage; IDomainTypes |
| PersistenceModule | Завантаження й атомарне збереження стану | Збережені User, FitnessProfile, ExerciseCatalog, Exercise, WorkoutPlan, WorkoutDay, PlannedExercise, Workout, WorkoutSet, Meal, MealItem, FoodProduct; значення NutritionTotals усередині власників | IStorage | Доступ до PostgreSQL показано на діаграмі розгортання |
| FoodAIGateway | Адаптація виклику зовнішнього сервісу UC10 | FoodRecognitionService, FoodSuggestion | IFoodRecognition | IFoodAI |
| DomainKernel | Спільні доменні типи та контракти | TrackedEntry, NutritionTotals, NutritionCalculable; переліки UserRole, FitnessGoal, WorkoutStatus, MealType | IDomainTypes | — |
| FoodAI (зовнішній) | Розпізнавання фото; актор FoodAI з лабораторної №1 | Внутрішня модель провайдера не визначається нашим проєктом | IFoodAI | — |

Таблиця показує класи, з якими працює компонент, а не взаємовиключне володіння кожним файлом. Наприклад, User потрібен кільком сценаріям як власник даних, а NutritionTotals використовується і для харчування, і для добової цілі та прогресу. Усі 17 класів, інтерфейс NutritionCalculable і чотири переліки лабораторної №2 мають місце у декомпозиції.

#### Контракти взаємодії

| Інтерфейс | Надає | Потребує | Зміст контракту |
|---|---|---|---|
| IAccounts | AccountsModule | WebClient, TrainingModule, NutritionModule, ProgressModule | Реєстрація, вхід, перевірка користувача й ролі, зміна профілю, розрахунок цілі; доменні операції User.register(), authenticate(), updateProfile(), FitnessProfile.calculateDailyTarget() |
| ITraining | TrainingModule | WebClient | Пошук вправ, редагування каталогу з перевіркою ролі, створення плану, запис підходів і завершення; ExerciseCatalog.search(), User.createWorkoutPlan(), User.startWorkout(), Workout.addSet(), complete() |
| INutrition | NutritionModule | WebClient | Ручне або підтверджене фото-введення, розрахунок і запис; Meal.addItem(), addRecognizedItem(), calculateNutrition(), User.recordMeal() |
| IProgress | ProgressModule | WebClient | Підсумок за датами; User.getProgress(), ProgressSummary.refresh() |
| IStorage | PersistenceModule | AccountsModule, TrainingModule, NutritionModule, ProgressModule | Інфраструктурний контракт читання і транзакційного збереження; це не додаткова бізнес-операція з лабораторної №2 |
| IFoodRecognition | FoodAIGateway | NutritionModule | FoodRecognitionService.recognize(image) повертає List<FoodSuggestion>; помилки або тайм-аут не створюють MealItem |
| IFoodAI | FoodAI | FoodAIGateway | Зовнішній API приймання фото та повернення припущень; формат конкретного провайдера ізолює шлюз |
| IDomainTypes | DomainKernel | AccountsModule, TrainingModule, NutritionModule, ProgressModule | Спільні визначення TrackedEntry, NutritionTotals, NutritionCalculable і переліків; використання бібліотеки, а не мережевий API |

Назви IAccounts, ITraining тощо є архітектурними контрактами компонентів. Вони не замінюють доменний інтерфейс NutritionCalculable та не додають неіснуючих бізнес-методів у класи лабораторної №2. IStorage описує майбутній інфраструктурний шар; при деталізації його операцій у наступних моделях їх потрібно буде явно узгодити з моделлю класів.

Обрана декомпозиція забезпечує такі властивості:
- Браузер працює через API і не має прямого доступу до PostgreSQL.
- Бізнес-модулі залежать від контракту сховища, а не від конкретних SQL-запитів.
- NutritionModule отримує припущення через IFoodRecognition і зберігає тільки перевірені користувачем продукти та масу.
- Відмова FoodAI не блокує ручне введення.
- DomainKernel не залежить від вебінтерфейсу, SQL або зовнішнього API.

### 3.3. Діаграма розгортання

Файл: [lab03_deployment.puml](lab03_deployment.puml).

Обрано **п’ять вузлів верхнього рівня**: пристрій клієнта, вебсервер, сервер застосунку, сервер бази даних, зовнішній провайдер FoodAI. Браузер, контейнер і PostgreSQL додатково показано як вкладені середовища виконання.

```plantuml
@startuml
title Fitness Assistant - Planned Deployment
left to right direction
skinparam shadowing false

node "Client device" as ClientNode <<device>> {
  node "Web browser" as Browser <<executionEnvironment>> {
    artifact "frontend-bundle.js\n(downloaded copy)" as BrowserBundle
  }
}

node "Web server" as WebNode <<server>> {
  artifact "frontend-bundle.js\n(static source)" as StaticBundle
  artifact "index.html" as IndexPage
  artifact "nginx.conf" as NginxConfig
}

node "Application server" as AppNode <<server>> {
  node "Application container" as AppRuntime <<executionEnvironment>> {
    artifact "fitness-api:lab03\n(container image)" as ApiImage
  }
}

node "Database server" as DbNode <<server>> {
  node "PostgreSQL" as PgRuntime <<executionEnvironment>> {
    artifact "fitness-schema.sql" as SchemaArtifact
    artifact "fitness-db\n(persistent data)" as DbData
  }
}

node "FoodAI provider" as FoodAINode <<external>> {
  artifact "recognition-api\n(provider deployment)" as FoodAIArtifact
}

ClientNode -- WebNode : HTTPS / TCP 443\nstatic files and API requests
WebNode -- AppNode : HTTPS / TCP 8443\nREST / JSON; multipart photo
AppNode -- DbNode : PostgreSQL protocol over TLS\nTCP 5432
AppNode -- FoodAINode : HTTPS / TCP 443\nrecognition API

note bottom of ApiImage
  AccountsModule, TrainingModule,
  NutritionModule, ProgressModule,
  PersistenceModule, FoodAIGateway,
  DomainKernel are packaged together.
end note

note bottom of WebNode
  Nginx serves the frontend and proxies /api.
  WebClient executes in the user's browser.
end note

note bottom of FoodAINode
  External provider owns this deployment.
  No API keys are stored in the browser bundle.
end note
@enduml
```

#### Вузли та артефакти

| Вузол | Артефакти | Зв’язок із компонентами |
|---|---|---|
| ClientNode / Web browser | frontend-bundle.js, завантажена копія | WebClient виконується у браузері |
| WebNode / Web server | frontend-bundle.js як статичне джерело, index.html, nginx.conf | Публікує файли WebClient і проксіює /api до серверного застосунку |
| AppNode / Application container | fitness-api:lab03, образ контейнера | AccountsModule, TrainingModule, NutritionModule, ProgressModule, PersistenceModule, FoodAIGateway, DomainKernel |
| DbNode / PostgreSQL | fitness-schema.sql, fitness-db як постійні дані | Сховище, яке використовує PersistenceModule |
| FoodAINode / FoodAI provider | recognition-api, розгортання зовнішнього провайдера | Зовнішній компонент FoodAI |

Артефакти позначають заплановані результати майбутнього збирання й розгортання. Їхні назви на схемі не означають, що контейнерний образ, SQL-схема або API вже створені та додаються до цієї роботи.

Дві копії frontend-bundle.js пояснюють його доставку: джерело розміщується на вебсервері, завантажена копія виконується у браузері. Логічні модулі бекенду упаковуються разом в один образ; для них не потрібні окремі машини чи мережеві протоколи.

#### Шляхи комунікації

| Вузли | Протокол / порт | Призначення |
|---|---|---|
| ClientNode — WebNode | HTTPS, TCP 443 | Завантаження сторінки та bundle, API-запити |
| WebNode — AppNode | HTTPS, TCP 8443; REST/JSON, multipart для фото | Проксіювання API; передавання фото від клієнта до бекенду |
| AppNode — DbNode | Протокол PostgreSQL поверх TLS, TCP 5432 | Читання та транзакційне збереження даних |
| AppNode — FoodAINode | HTTPS, TCP 443 | Передавання фото і отримання припущень зовнішнього сервісу |

REST/JSON описує формат і спосіб обміну на прикладному рівні, HTTPS — захищений транспорт HTTP. Зв’язок із PostgreSQL не позначено як HTTP: використовується його власний протокол поверх TCP із TLS.

Порти 8443 і 5432 — проєктні параметри внутрішніх служб, а не відкриті користувачеві адреси. Публічний вхід — вебсервер; база даних доступна серверному застосунку. Ключ зовнішнього FoodAI зберігатиметься в конфігурації серверного середовища, а не у браузерному bundle чи вихідних діаграмах.

## 4. Узгодженість з попередніми лабами

| Елемент | Де вже є | Що зроблено в лабораторній №3 |
|---|---|---|
| UC08 включає UC09 | Лабораторна №1 | Знімок показує непорожній Meal і коректний розрахунок КБЖУ |
| UC10 необов’язково розширює UC08 | Лабораторна №1 | photoUsed = false у знімку; окремий шлюз розпізнавання збережено в архітектурі |
| User–TrackedEntry, Meal–MealItem, MealItem–FoodProduct | Лабораторна №2 | Кожний лінк об’єктів відповідає одному з цих зв’язків |
| TrackedEntry | Лабораторна №2 | Meal успадковує id, createdAt і note; прямий екземпляр абстрактного класу не створюється |
| NutritionTotals | Лабораторна №2 | Чотири десяткові значення для продукту та окрема копія у MealItem |
| UserRole і MealType | Лабораторна №2 | Використано оголошені значення Member і Breakfast |
| Усі класи й операції | lab02_classes.puml | Доменну модель не змінено; компоненти використовують її типи та операції |
| Інфраструктурні контракти й артефакти | Нова деталізація | Додано в архітектурні діаграми та словник; це не нові доменні класи |

Атрибути не перейменовано і не додано до знімка неоголошених полів. Доменна діаграма класів залишається попередньою. glossary.md доповнено назвами компонентів, контрактів, вузлів та артефактів, щоб у наступних роботах не виникли альтернативні назви тих самих частин.

### Перевірка комплекту

| Вимога | Результат |
|---|---|
| 4–5 класів у знімку | 5 класів, 6 екземплярів |
| Правдоподібні типізовані значення | UUID, рядки, ISO-дати, Boolean, Decimal, значення оголошених enum |
| Лінки відповідають класам | 3 лінки; враховано успадкування Meal від TrackedEntry |
| Щонайменше 5 компонентів | 8 внутрішніх і 1 зовнішній |
| Інтерфейс для кожного компонента | Є надані та/або необхідні контракти в схемі й таблиці |
| Ball-and-socket та залежності | 13 з’єднань -0)-, 4 залежності до IDomainTypes |
| Щонайменше 4 інфраструктурні вузли | 5 верхнього рівня плюс вкладені середовища |
| Артефакти на вузлах | Є в усіх 5 вузлах верхнього рівня або їхніх середовищах виконання |
| Протоколи на шляхах | Підписано всі 4 шляхи |
| Узгодженість вихідних файлів | Кожний блок PlantUML у звіті дослівно збігається зі своїм .puml |
| Формат здачі | Markdown і 3 файли .puml; експортовані зображення не додаються |

Статична перевірка охоплює оголошені класи й атрибути знімка, типи значень, лінки, кількість компонентів та вузлів, посилання у звіті й точний збіг кодових блоків.

## 5. Використання ШІ

ChatGPT використано для чернеток діаграм, прикладів даних і пояснень. Перевірено відповідність класам, інтерфейси компонентів та розміщення артефактів.

## 6. Висновки

Діаграма об’єктів перевірила фрагмент моделі харчування конкретним прикладом: прийом їжі належить користувачу, містить одну позицію, а розрахунок для 80 г узгоджений із NutritionTotals. Історична копія per100gSnapshot захищає старий запис від майбутніх змін продукту.

Діаграма компонентів визначила вісім внутрішніх модулів, контракти між ними та межу зовнішнього FoodAI. Діаграма розгортання показала п’ять верхньорівневих вузлів, артефакти та протоколи обміну; сім серверних компонентів можуть входити до одного застосунку.

Для першого пояснення архітектури замовнику або новому розробнику найкраще підходить **діаграма компонентів**: вона показує основні відповідальності та залежності без деталей окремого сніданку чи налаштувань портів. Діаграма об’єктів корисна для перевірки даних, а розгортання — для обговорення інфраструктури.

## 7. Джерела

1. Умова лабораторної роботи №3 «Побудова діаграм об’єктів, компонентів та розгортання», надана викладачем.
2. Рекомендації до лабораторних МАПЗ, надані викладачем.
3. [Модель класів лабораторної №2](../lab02/lab02_classes.puml).
4. [PlantUML: Object Diagram](https://plantuml.com/object-diagram).
5. [PlantUML: Component Diagram](https://plantuml.com/component-diagram).
6. [PlantUML: Deployment Diagram](https://plantuml.com/deployment-diagram).
