workspace "Cube Lookahead" "Архітектурна модель C4 аналітичної ІС комп'ютерного зору для трекінгу моторики рук спідкуберів та аналізу мікро-сплітів" {

  !impliedRelationships false

  model {
    // Особи - основні актори з ЛР № 6 (походження: ST-01, ST-03, ST-04, ST-07 із ЛР № 1)
    athlete = person "Спортсмен" "Проводить тренувальні збірки, аналізує мікро-спліти та експортує розмічені slow-mo відео"
    coach = person "Тренер" "Переглядає аналітику й реплеї прив'язаних учнів, залишає коментарі на таймлайні"
    admin = person "Адміністратор" "Керує глобальними довідниками екіпірування, патернів CFOP та правил WCA"
    researcher = person "Дослідник" "Завантажує знеособлені датасети часових рядів для ML-аналізу"

    // Зовнішні системи - другорядні актори з ЛР № 6 (ES-01, ES-02, ES-03 із ЛР № 1)
    wcaOAuth = softwareSystem "WCA OAuth" "Зовнішня служба ідентифікації та авторизації спортсменів за офіційним WCA ID (ES-02)" "External"
    wcaApi = softwareSystem "WCA Public API" "Зовнішній сервіс генерації офіційних турнірних алгоритмів перемішування (ES-01)" "External"
    hwTimer = softwareSystem "Апаратний таймер" "Сенсорний таймер Stackmat або клавіатура для фізичного тригера старту й зупинки збірки (ES-03)" "External"

    // Розроблювана інформаційна система
    cl = softwareSystem "Cube Lookahead" "Аналітична інформаційна система комп'ютерного зору для трекінгу моторики рук спідкуберів та аналізу мікро-сплітів" {
      web = container "Веб-застосунок (SPA + CV-модуль)" "UI для 4 ролей, 3D-трекінг 3 камер 60 FPS, slow-mo рендеринг, таймаут 5 хв і офлайн-кеш" "TypeScript, React, WebRTC, MediaPipe WASM, IndexedDB" "Browser"

      api = container "Cube Lookahead API" "Реалізує бізнес-логіку UC-01–UC-09, аналіз CFOP і валідацію WCA, агрегації Ao5–Ao1000, авторизацію й контроль ролей" "Python, FastAPI (модульний моноліт)" {
        group "Шар представлення" {
          authFilter = component "Фільтр автентифікації та ролей" "Перевіряє JWT/OAuth-токени та права доступу ролей (UC-01, Користувач.маєРоль())" "FastAPI dependency, PyJWT"
          solveCtl = component "Контролер тренувальних збірок" "Приймає запити підготовки сесії, отримання скрамбла й фіксації спроб (UC-02)" "FastAPI router"
          analyticsCtl = component "Контролер аналітики й реплеїв" "Надає історію збірок, звіти впливу екіпірування, коментарі тренера та реплеї (UC-04–UC-07)" "FastAPI router"
          dictCtl = component "Контролер довідників" "Приймає запити адміністрування довідників екіпірування, CFOP і правил WCA (UC-09)" "FastAPI router"
          exportCtl = component "Контролер експорту даних" "Приймає запити на вивантаження знеособлених датасетів для дослідників (UC-08)" "FastAPI router"
        }

        group "Шар застосунку й домену" {
          solveMgr = component "Керування збіркою" "Координує підготовку сесії, запит скрамбла, запуск аналізу та збереження спроб (КеруванняЗбіркою, UC-02)" "Python-модуль"
          analysisSvc = component "Сервіс аналізу збірки" "Виконує класифікацію через незалежні плагін-модулі фаз Cross/F2L/OLL/PLL, пошук пауз look-ahead і валідацію WCA (СервісАналізуЗбірки, UC-03, QR-07)" "Python-модуль"
          analyticsSvc = component "Сервіс аналітики й коментарів" "Формує розкадровки, агрегації Ao5–Ao1000, коментарі та ініціює асинхронні звіти й експорт (UC-04–UC-08)" "Python-модуль"
          dictMgr = component "Керування довідниками" "Перевіряє права адміністратора, валідує та оновлює записи довідників (КеруванняДовідниками, UC-09)" "Python-модуль"
        }

        group "Шар інфраструктури" {
          mysqlRepos = component "Репозиторії MySQL" "Реалізують ІРепозиторійСесій, ІРепозиторійПравилWCA, репозиторії Equipment, CFOP_Pattern, User, коментарів (Timeline_Comment) та згод (User_Consent) (патерн Repository)" "SQLAlchemy"
          wcaAdapter = component "Адаптер WCA API" "Реалізує ІГенераторСкрамблів (АдаптерWcaApi) та інтеграцію з WCA OAuth JWKS/refresh (патерн Adapter)" "Python, httpx"
          videoAdapter = component "Адаптер сховища відео" "Завантажує та читає Opt-In MP4-реплеї з об'єктного сховища D8 (патерн Adapter)" "Python, boto3"
          queueAdapter = component "Адаптер черги задач" "Публікує асинхронні події генерації звітів та експорту датасетів у брокер (патерн Adapter)" "Python, redis-py"
        }
      }

      db = container "База даних cube_lookahead" "8 таблиць ЛР № 4 + розширення ЛР № 8: Timeline_Comment (FR-15) та User_Consent (CON-02–CON-04)" "MySQL 8" "Database"
      videoStorage = container "Сховище відеореплеїв" "Зберігає Opt-In MP4-відеореплеї розмічених збірок (файловий архів D8 із ЛР № 3)" "MinIO (S3-сумісне)" "Storage"
      queue = container "Черга фонових задач" "Буферизує події побудови кореляційних звітів, пакетних перерахунків та експорту датасетів" "Redis Streams" "Queue"
      worker = container "Фоновий обробник звітів та експорту" "Асинхронно формує CSV/JSON датасети для дослідників (UC-08) і кореляційні звіти екіпірування (UC-05)" "Python (фоновий процес)"
    }

    // Рівень 1 - системний контекст (без технологій і протоколів)
    athlete -> cl "Проводить тренувальні збірки, аналізує мікро-спліти та експортує відео"
    coach -> cl "Переглядає аналітику учнів і залишає коментарі на таймлайні"
    admin -> cl "Оновлює глобальні довідники екіпірування, патернів CFOP та правил WCA"
    researcher -> cl "Завантажує знеособлені датасети часових рядів для досліджень"
    cl -> wcaOAuth "Автентифікує спортсменів та імпортує офіційний WCA ID"
    cl -> wcaApi "Отримує офіційні турнірні алгоритми перемішування (скрамбли)"
    hwTimer -> cl "Подає апаратний тригер старту й зупинки запису збірки"

    // Рівень 2 - контейнери (із зазначенням призначення і протоколу)
    athlete -> web "Проводить тренування, переглядає slow-mo реплеї та звіти" "HTTPS"
    coach -> web "Переглядає статистику учнів і додає маркери на таймлайні" "HTTPS"
    admin -> web "Керує довідниками головоломок, патернів і правил WCA" "HTTPS"
    researcher -> web "Запитує та завантажує знеособлені вибірки даних" "HTTPS"
    hwTimer -> web "Передає сигнали старту та зупинки збірки" "WebHID/USB, Keyboard API"
    web -> wcaOAuth "Перенаправляє користувача на вхід через WCA ID" "OIDC/HTTPS"
    web -> api "Передає оцифровані 3D-координати, параметри сесій та отримує аналітику" "JSON/HTTPS"
    api -> wcaOAuth "Перевіряє підпис токенів та виконує оновлення токенів" "OIDC/HTTPS (JWKS)"
    api -> wcaApi "Запитує офіційні скрамбли перед початком збірки" "JSON/HTTPS"
    api -> db "Читає довідники, записує сесії, спроби, мікро-спліти й метадані" "SQL/TLS 1.2+"
    api -> videoStorage "Асинхронно архівує та видає Opt-In MP4-відеореплеї" "S3/HTTPS" "Async"
    api -> queue "Публікує події генерації звітів та експорту датасетів" "Redis/TLS" "Async"
    worker -> queue "Зчитує фонові задачі обробки звітів і датасетів" "Redis/TLS" "Async"
    worker -> db "Читає часові ряди й довідники для агрегації звітів та експорту" "SQL/TLS 1.2+"

    // Рівень 3 - компоненти контейнера Cube Lookahead API
    web -> authFilter "Надсилає API-запити з токеном доступу" "JSON/HTTPS"
    authFilter -> solveCtl "Передає авторизований запит тренувальної збірки"
    authFilter -> analyticsCtl "Передає авторизований запит аналітики й реплеїв"
    authFilter -> dictCtl "Передає авторизований запит керування довідниками"
    authFilter -> exportCtl "Передає авторизований запит експорту датасетів"
    authFilter -> wcaAdapter "Запитує відкриті ключі JWKS та оновлення OAuth-токенів"

    solveCtl -> solveMgr "Делегує підготовку сесії та фіксацію спроби"
    analyticsCtl -> analyticsSvc "Делегує перегляд аналітики, коментарі, звіти й експорт реплею"
    dictCtl -> dictMgr "Делегує валідацію та оновлення записів довідників"
    exportCtl -> analyticsSvc "Делегує постановку задачі формування CSV/JSON датасету"

    solveMgr -> analysisSvc "Передає оцифровану спробу для класифікації CFOP та валідації WCA"
    solveMgr -> mysqlRepos "Читає та зберігає агрегат сесії й спроби"
    solveMgr -> wcaAdapter "Запитує офіційний скрамбл для обраної головоломки"
    solveMgr -> videoAdapter "Передає MP4-реплей на фонову архівацію за Opt-In згодою" "" "Async"

    analysisSvc -> mysqlRepos "Читає активні правила WCA та еталонні патерни CFOP"
    analyticsSvc -> mysqlRepos "Читає сесії, мікро-спліти та зберігає коментарі тренера"
    analyticsSvc -> videoAdapter "Читає метадані та формує посилання на MP4-реплеї"
    analyticsSvc -> queueAdapter "Передає подію формування звіту або експорту" "" "Async"
    dictMgr -> mysqlRepos "Перевіряє унікальність та оновлює записи довідників"

    mysqlRepos -> db "Виконує транзакційні SQL-запити до 10 таблиць БД" "SQL/TLS 1.2+"
    wcaAdapter -> wcaApi "Отримує офіційні скрамбли головоломок" "JSON/HTTPS"
    wcaAdapter -> wcaOAuth "Отримує ключі JWKS та оновлює OAuth-токени" "OIDC/HTTPS (JWKS)"
    videoAdapter -> videoStorage "Асинхронно архівує та читає MP4-відеореплеї" "S3/HTTPS" "Async"
    queueAdapter -> queue "Публікує події у потік фонових задач" "Redis/TLS" "Async"

    // Розгортання (середовище Production)
    prod = deploymentEnvironment "Production" {
      deploymentNode "Пристрій користувача" "" "ПК/ноутбук, 3 USB-камери 60 FPS, Stackmat, браузер WebGL/WASM" {
        webInst = containerInstance web
      }

      deploymentNode "Хмарний кластер / VPS" "" "Виділена приватна мережа" {
        deploymentNode "Сервер застосунків" "" "Ubuntu Server 24.04 LTS, Docker Engine" {
          proxy = infrastructureNode "Зворотний проксі" "Термінація TLS 1.2+ (QR-04), роздача статики SPA, маршрутизація /api" "nginx"
          apiInst = containerInstance api
          queueInst = containerInstance queue
          workerInst = containerInstance worker
        }

        deploymentNode "Сервер даних" "" "Ubuntu Server 24.04 LTS" {
          deploymentNode "СКБД" "" "MySQL 8 Community Server" {
            dbInst = containerInstance db
          }

          deploymentNode "Об'єктне сховище" "" "MinIO Server" {
            videoStorageInst = containerInstance videoStorage
          }
        }
      }
    }

    webInst -> proxy "Завантажує SPA та надсилає API-запити" "HTTPS (TLS 1.2+), порт 443"
    proxy -> apiInst "Проксує запити до бекенду" "HTTPS (TLS 1.2+), порт 8443"
  }

  views {
    systemContext cl "Context" "Діаграма системного контексту системи Cube Lookahead" {
      include *
      //autoLayout lr
    }

    container cl "Containers" "Діаграма контейнерів системи Cube Lookahead" {
      include *
      //autoLayout tb
    }

    component api "Components" "Діаграма компонентів контейнера Cube Lookahead API" {
      include *
      exclude relationship==web->wcaOAuth
      //autoLayout tb
    }

    dynamic cl "UC02" "Динамічна діаграма UC-02 «Провести тренувальну збірку»" {
      athlete -> web "Обирає екіпірування та ініціює підготовку сесії (FR-07)"
      web -> api "Передає параметри сесії та запитує скрамбл"
      api -> wcaApi "Отримує офіційний алгоритм перемішування (FR-02)"
      hwTimer -> web "Подає тригер старту й зупинки збірки (FR-17; локальний трекінг 60 FPS)"
      web -> api "Передає зафіксований час, інспекцію та 3D-координати спроби"
      api -> db "Читає активні правила WCA та патерни CFOP для аналізу (UC-03)"
      api -> db "Завантажує агрегат активної сесії"
      api -> db "Зберігає спробу, мікро-спліти та оновлені агрегації Ao5/Ao12 (FR-08)"
      api -> videoStorage "Асинхронно архівує MP4-реплей у фоні після перевірки Opt-In згоди (CON-02)"
      //autoLayout lr
    }

    deployment cl prod "Deployment" "Діаграма розгортання системи Cube Lookahead, середовище Production" {
      include *
      exclude relationship==webInst->apiInst
      //autoLayout lr
    }

    styles {
      element "Element" {
        color #ffffff
      }
      element "Person" {
        shape Person
        background #08427b
      }
      element "Software System" {
        background #438dd5
      }
      element "External" {
        background #8b8b8b
      }
      element "Container" {
        background #438dd5
      }
      element "Browser" {
        shape WebBrowser
      }
      element "Database" {
        shape Cylinder
      }
      element "Storage" {
        shape Folder
        background #2e6da4
        color #ffffff
      }
      element "Queue" {
        shape Pipe
      }
      element "Component" {
        background #b7d6f4
        color #000000
      }
      element "Infrastructure Node" {
        background #e5e5e5
        color #000000
      }
      element "Deployment Node" {
        background #f8f8f8
        color #000000
        stroke #666666
      }
      relationship "Relationship" {
        style dashed
      }
      relationship "Async" {
        style dotted
      }
    }
  }

}
