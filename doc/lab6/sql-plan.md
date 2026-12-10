# План реализации хранения данных в БД (Лабораторная работа №6)

## 1. Сущности, атрибуты и связи

В системе выделены три основные сущности, хранящиеся в локальной реляционной базе данных SQLite:

- **`users` (Пользователи)**
  - `id` (`INTEGER PRIMARY KEY AUTOINCREMENT`) — уникальный идентификатор пользователя;
  - `username` (`TEXT NOT NULL UNIQUE`) — логин пользователя (`alice`, `bob`);
  - `salt` (`TEXT NOT NULL`) — криптографическая соль для вычисления хеша пароля;
  - `password_hash` (`TEXT NOT NULL`) — шестнадцатеричная строка `SHA-256(salt + password)`.

- **`resources` (Ресурсы)**
  - `id` (`INTEGER PRIMARY KEY AUTOINCREMENT`) — уникальный идентификатор ресурса;
  - `path` (`TEXT NOT NULL UNIQUE`) — полный иерархический путь ресурса (`A`, `A.B`, `A.B.C`, `A.D`, `X`, `X.Y`);
  - `max_volume` (`INTEGER NOT NULL CHECK (max_volume >= 0)`) — максимальный разрешённый объём для ресурса.

- **`permissions` (Права доступа)**
  - `id` (`INTEGER PRIMARY KEY AUTOINCREMENT`) — уникальный идентификатор записи права;
  - `user_id` (`INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE`) — внешний ключ на `users.id`;
  - `resource_id` (`INTEGER NOT NULL REFERENCES resources(id) ON DELETE CASCADE`) — внешний ключ на `resources.id`;
  - `action` (`TEXT NOT NULL CHECK (action IN ('read', 'write', 'execute'))`) — разрешённое действие;
  - уникальное ограничение `UNIQUE (user_id, resource_id, action)` предотвращает дублирование одинаковых прав.

**Связи между сущностями:**
- Связь **один-ко-многим** (`1:N`) между `users` и `permissions`: один пользователь может иметь набор назначенных прав на различные ресурсы.
- Связь **один-ко-многим** (`1:N`) между `resources` и `permissions`: к одному ресурсу могут относиться права разных пользователей и действий.
- Фактически `permissions` реализует ассоциативную связь между `users` и `resources` с атрибутом `action`. Правила доступа наследуются потомками по префиксу пути (например, право на `A` распространяется на `A.B` и `A.B.C`).

## 2. ER-диаграмма (Mermaid)

```mermaid
erDiagram
    USERS {
        INTEGER id PK
        TEXT username UK
        TEXT salt
        TEXT password_hash
    }
    RESOURCES {
        INTEGER id PK
        TEXT path UK
        INTEGER max_volume
    }
    PERMISSIONS {
        INTEGER id PK
        INTEGER user_id FK
        INTEGER resource_id FK
        TEXT action
    }
    USERS ||--o{ PERMISSIONS : "grants"
    RESOURCES ||--o{ PERMISSIONS : "applies_to"
```

## 3. Техническая сторона: драйверы и механизм заполнения БД

- **СУБД и JDBC-драйвер:** используется встроенная файловая база данных **SQLite** и драйвер **SQLite JDBC** (`org.xerial:sqlite-jdbc`), подключаемый вручную в каталоге `lib/`. Файл базы данных хранится локально (по умолчанию `data/access.db`, путь можно переопределить переменной окружения `ACCESS_DB_PATH`).
- **Подключение через стандартный JDBC:** подключение выполняется вручную в коде через `java.sql.DriverManager.getConnection("jdbc:sqlite:" + dbPath)` с использованием `java.sql.Connection`, `java.sql.PreparedStatement`, `java.sql.ResultSet` и `java.sql.SQLException`. Все ресурсы корректно закрываются через `use` (аналог `try-with-resources`).
- **Инициализация и наполнение базы:**
  - `scripts/init.sql` — DDL-скрипт создания таблиц `users`, `resources`, `permissions`, внешних ключей и индексов с использованием `IF NOT EXISTS`.
  - `scripts/fill.sql` — DML-скрипт заполнения начальными данными из ЛР №2 (`INSERT OR IGNORE INTO ...`), обеспечивающий идемпотентность при повторном запуске.
  - `scripts/init-db.sh` — shell-скрипт для создания каталога базы и последовательного применения `init.sql` и `fill.sql` (через `sqlite3` CLI либо через `java -cp ... sqlite.Shell` из драйвера SQLite JDBC в качестве резервного варианта).

## 4. Изменения в программном коде

- **`src/domain/` (`Models.kt`, `AccessValidator.kt`):**
  - Вынесены коды возврата `0..10` (`Code`), тип действия `Action`, модель `UserRecord`, а также исключения `DbConnectionException` (код `9`) и `SqlExecutionException` (код `10`).
  - В `AccessValidator` вынесены проверка регулярного выражения пути ресурса, парсинг неотрицательного объёма, вычисление `SHA-256(salt + password)` с константным сравнением (`MessageDigest.isEqual`) и построение цепочки предков пути (`ancestorPaths`).
- **`src/repository/AccessRepositories.kt`:**
  - Определены интерфейсы `UserRepository`, `ResourceRepository` и `PermissionRepository`, изолирующие домен и сценарии от деталей SQL и JDBC.
- **`src/infrastructure/jdbc/` (`DbConnectionProvider.kt`, `JdbcAccessRepositories.kt`):**
  - `DbConnectionProvider` открывает `java.sql.Connection` и при сбое открытия соединения выбрасывает `DbConnectionException` (код возврата `9`).
  - Реализации репозиториев используют параметризованные `PreparedStatement` и при `SQLException` при выполнении запросов выбрасывают `SqlExecutionException` (код возврата `10`).
- **`src/application/CheckAccessUseCase.kt`:**
  - Реализует сценарий проверки доступа с сохранением исходного порядка проверок и «тихого» режима работы.
- **`src/Main.kt`:**
  - Обрабатывает аргументы командной строки через `kotlinx-cli`, выводит текст только при запросе справки (`-h`/`--help`) или некорректном вызове, не пишет лишний вывод при ошибках и возвращает итоговый код статуса (`exitProcess`).
