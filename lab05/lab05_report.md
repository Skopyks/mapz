# Лабораторна робота №5. Побудова діаграми станів об’єкта

**Студент:** Хробуст Богдан Павлович  
**Група:** ІПЗ-23-4  
**Предметна область:** вебзастосунок «Фітнес-помічник»  
**Обраний клас:** Workout

## 1. Мета

Змоделювати життєвий цикл Workout за допомогою простих і складеного станів, історії, охоронних умов, дій входу та внутрішнього переходу. Перевірити однозначність реакцій на події й пояснити навмисно відсутні переходи.

## 2. Вихідні дані та вибір класу

Використано [специфікацію UC07 «Записати результати тренування»](../lab01/lab01_report.md), [модель класів лабораторної №2](../lab02/lab02_classes.puml), [компонент TrainingModule](../lab03/lab03_components.puml) та [словник](../glossary.md).

Workout обрано тому, що він має явний атрибут status: WorkoutStatus та методи start(), pause(), resume(), complete(), cancel(), addSet(). На відміну від довідкової Exercise, його поведінка природно залежить від стану: під час паузи підхід не записується, а завершений запис не можна знову запустити.

Workout містить performedOn, status, startedAt, endedAt; id, createdAt і note успадковуються від TrackedEntry. Зв’язок sets задає колекцію WorkoutSet, basedOn — обраний WorkoutDay.

### 2.1. Відбір станів і подій

| Атрибут, операція або вимога | Висновок для машини станів |
|---|---|
| status: WorkoutStatus | П’ять наявних статусів: Planned, InProgress, Paused, Completed, Cancelled |
| start() та startedAt | Перехід із Planned до активного тренування; час початку задається один раз |
| addSet(...) і композиція sets | В InProgress розрізняються очікування першого підходу та запис підходів |
| pause() і resume() | Вихід із InProgress та повернення через історію до попереднього підстану |
| complete() і вимога хоча б одного підходу | Завершення можливе лише з RecordingSets і за коректних даних |
| cancel() | Скасування можливе з усіх незавершених станів |
| endedAt | Заповнюється при переході до Completed або Cancelled |
| validate(), describe() | Запити не змінюють життєвий цикл; validate() також використано в охоронній умові |

Підстани AwaitingFirstSet і RecordingSets не додають значень до WorkoutStatus: обидва мають status = InProgress. Це деталізація активного стану. У поточній моделі їх можна відрізнити за порожньою/непорожньою колекцією sets.

## 3. Виконання

### 3.1. Діаграма станів

Файл: [lab05_workout_state.puml](lab05_workout_state.puml).

```plantuml
@startuml
title Фітнес-помічник — життєвий цикл Workout
hide empty description
skinparam shadowing false

state "Заплановано\nPlanned" as Planned
state "Пауза\nPaused" as Paused
state "Завершено\nCompleted" as Completed
state "Скасовано\nCancelled" as Cancelled

[*] --> Planned
Planned : entry / status = WorkoutStatus.Planned
Planned : entry / startedAt = null; endedAt = null
Planned --> InProgress : start() [basedOn.validate()] / startedAt = now
Planned --> Cancelled : cancel()

state "Виконується\nInProgress" as InProgress {
  state "Очікування першого підходу\nAwaitingFirstSet" as AwaitingFirstSet
  state "Запис підходів\nRecordingSets" as RecordingSets
  state WorkoutHistory <<history>>

  [*] --> AwaitingFirstSet
  WorkoutHistory --> AwaitingFirstSet

  AwaitingFirstSet --> RecordingSets : addSet(exercise, repetitions, weightKg)\n[validSet] / sets = sets + newSet
  RecordingSets : addSet(exercise, repetitions, weightKg) [validSet] / sets = sets + newSet
}

InProgress : entry / status = WorkoutStatus.InProgress
InProgress --> Paused : pause()
Paused : entry / status = WorkoutStatus.Paused
Paused --> WorkoutHistory : resume()
InProgress --> Cancelled : cancel()
Paused --> Cancelled : cancel()

RecordingSets --> Completed : complete()\n[sets->notEmpty() and validate()]

Completed : entry / status = WorkoutStatus.Completed; endedAt = now
Cancelled : entry / status = WorkoutStatus.Cancelled; endedAt = now
Completed --> [*]
Cancelled --> [*]

note right of RecordingSets
  addSet is an INTERNAL transition:
  it does not exit or re-enter this state.
  newSet is the WorkoutSet created by addSet.
end note

note bottom of InProgress
  validSet:
  repetitions > 0, weightKg >= 0,
  exercise belongs to the selected WorkoutDay.
  Both substates have status = InProgress.
end note

note bottom of Paused
  No addSet() or complete() transition.
  resume() restores the last active substate.
  startedAt and existing sets are preserved.
end note

note bottom of Completed
  Terminal business state.
  No resume(), cancel() or addSet() transition.
  The final pseudostate does not delete the record.
end note
@enduml
```

