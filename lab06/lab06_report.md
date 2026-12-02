# Лабораторна робота №6. Побудова діаграм послідовності для ключових сценаріїв системи

**Студент:** Хробуст Богдан Павлович  
**Група:** ІПЗ-23-4  
**Предметна область:** вебзастосунок «Фітнес-помічник»

## 1. Мета

Побудувати взаємодії ключових сценаріїв харчування й тренування, показати синхронні та асинхронні повідомлення, керування повторними спробами, час життя тимчасового об’єкта та перевірити відповідність повідомлень методам класів і станам Workout.

## 2. Вихідні дані та вибір сценаріїв

Використано [UC07 і UC08 з лабораторної №1](../lab01/lab01_report.md), [модель класів лабораторної №2](../lab02/lab02_classes.puml), [архітектуру лабораторної №3](../lab03/lab03_components.puml), [діяльність UC08 лабораторної №4](../lab04/lab04_meal_activity.puml) та [стани Workout лабораторної №5](../lab05/lab05_workout_state.puml).

Обрано два основні сценарії та одну винесену під-взаємодію:
- **A, UC08:** редагування і збереження прийому їжі; фото як необов’язкове розширення UC10, повтори введення та запису.
- **B, UC07:** початок, запис підходів, пауза/відновлення та спроба завершення тренування з перевіркою стану.
- **R01:** асинхронне опрацювання фото, винесене з A через ref.

Діаграми деталізують частини сценаріїв, що потребують взаємодії об’єктів. Попередні кроки авторизації й вибору дати/дня зафіксовано як передумови, щоб не повторювати весь інтерфейс застосунку.

### 2.1. Учасники та фрагменти

| Подання | Ініціатор і межі | Лінії життя | Фрагменти |
|---|---|---|---|
| A | Користувач редагує вже створений незбережений Meal; завершення — запис або відмова від подальших спроб, потім закриття форми | Актор, User, Meal, FoodRecognitionService, тимчасова MealEntrySession | par, loop, alt, opt, ref |
| B | Користувач працює з Workout у Planned; завершення — прийнятий або відхилений complete() | Актор, Workout, WorkoutDay | loop, alt, opt |
| R01 | FoodRecognitionService вже отримав requestRecognition(); завершення — callback або відкидання застарілого результату | MealEntrySession, FoodRecognitionService, зовнішній FoodAIEndpoint | alt, самовиклик; асинхронні callbacks |

## 3. Виконання

### 3.1. Уточнення структурної моделі

Побудова взаємодій виявила, що наявні доменні класи не описують час життя форми та асинхронні callbacks. Ці прогалини **усунено**, а не залишено як «потребує додавання».

| Елемент | Що додано | Навіщо |
|---|---|---|
| MealEntrySession | Керівний клас, 4 поля та 8 методів | Тимчасовий контекст редагування, кореляція фото, повторні submit(), close() |
| FoodRecognitionService | pendingRequests; requestRecognition() і cancelRecognition() | Асинхронний зовнішній запит та скасування доставки callback |
| FoodAIEndpoint | Зовнішній інтерфейс recognize()/isAvailable() | Типізований контракт зовнішньої лінії життя |
| Зв’язки | Сесія → User, сесія → Meal, залежності шлюзу і контракту | Визначають об’єкти, з якими працює сесія |

Оновлено lab02_classes.puml, його дослівний блок у lab02_report.md та glossary.md. Після уточнення модель містить 18 класів, 2 інтерфейси й 4 переліки. Новий керівний клас не є новою користувацькою функцією: він реалізує вже визначені UC08–UC10.

У компонентній моделі MealEntrySession належить NutritionModule; FoodRecognitionService залишається в FoodAIGateway, а FoodAIEndpoint — контрактом зовнішнього FoodAI. Нова фізична служба або сервер не додаються.

### 3.2. Сценарій A — додавання їжі

Файл: [lab06_meal_sequence.puml](lab06_meal_sequence.puml).

