# Cube Lookahead — Архітектурна модель C4 (ЛР № 8)

Репозиторій містить архітектурну модель інформаційної системи **«Cube Lookahead»** (аналітична ІС комп'ютерного зору для трекінгу моторики рук спідкуберів та аналізу мікро-сплітів), розроблену мовою **Structurizr DSL** у межах лабораторної роботи № 8 з дисципліни «Проєктування інформаційних систем» (НУ «Львівська політехніка», кафедра АСУ).

## Архітектурний огляд

- **Стиль системи (ADR-01):** клієнт-сервер із «товстим» клієнтом (Edge Computing / Client-side CV на базі MediaPipe WASM і WebRTC при ≥60 FPS за `CON-01`, `QR-01`) + модульний моноліт на сервері (`Cube Lookahead API`, Python/FastAPI) + асинхронна черга фонових задач (`Redis Streams`) та обробник звітів/експорту (`QR-08`, `FR-12`, `FR-14`).
- **Внутрішня організація API (ADR-02):** багатошарова архітектура + Порти й адаптери (Clean Architecture) із трьома шарами (`Шар представлення`, `Шар застосунку й домену`, `Шар інфраструктури`), що безпосередньо продовжує шаблон `BCE` та патерни `Repository` і `Adapter` з ЛР № 7.
- **Дані та приватність (ADR-03, ADR-04):** реляційна БД `MySQL 8` (8 таблиць 3НФ із ЛР № 4), об'єктне сховище `MinIO` (файловий архів `D8` для Opt-In MP4-реплеїв за `CON-02`), браузерний кеш `IndexedDB` для офлайн-синхронізації (`QR-03`).

## Структура проєкту

```text
lab8-c4-cube-lookahead/
├── workspace.dsl                                   # Єдине джерело істини для 5 подань C4
├── README.md                                       # Опис проєкту та команди Docker
├── .gitignore
├── docs/
│   ├── adr/
│   │   ├── ADR-01-architectural-style.md
│   │   ├── ADR-02-api-internal-architecture.md
│   │   ├── ADR-03-async-queue-and-worker.md
│   │   └── ADR-04-split-storage-mysql-minio-indexeddb.md
│   ├── report_lab8.md                              # Звіт за шаблоном Додатка А
│   └── report_lab8.docx                            # Звіт у форматі Word (.docx)
└── diagrams/
    ├── export.ps1                                  # Скрипт валідації та експорту через Docker
    ├── png/                                        # Експортовані PNG-діаграми з легендами
    ├── plantuml/                                   # Експорт C4-PlantUML (.puml)
    ├── mermaid/                                    # Експорт Mermaid (.mmd)
    └── json/                                       # Експорт Structurizr JSON
```

## Подання (Views) у `workspace.dsl`

1. `Context` — діаграма системного контексту (4 особи, система `Cube Lookahead`, 3 зовнішні системи `ES-01`–`ES-03`).
2. `Containers` — діаграма контейнерів (6 контейнерів, технології та протоколи).
3. `Components` — діаграма компонентів контейнера `Cube Lookahead API` (13 компонентів у 3 шарах).
4. `UC02` — динамічна діаграма прецеденту `UC-02 «Провести тренувальну збірку»` (9 кроків).
5. `Deployment` — діаграма розгортання для середовища `Production` (пристрій користувача та VPS з `nginx`, `Docker Engine`, `MySQL 8`, `MinIO`).

## Команди Docker (`Structurizr 2026.10.26`)

Усі команди виконуються з кореня папки `lab8-c4-cube-lookahead/` (у PowerShell) або через готовий скрипт [`diagrams/export.ps1`](diagrams/export.ps1):

### 1. Валідація `workspace.dsl`

```powershell
docker run --rm -v "${PWD}:/usr/local/structurizr" structurizr/structurizr validate -workspace /usr/local/structurizr/workspace.dsl
```

### 2. Запуск локального сервера перегляду (`local`)

```powershell
docker run -it --rm -p 8080:8080 -v "${PWD}:/usr/local/structurizr" structurizr/structurizr local
```

Після запуску інтерфейс доступний за адресою: `http://localhost:8080` (перегляд діаграм: `http://localhost:8080/workspace/1/diagrams`).

### 3. Експорт діаграм (`export`)

```powershell
# Автоматичний запуск валідації та всіх експортів
.\diagrams\export.ps1
```

Або окремими командами:

```powershell
# C4-PlantUML
docker run --rm -v "${PWD}:/usr/local/structurizr" structurizr/structurizr export -workspace /usr/local/structurizr/workspace.dsl -format plantuml/c4plantuml -output /usr/local/structurizr/diagrams/plantuml

# Mermaid
docker run --rm -v "${PWD}:/usr/local/structurizr" structurizr/structurizr export -workspace /usr/local/structurizr/workspace.dsl -format mermaid -output /usr/local/structurizr/diagrams/mermaid

# Structurizr JSON
docker run --rm -v "${PWD}:/usr/local/structurizr" structurizr/structurizr export -workspace /usr/local/structurizr/workspace.dsl -format json -output /usr/local/structurizr/diagrams/json
```

У каталозі [`diagrams/png/`](diagrams/png/) збережено експортовані з `Structurizr local` PNG-зображення всіх 5 діаграм (`Context.png`, `Containers.png`, `Components.png`, `UC02.png`, `Deployment.png`) разом із файлами умовних позначень (`*-key.png`).