Діаграма містить **сім станів**, якщо врахувати складений InProgress, і **шість листових станів**: Planned, AwaitingFirstSet, RecordingSets, Paused, Completed, Cancelled. Початкові, кінцевий та історичний псевдостани не включено до цього підрахунку.

### 3.2. Стани та інваріанти

| Стан | Значення status | Інваріант / значення |
|---|---|---|
| Planned | WorkoutStatus.Planned | Створений запис ще не розпочато; startedAt і endedAt порожні |
| InProgress | WorkoutStatus.InProgress | Складений стан активного тренування |
| InProgress / AwaitingFirstSet | WorkoutStatus.InProgress | Ще немає жодного виконаного підходу |
| InProgress / RecordingSets | WorkoutStatus.InProgress | Є хоча б один записаний підхід; можна додавати наступні |
| Paused | WorkoutStatus.Paused | Запис підходів призупинено; історія пам’ятає активний підстан |
| Completed | WorkoutStatus.Completed | Тренування успішно завершено; endedAt визначено |
| Cancelled | WorkoutStatus.Cancelled | Тренування скасовано; endedAt визначено |

**Охоронні умови:**
- basedOn.validate() перевіряє коректність дня плану перед start(). Сам метод validate() оголошено у WorkoutDay.
- validSet — скорочення предиката над параметрами addSet(): repetitions > 0, weightKg ≥ 0, exercise належить вправам обраного basedOn. Це не новий атрибут або метод.
- sets->notEmpty() and validate() вимагає непорожньої колекції та коректного Workout. Стрілкова нотація notEmpty() є операцією над колекцією, а не неоголошеним методом Workout.

Усі умови читаються без зміни об’єкта. Хибна умова залишає стан і дані незмінними; користувач отримує відмову через прикладний шар.

**Позначення дій:** now — поточний час виконання, а newSet — WorkoutSet, створений тілом прийнятого addSet(). Запис sets = sets + newSet описує ефект існуючої операції, а не додатковий метод appendSet(). Присвоєння полів status, startedAt, endedAt також не вводять нових операцій класу.

### 3.3. Складений стан і осмислена історія

InProgress має два послідовні підстани. Після start() спочатку активний AwaitingFirstSet. Перший коректний addSet() переводить до RecordingSets; наступні підходи записуються внутрішнім переходом у RecordingSets.

WorkoutHistory оголошено **всередині InProgress** як неглибоку історію. pause() виходить із межі InProgress, тому працює з обох його підстанів. resume() входить до WorkoutHistory:

- Якщо пауза була до першого підходу, відновлюється AwaitingFirstSet.
- Якщо вже був записаний підхід, відновлюється RecordingSets.

Отже, історія має два різні досяжні результати й не є декоративною стрілкою, яка завжди веде до одного фіксованого стану. Неглибокої історії достатньо: у підстанах немає додаткового рівня вкладеності.

Запасний перехід WorkoutHistory → AwaitingFirstSet визначає поведінку за відсутності історії. У коректному життєвому циклі resume() досяжний лише з Paused, а потрапити до Paused можна тільки після InProgress, тому історія вже визначена.

Повернення через історію знову виконує entry InProgress і встановлює status = InProgress. startedAt задається **на переході start()**, тому resume() не перезаписує час початку й не очищує sets. При майбутньому збереженні/відновленні сесії історію потрібно відновити разом зі станом або вивести з наявності підходів; окреме поле класу цією роботою не додається.