```plantuml
@startuml
title A — UC08: додавання їжі та повторні спроби
autonumber
skinparam sequenceMessageAlign center
actor "Зареєстрований користувач" as Member
participant "user : User" as User
participant "meal : Meal" as Meal
participant "recognition : FoodRecognitionService" as Recognition

note over Member, Meal
  Передумова: користувач авторизований;
  незбережений Meal уже створений для обраної дати й типу.
end note

create participant "edit : MealEntrySession" as Session
Member -> Session : initialize(user, meal)
activate Session
par незалежне читання підсумку дня
  Session -> User : getProgress(date, date)
  activate User
  User --> Session : progress : ProgressSummary
  deactivate User
else незалежне читання опису чернетки
  Session -> Meal : describe()
  activate Meal
  Meal --> Session : description : String
  deactivate Meal
end
Session --> Member : void / форму підготовлено
deactivate Session

loop поки !recorded і користувач продовжує редагування
  alt обрано фотографію
    Member -> Session : requestPhoto(image)
    activate Session
    Session ->> Recognition : requestRecognition(requestId, image, edit)
    activate Recognition
    Session --> Member : void / запит поставлено в обробку
    deactivate Session

    ref over Session, Recognition
      R01 — оброблення вже надісланого запиту
      lab06_photo_recognition.puml
    end ref
    deactivate Recognition

    opt результат отримано і користувач підтвердив продукт та масу
      Member -> Session : confirmSuggestion(suggestion, product, mass)
      activate Session
      Session -> Meal : addRecognizedItem(suggestion, product, mass)
      activate Meal
      Meal --> Session : item : MealItem
      deactivate Meal
      Session --> Member : void
      deactivate Session
    end
  else обрано ручне введення
    Member -> Session : addManualItem(product, mass)
    activate Session
    alt mass > 0 та харчова цінність визначена
      Session -> Meal : addItem(product, mass)
      activate Meal
      Meal --> Session : item : MealItem
      deactivate Meal
    else некоректні дані
      note over Session : Позицію не створено; показано причину помилки.
    end
    Session --> Member : void / результат редагування
    deactivate Session
  end

  Member -> Session : submit()
  activate Session
  Session -> Meal : validate()
  activate Meal
  Meal --> Session : valid : Boolean
  deactivate Meal
  alt valid = true
    Session -> Meal : calculateNutrition()
    activate Meal
    Meal --> Session : totals : NutritionTotals
    deactivate Meal
    Session -> User : recordMeal(meal)
    activate User
    alt транзакція завершилася успішно
      User --> Session : void
    else транзакцію відхилено або відкочено
      User --> Session : виняток збереження
    end
    deactivate User
    alt запис підтверджено
      note over Session : recorded = true
      Session --> Member : true
    else запис не відбувся
      Session --> Member : false / дані залишено у формі
    end
  else valid = false
    Session --> Member : false / виправити дані
  end
  deactivate Session
end

Member -> Session : close()
activate Session
opt requestId ще зареєстрований
  Session -> Recognition : cancelRecognition(requestId)
  activate Recognition
  Recognition --> Session : void
  deactivate Recognition
end
Session --> Member : void
deactivate Session
destroy Session
note over User, Meal
  Закрито лише тимчасову сесію редагування.
  Збережений Meal і його MealItem не знищуються.
end note
@enduml
```

**Як читати.** Актор створює тимчасову сесію першим викликом initialize(user, meal). Початковий підсумок дня й опис чернетки читаються в par: обидві дії є незалежними читаннями до запису Meal. Підсумок не включає поточну незбережену чернетку.

Далі loop триває, доки запис не підтверджено й користувач продовжує редагування. Ручна гілка не створює MealItem із некоректною масою. Фото-гілка викликає requestPhoto(), асинхронно надсилає requestRecognition() та одразу повертає керування актору. ref R01 показує подальше опрацювання **цього самого** запиту й доставку callback, а не другий виклик.

opt із підтвердженням фото виконується тільки за успішного результату й згоди користувача. Непідтверджені FoodSuggestion не стають MealItem. Якщо фото не вдалося або користувач його не підтвердив, наступна ітерація дозволяє ручне введення.

submit() перевіряє Meal, розраховує КБЖУ й викликає User.recordMeal(). true повертається тільки після підтвердженої транзакції; при помилці чи некоректних даних повертається false, і введене не втрачається. Після виходу з loop close() прибирає активну реєстрацію фото-запиту, якщо вона ще є, і сесія знищується. Збережений Meal від цього не видаляється.

