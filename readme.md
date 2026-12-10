# Лабораторная работа №6 — хранение данных в БД через JDBC

## Авторы
- Курашов Кирилл

## Структура проекта
- `doc/lab6/sql-plan.md` — план реализации, описание сущностей, ER-диаграмма (Mermaid), техническое описание и изменения кода.
- `scripts/init.sql` — DDL-скрипт создания таблиц и индексов.
- `scripts/fill.sql` — DML-скрипт начального наполнения БД данными из ЛР №2.
- `scripts/init-db.sh` — скрипт инициализации локальной базы данных (`data/access.db`).
- `src/` — исходный код на Kotlin с разделением на `domain`, `repository`, `infrastructure/jdbc`, `application` и точку входа `Main.kt`.
- `lib/` — вручную подключаемые JAR-библиотеки (`kotlinx-cli`, `sqlite-jdbc`).
- `build.sh`, `run.sh`, `test.sh` — сборка без систем сборки, запуск и проверка кодов возврата.

## Подготовка и запуск
```bash
./build.sh
./scripts/init-db.sh
./run.sh --login alice --password qwerty --action read --resource A.B.C --volume 10
echo $?
```

## Тестирование
```bash
./test.sh
```