### 3.4. Дії входу та внутрішній перехід

Дії entry синхронізують status зі станом. У Completed і Cancelled також задається endedAt. При скасуванні з Planned startedAt може залишитися порожнім; перевірка endedAt ≥ startedAt застосовується лише якщо обидва значення визначені.

Запис усередині RecordingSets:

`addSet(exercise, repetitions, weightKg) [validSet] / sets = sets + newSet`

є внутрішнім переходом. Він обробляє подію без виходу та повторного входу до RecordingSets або InProgress. Тому додавання наступного підходу не запускає повторну ініціалізацію та не змінює startedAt.

Звичайну петлю RecordingSets → RecordingSets не використано, оскільки вона означала б зовнішній перехід із діями exit/entry.

### 3.5. Таблиця станів і переходів

| № | З якого стану | Подія | Умова | До якого стану | Ефект / коментар |
|---|---|---|---|---|---|
| 1 | Початковий псевдостан | Автоматичний вхід | — | Planned | Ініціалізація status, startedAt, endedAt |
| 2 | Planned | start() | basedOn.validate() | InProgress / AwaitingFirstSet | startedAt = now; entry InProgress установлює статус |
| 3 | InProgress, початковий псевдостан | Автоматичний вхід | — | AwaitingFirstSet | Перший вхід до складеного стану |
| 4 | AwaitingFirstSet | addSet(exercise, repetitions, weightKg) | validSet | RecordingSets | Створюється один WorkoutSet і входить до sets |
| 5 | RecordingSets | addSet(exercise, repetitions, weightKg) | validSet | RecordingSets, внутрішній перехід | Додається підхід; entry/exit стану не виконуються |
| 6 | Будь-який підстан InProgress | pause() | — | Paused | Історія запам’ятовує підстан; sets і startedAt зберігаються |
| 7 | Paused | resume() | — | WorkoutHistory → останній підстан InProgress | Повторний entry InProgress установлює лише status |
| 8 | WorkoutHistory без попередньої історії | Автоматичний запасний перехід | — | AwaitingFirstSet | Захисний типовий вхід; у коректній послідовності resume() історія вже є |
| 9 | RecordingSets | complete() | sets->notEmpty() and validate() | Completed | Установлюються status і endedAt |
| 10 | Planned | cancel() | — | Cancelled | Скасування ще не розпочатого тренування |
| 11 | Будь-який підстан InProgress | cancel() | — | Cancelled | Дія для обох підстанів успадковується від межі InProgress |
| 12 | Paused | cancel() | — | Cancelled | Збережені підходи залишаються в скасованому записі |
| 13 | Completed | Автоматичне завершення | — | Кінцевий псевдостан | Машина станів завершена; дані не видаляються |
| 14 | Cancelled | Автоматичне завершення | — | Кінцевий псевдостан | Машина станів завершена; дані не видаляються |

Переходи з межі InProgress доступні обом підстанам. Перехід complete() навмисно виходить лише з RecordingSets. Для жодного прийнятого виклику немає двох одночасно придатних переходів.

### 3.6. Повна матриця подій життєвого циклу

| Поточний листовий стан | start() | pause() | resume() | addSet(...) | complete() | cancel() |
|---|---|---|---|---|---|---|
| Planned | AwaitingFirstSet, якщо план коректний | Відхилено | Відхилено | Відхилено | Відхилено | Cancelled |
| AwaitingFirstSet | Відхилено | Paused; H = AwaitingFirstSet | Відхилено | RecordingSets, якщо validSet | Відхилено | Cancelled |
| RecordingSets | Відхилено | Paused; H = RecordingSets | Відхилено | Внутрішній перехід, якщо validSet | Completed, якщо guard істинний | Cancelled |
| Paused | Відхилено | Відхилено | Підстан, збережений у H | Відхилено | Відхилено | Cancelled |
| Completed / фінал | Відхилено | Відхилено | Відхилено | Відхилено | Відхилено | Відхилено |
| Cancelled / фінал | Відхилено | Відхилено | Відхилено | Відхилено | Відхилено | Відхилено |