**Обмеження повтору:** при невизначеному результаті через втрату підтвердження спочатку перевіряється запис за тим самим Meal.id. Повтор зі свіжим id міг би подвоїти щоденник, тому повторні submit() працюють з тим самим Meal.

### 3.3. Під-взаємодія R01 — фото

Файл: [lab06_photo_recognition.puml](lab06_photo_recognition.puml).

```plantuml
@startuml
title R01 — оброблення запиту розпізнавання фото
autonumber
skinparam sequenceMessageAlign center
participant "edit : MealEntrySession" as Session
participant "recognition : FoodRecognitionService" as Recognition
participant "FoodAI : FoodAIEndpoint\n(зовнішній контракт)" as Provider

note over Session, Recognition
  Вхід: requestRecognition(requestId, image, edit)
  уже доставлено асинхронно у сценарії A.
  Це продовження того самого виклику, не повторний запит.
end note

activate Recognition
Recognition -> Recognition : recognize(image)
activate Recognition
Recognition -> Provider : recognize(image)
activate Provider
alt відповідь містить коректні припущення
  Provider --> Recognition : suggestions : List<FoodSuggestion>
else помилка виклику зовнішнього контракту
  Provider --> Recognition : виняток провайдера або транспорту
end
deactivate Provider
Recognition --> Recognition : suggestions або виняток
deactivate Recognition

alt requestId зареєстрований та сесію не закрито
  alt recognize() завершився успішно
    Recognition ->> Session : acceptRecognition(requestId, suggestions)
    activate Session
    note over Session
      Перевірити requestId і підготувати припущення для користувача.
      MealItem ще не створюються.
    end note
    deactivate Session
  else recognize() завершився помилкою або тайм-аутом
    Recognition ->> Session : failRecognition(requestId, reason)
    activate Session
    note over Session : Зняти очікування; запропонувати ручне введення.
    deactivate Session
  end
else запит скасовано або результат застарів
  note over Recognition : Відкинути результат без callback до закритої сесії.
end

note over Recognition
  Вилучити завершений requestId з pendingRequests.
  Тайм-аут задає timeoutSeconds локального шлюзу.
  Зовнішня активація описує час мережевого виклику,
  а не повний час роботи віддаленого сервера.
end note
deactivate Recognition
@enduml
```

**Як читати.** У R01 вхідний асинхронний requestRecognition() уже доставлений. Початкова активація FoodRecognitionService відповідає активації, показаній над ref у A; два файли є двома поданнями одного виконання.

Шлюз самовикликом виконує наявний recognize(image), який використовує зовнішній контракт FoodAIEndpoint.recognize(image). Це синхронні виклики з поверненнями; помилка провайдера або транспорту є винятковим завершенням, а не успішним результатом іншого типу.

Після оброблення перевіряється реєстрація requestId. Успіх доставляється методом acceptRecognition(), помилка або локальний тайм-аут — failRecognition(). Це асинхронні повідомлення: шлюз не очікує синхронної відповіді сесії. Успішний callback лише готує припущення для перегляду. Застарілий або скасований запит не отримує callback.

timeoutSeconds обмежує час клієнтського мережевого виклику шлюзу. Закриття локальної активації зовнішнього контракту не означає фізичного припинення всіх обчислень сервера FoodAI. Ця деталізація узгоджується з незалежним очікуванням і тайм-аутом A13 лабораторної №4.

### 3.4. Сценарій B — запис тренування

Файл: [lab06_workout_sequence.puml](lab06_workout_sequence.puml).