«Відхилено» означає свідому відмову без зміни об’єкта. Якщо перехід існує, але його guard хибний, дія теж відхиляється без модифікації даних. validate() та describe() є запитами класу й не додають переходів життєвого циклу; їх можна виконувати над збереженим записом після завершення машини.

### 3.7. Проходження A: пауза перед першим підходом

**Послідовність:** start() → pause() → resume() → addSet(benchPress, 8, 60.0) → complete().

Вихідні умови: день плану коректний, benchPress належить цьому дню, усі введені значення коректні.

| Крок | Подія | Стан після події | Підходів | Реакція |
|---|---|---|---:|---|
| 0 | — | Planned | 0 | Ініціалізація |
| 1 | start() | InProgress / AwaitingFirstSet | 0 | Прийнято |
| 2 | pause() | Paused | 0 | Прийнято |
| 3 | resume() | InProgress / AwaitingFirstSet | 0 | Прийнято |
| 4 | addSet(benchPress, 8, 60.0) | InProgress / RecordingSets | 1 | Прийнято |
| 5 | complete() | Completed | 1 | Прийнято |

Ключова перевірка: resume() повертає до AwaitingFirstSet, а не створює нове тренування. Перший addSet() викликає міжстановий перехід до RecordingSets.

### 3.8. Проходження B: пауза після підходу та відхилені події

**Послідовність:** start() → addSet(...) → pause() → addSet(...) → complete() → resume() → некоректний addSet(...) → коректний addSet(...) → complete().

| Крок | Подія | Стан після події | Підходів | Реакція |
|---|---|---|---:|---|
| 0 | — | Planned | 0 | Ініціалізація |
| 1 | start() | InProgress / AwaitingFirstSet | 0 | Прийнято |
| 2 | addSet(benchPress, 8, 60.0) | InProgress / RecordingSets | 1 | Прийнято |
| 3 | pause() | Paused | 1 | Прийнято |
| 4 | addSet(benchPress, 8, 60.0) | Paused | 1 | Відхилено без зміни даних |
| 5 | complete() | Paused | 1 | Відхилено без зміни даних |
| 6 | resume() | InProgress / RecordingSets | 1 | Прийнято |
| 7 | addSet(benchPress, 0, 60.0) | InProgress / RecordingSets | 1 | Відхилено без зміни даних |
| 8 | addSet(benchPress, 8, 60.0) | InProgress / RecordingSets | 2 | Прийнято |
| 9 | complete() | Completed | 2 | Прийнято |

На кроках 4 і 5 стан Paused забороняє додавання та завершення. На кроці 6 історія повертає до RecordingSets, а не до AwaitingFirstSet. На кроці 7 нульові повторення роблять validSet хибним, тому кількість підходів не змінюється. Крок 8 є внутрішнім переходом.

Додатково перевірено шлях скасування: Planned → start() → AwaitingFirstSet → pause() → Paused → cancel() → Cancelled → кінцевий псевдостан.

Для цих послідовностей виконано контрольну перевірку на компактній абстрактній моделі переходів: відновлення двох різних підстанів, відхилення addSet()/complete() під час паузи, відсутність додавання некоректного підходу та досягнення Cancelled. Це перевірка описаних правил, а не запуск UML-рушія чи реалізації застосунку.

### 3.9. Навмисно відсутні переходи

1. **Немає complete() з AwaitingFirstSet.** Порожнє тренування не може вважатися виконаним. Це обмеження закодовано відсутністю стрілки, а не лише умовою на загальному переході з InProgress.
2. **Немає addSet() і complete() з Paused.** Спочатку потрібно resume(). Інакше пауза втратила б значення, а запис результатів відбувався б у неактивному стані.
3. **Немає start(), resume(), addSet() або cancel() після Completed чи Cancelled.** Життєвий цикл завершений. Для іншого тренування створюється інший Workout; історичний запис не відкривається повторно.
4. **Немає start() з InProgress.** Повторний запуск не може перезаписати startedAt або обнулити вже виконані підходи.

Кінцевий псевдостан означає завершення цього життєвого циклу, а не видалення Workout або його WorkoutSet. ProgressSummary враховує Completed і не враховує Cancelled, як визначено у словнику.