```plantuml
@startuml
title B — UC07: підходи, пауза та завершення Workout
autonumber
skinparam sequenceMessageAlign center
actor "Зареєстрований користувач" as Member
participant "workout : Workout" as Workout
participant "day : WorkoutDay" as Day

note over Member, Day
  Передумова: Workout створений у Planned,
  basedOn = day належить плану цього користувача.
  Перевірку сесії та створення запису винесено за межі фрагмента.
end note

Member -> Workout : start()
activate Workout
Workout -> Day : validate()
activate Day
Day --> Workout : validDay : Boolean
deactivate Day
alt validDay = true
  note over Workout : InProgress / AwaitingFirstSet; startedAt задано один раз.
  Workout --> Member : void / тренування почалося
else validDay = false
  Workout --> Member : відмова; стан Planned збережено
end
deactivate Workout

loop поки status = InProgress і користувач записує підходи
  Member -> Workout : addSet(exercise, repetitions, weightKg)
  activate Workout
  alt validSet = true
    note over Workout
      Перший підхід: AwaitingFirstSet -> RecordingSets.
      Наступні підходи: внутрішній перехід RecordingSets.
    end note
    Workout --> Member : set : WorkoutSet
  else validSet = false
    Workout --> Member : помилка даних; стан і sets не змінено
  end
  deactivate Workout

  opt користувач обрав паузу
    Member -> Workout : pause()
    activate Workout
    Workout --> Member : void / Paused; підстан збережено в історії
    deactivate Workout
    opt користувач обрав продовження
      Member -> Workout : resume()
      activate Workout
      Workout --> Member : void / попередній підстан InProgress
      deactivate Workout
    end
  end
end

Member -> Workout : complete()
activate Workout
alt status = InProgress та sets не порожня
  Workout -> Workout : validate()
  activate Workout
  Workout --> Workout : validWorkout : Boolean
  deactivate Workout
  alt validWorkout = true
    note over Workout : Completed; endedAt задано; машина станів завершується.
    Workout --> Member : void / завершено
  else validWorkout = false
    Workout --> Member : відмова; виправити дані без зміни стану
  end
else status = Paused або Planned або sets порожня
  Workout --> Member : відмова; complete() у цьому стані недопустиме
end
deactivate Workout
@enduml
```

**Як читати.** На вході вже існує Workout у Planned, пов’язаний із днем власного плану. start() перевіряє WorkoutDay.validate(); правильний день переводить тренування до InProgress / AwaitingFirstSet, неправильний залишає Planned.

У loop користувач передає результати підходів. validSet має той самий зміст, що й у лабораторній №5. Перший прийнятий addSet() веде до RecordingSets, наступні — внутрішні переходи цього підстану. Помилкові дані не збільшують sets.

opt може призупинити тренування. Вкладений opt відновлює його лише за бажанням користувача; якщо продовження не обрано, status залишається Paused і умова наступної ітерації loop хибна.

complete() розрізняє допустимий активний стан із підходами та Paused/Planned/порожній запис. У допустимій гілці Workout самовикликом validate() перевіряє дані. Лише true дозволяє Completed і встановлення endedAt. В інших гілках користувач отримує відмову без зміни стану.

У цій діаграмі абстраговано інтерфейс і транспорт: актор ініціює виклики доменного об’єкта, а не отримує прямий доступ до приватних полів чи бази даних.

### 3.5. Простежуваність усіх викликів

У таблиці наведено кожний унікальний операційний виклик комплекту. Повторення всередині loop або в декількох гілках використовує ту саму сигнатуру.