### 3.10. Перевірка відповідності умові

| Вимога | Виконання |
|---|---|
| Клас із лабораторної №2 | Workout |
| Не менше шести станів | 6 листових, 7 з урахуванням складеного |
| Складений стан з двома послідовними підстанами | InProgress: AwaitingFirstSet → RecordingSets |
| Осмислена історія | WorkoutHistory всередині InProgress; pause()/resume() працюють до та після першого підходу |
| Явні охоронні умови | start(), addSet(), complete() |
| Дія входу | entry для п’яти статусних станів |
| Внутрішній перехід | RecordingSets : addSet(...) |
| Кінцевий псевдостан | Після Completed і Cancelled |
| Пояснені відсутні переходи | Пункт 3.9 |
| Таблиця переходів і дві послідовності | Пункти 3.5, 3.7, 3.8 |
| Події відповідають методам | Таблиця розділу 4 |
| Вихідний файл | lab05_workout_state.puml; код у звіті ідентичний |

Матеріали роботи містять Markdown-звіт і вихідний файл PlantUML відповідно до загальних вимог оформлення.

## 4. Узгодженість з попередніми лабами

### Події та сигнатури Workout

| Подія на діаграмі | Сигнатура з лабораторної №2 | Де застосовується |
|---|---|---|
| start() | +start() : void | Planned → InProgress |
| pause() | +pause() : void | InProgress → Paused |
| resume() | +resume() : void | Paused → WorkoutHistory |
| addSet(exercise, repetitions, weightKg) | +addSet(exercise : Exercise, repetitions : Int, weightKg : Decimal) : WorkoutSet | Перший та наступні підходи |
| complete() | +complete() : void | RecordingSets → Completed |
| cancel() | +cancel() : void | Будь-який незавершений статус → Cancelled |

Автоматичні переходи початку, історії та завершення не є викликами нових методів. basedOn.validate() відповідає операції WorkoutDay.validate(); validate() в умові завершення — операції Workout.validate().

| Елемент | Де вже є | Що уточнено |
|---|---|---|
| Статус Completed та коректні підходи | UC07 лабораторної №1 | Завершення заборонено до першого підходу |
| WorkoutStatus | Лабораторна №2 | Усі 5 значень збережено без перейменування |
| start/pause/resume/complete/cancel/addSet | Лабораторна №2 | Використано наявні сигнатури |
| TrackedEntry та WorkoutSet | Лабораторна №2 | Спільні атрибути й композиція не змінені |
| TrainingModule | Лабораторна №3 | Обслуговує сценарій запису тренування та відмови для недопустимих подій |
| Діяльність Meal | Лабораторна №4 | Моделює інший сценарій UC08; цю діяльність змінювати не потрібно |
| glossary.md | Загальний словник | Додано підстани, історію, guards і політику відхилення |

Нова деталізація не вимагає змін lab02_classes.puml: доменні статуси, поля й операції не змінилися. AwaitingFirstSet і RecordingSets є фазами всередині InProgress, а не новими значеннями WorkoutStatus або класами.

## 5. Використання ШІ

ChatGPT використано для чернетки діаграми й таблиць переходів. Перевірено історію підстанів, відновлення після паузи та умови завершення Workout.

## 6. Висновки

Створено машину станів Workout з п’ятьма статусними станами та двома підстанами InProgress. Неглибока історія відновлює очікування першого підходу або запис підходів залежно від моменту паузи.

Контрольні послідовності показали однозначне відхилення подій під час паузи й некоректного addSet(). Час початку не скидається при resume(), а кінцеві стани не допускають повторного відкриття запису.

Структура діаграми кодує заборону завершення порожнього тренування. Події відповідають методам класу з лабораторної №2; оновлений словник фіксує назви підстанів і правила відновлення для наступних робіт.

## 7. Джерела

1. Умова лабораторної роботи №5, надана викладачем.
2. Загальні рекомендації до лабораторних МАПЗ, надані викладачем.
3. [Специфікація UC07](../lab01/lab01_report.md).
4. [Модель класів](../lab02/lab02_classes.puml).
5. [PlantUML: State Diagram](https://plantuml.com/state-diagram).