| Повідомлення | Тип отримувача | Оголошена сигнатура | Висновок |
|---|---|---|---|
| `A: initialize(user, meal)` | MealEntrySession | `initialize(user : User, meal : Meal) : void` | Додано в лабі №6; перший виклик створеної сесії |
| `A: getProgress(date, date)` | User | `getProgress(from : Date, to : Date) : ProgressSummary` | Наявний метод; початковий підсумок без незбереженого Meal |
| `A: describe()` | Meal | `describe() : String` | Наявний метод; читання опису чернетки |
| `A: requestPhoto(image)` | MealEntrySession | `requestPhoto(image : Binary) : void` | Додано; ініціює асинхронний запит |
| `A: requestRecognition(requestId, image, edit)` | FoodRecognitionService | `requestRecognition(requestId : UUID, image : Binary, replyTo : MealEntrySession) : void` | Додано; асинхронне повідомлення ->> |
| `A: confirmSuggestion(suggestion, product, mass)` | MealEntrySession | `confirmSuggestion(suggestion : FoodSuggestion, product : FoodProduct, massGrams : Decimal) : void` | Додано; тільки після перевірки користувачем |
| `A: addRecognizedItem(suggestion, product, mass)` | Meal | `addRecognizedItem(suggestion : FoodSuggestion, product : FoodProduct, confirmedMassGrams : Decimal) : MealItem` | Наявний метод; назва аргументу mass не змінює сигнатуру |
| `A: addManualItem(product, mass)` | MealEntrySession | `addManualItem(product : FoodProduct, massGrams : Decimal) : void` | Додано; перевіряє параметри редагування |
| `A: addItem(product, mass)` | Meal | `addItem(product : FoodProduct, massGrams : Decimal) : MealItem` | Наявний метод |
| `A: submit()` | MealEntrySession | `submit() : Boolean` | Додано; true лише після підтвердженого запису |
| `A: validate()` | Meal | `validate() : Boolean` | Наявний метод |
| `A: calculateNutrition()` | Meal | `calculateNutrition() : NutritionTotals` | Наявний метод; UC09 усередині UC08 |
| `A: recordMeal(meal)` | User | `recordMeal(meal : Meal) : void` | Наявний метод; транзакційне збереження |
| `A: close()` | MealEntrySession | `close() : void` | Додано; закриває сесію перед destroy |
| `A: cancelRecognition(requestId)` | FoodRecognitionService | `cancelRecognition(requestId : UUID) : void` | Додано; прибирає реєстрацію callback |
| `R01: recognize(image), самовиклик` | FoodRecognitionService | `recognize(image : Binary) : List<FoodSuggestion>` | Наявний синхронний метод |
| `R01: recognize(image), зовнішній виклик` | FoodAIEndpoint | `recognize(image : Binary) : List<FoodSuggestion>` | Додано зовнішній інтерфейс-контракт |
| `R01: acceptRecognition(requestId, suggestions)` | MealEntrySession | `acceptRecognition(requestId : UUID, suggestions : List<FoodSuggestion>) : void` | Додано; асинхронний callback успіху |
| `R01: failRecognition(requestId, reason)` | MealEntrySession | `failRecognition(requestId : UUID, reason : String) : void` | Додано; асинхронний callback помилки |
| `B: start()` | Workout | `start() : void` | Наявний метод; Planned → InProgress |
| `B: validate()` | WorkoutDay | `validate() : Boolean` | Наявний метод, guard початку |
| `B: addSet(exercise, repetitions, weightKg)` | Workout | `addSet(exercise : Exercise, repetitions : Int, weightKg : Decimal) : WorkoutSet` | Наявний метод; коректні й помилкові параметри |
| `B: pause()` | Workout | `pause() : void` | Наявний метод |
| `B: resume()` | Workout | `resume() : void` | Наявний метод; повернення через історію |
| `B: complete()` | Workout | `complete() : void` | Наявний метод; захист за станом |
| `B: validate(), самовиклик` | Workout | `validate() : Boolean` | Наявний метод, guard завершення |

**Повернення й життєвий цикл.** Пунктирні стрілки з Boolean, String, WorkoutSet, MealItem, NutritionTotals, ProgressSummary, void або винятком є відповідями на вже перелічені виклики; вони не вимагають окремого методу отримувача. Для асинхронних callbacks зворотної синхронної відповіді немає.

create participant перед initialize() починає лінію життя нової сесії. initialize() є оголошеною операцією її початкового налаштування, а розміщений після close() destroy — нотація закінчення життя об’єкта, не неоголошений виклик destroy(). Вхідні Meal та User існують до сценарію й не знищуються.

Типи й кількість аргументів збігаються з моделлю. Скорочені імена date, mass, edit означають значення Date, Decimal та посилання на MealEntrySession, а не зміни сигнатур.

### 3.6. Звірка зі станами Workout

| Повідомлення сценарію B | Стани лабораторної №5 | Результат звірки |
|---|---|---|
| start() з коректним днем | Planned → InProgress / AwaitingFirstSet | Узгоджено; startedAt задається один раз |
| start() з некоректним днем | Guard basedOn.validate() хибний | Залишається Planned |
| Перший правильний addSet() | AwaitingFirstSet → RecordingSets | Узгоджено |
| Наступний правильний addSet() | Внутрішній перехід RecordingSets | Не виконує повторний entry InProgress |
| addSet() із хибним validSet | Прийнятного переходу немає | Помилка без зміни sets |
| pause() | Обидва підстани InProgress → Paused | Історія запам’ятовує конкретний підстан |
| resume() | Paused → WorkoutHistory → останній підстан | Узгоджено |
| complete() після підходів та validate() = true | RecordingSets → Completed | Узгоджено |
| complete() у Paused або перед першим підходом | Стрілки немає | Відмова, а не примусовий Completed |

При початковому проєктуванні взаємодії потрібно було врахувати, що після opt pause() користувач не обов’язково вибирає resume(). Тому до завершальної перевірки внесено явну гілку Paused; завершення не викликається як безумовно успішна дія.

Розширення структурної моделі стосуються сесії Meal та шлюзу; поведінка Workout не змінюється. Діаграму станів лабораторної №5 залишено без змін.

### 3.7. Відповідність вимогам

| Вимога | Де виконано |
|---|---|
| Два ключові сценарії | A: UC08 з UC09/UC10; B: UC07 |
| ≥3 лінії життя в кожній діаграмі | A: 5; B: 3; R01: 3 |
| Актор або зовнішній учасник | Member у A/B; зовнішній FoodAIEndpoint у R01 |
| Синхронні виклики та повернення | initialize(), validate(), recordMeal(), start(), complete() та інші |
| Асинхронні повідомлення | requestRecognition(), acceptRecognition(), failRecognition() з ->> |
| Самовиклик | recognize() у R01, validate() у B |
| Створення/знищення тимчасового об’єкта | MealEntrySession у A |
| alt | Вибір способу вводу, результат запису, перевірка стану Workout |
| opt | Підтвердження фото, закриття активного запиту, пауза й відновлення |
| loop | Повтори редагування/запису у A та підходів у B |
| par | Незалежне початкове читання підсумку й опису у A |
| ref з реально доданою під-взаємодією | R01, файл lab06_photo_recognition.puml |
| Активації | На всіх об’єктах, які обробляють показані виклики, включно з вкладеними самовикликами |
| Таблиця простежуваності | Пункт 3.5; усі потрібні методи вже внесені в модель |
| Звірка зі станами | Пункт 3.6 |
| Джерела діаграм | Три .puml та ідентичні блоки у звіті |

Матеріали роботи містять Markdown-звіт і три вихідні файли PlantUML. Кодові блоки у звіті відповідають вихідним файлам.

## 4. Узгодженість з попередніми лабами

| Елемент | Попередня модель | Уточнення в лабораторній №6 |
|---|---|---|
| UC07–UC10 | Лабораторна №1 | Функції та актори не змінено |
| Класи та операції | Лабораторна №2 | Додано MealEntrySession і FoodAIEndpoint, асинхронні методи шлюзу; синхронізовано вихідний файл і звіт |
| Компоненти | Лабораторна №3 | Новий керівний клас належить NutritionModule; gateway та зовнішній контракт залишаються у відповідних межах |
| Перевірка даних, збереження та тайм-аут | Лабораторна №4 | submit(), callbacks і транзакційний recordMeal() деталізують її дії |
| Стани Workout | Лабораторна №5 | Повідомлення не порушують переходів та заборон |
| Словник | glossary.md | Додано сигнатури, інтерфейс, реєстрацію запитів та життєвий цикл тимчасової сесії |

## 5. Протокол використання ШІ

ChatGPT використано для чернеток діаграм послідовності й пояснень. Уточнено асинхронні виклики, сигнатури методів і відповідність станам Workout.

## 6. Висновки

Створено дві основні взаємодії та одну винесену під-взаємодію. Повтори запису й підходів показано через loop, альтернативи — через alt/opt, незалежні читання — через par.

Виявлені прогалини структурної моделі усунуто тимчасовою сесією редагування, типізованим контрактом зовнішнього сервісу та окремими асинхронними методами. Тепер кожний виклик має метод отримувача, а завершення тимчасового контексту не видаляє доменні дані.

Поведінка Workout узгоджена з історією й заборонами лабораторної №5. Зокрема, пауза не означає автоматичного відновлення і не дозволяє безумовного завершення тренування.

## 7. Джерела

1. Умова лабораторної роботи №6, надана викладачем.
2. Загальні рекомендації до лабораторних МАПЗ, надані викладачем.
3. [Специфікації сценаріїв](../lab01/lab01_report.md).
4. [Уточнена модель класів](../lab02/lab02_classes.puml).
5. [Машина станів Workout](../lab05/lab05_workout_state.puml).
6. [PlantUML: Sequence Diagram](https://plantuml.com/sequence-diagram).
