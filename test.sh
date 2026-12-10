#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

[ -f app.jar ] || ./build.sh
./scripts/init-db.sh

passed=0
total=0

check() {
    local name="$1" expected="$2"
    shift 2
    set +e
    output="$(java -jar app.jar "$@" 2>&1)"
    local code=$?
    set -e
    total=$((total + 1))
    if [ "$code" -eq "$expected" ]; then
        if [ "$expected" -ne 1 ] && [ -n "$output" ]; then
            echo "FAIL [$name] ожидался тихий вывод, получен: $output"
            return
        fi
        echo "OK   [$name] ожидался $expected, получен $code"
        passed=$((passed + 1))
    else
        echo "FAIL [$name] ожидался $expected, получен $code"
    fi
}

check "успех"                            0 --login alice --password qwerty --action read    --resource A.B.C --volume 10
check "справка (--help)"                 1 --help
check "неверный пароль"                  2 --login alice --password wrong  --action read    --resource A.B.C --volume 10
check "неверный логин"                   3 --login nobody --password qwerty --action read   --resource A.B.C --volume 10
check "неизвестное действие"             4 --login alice --password qwerty --action delete  --resource A.B.C --volume 10
check "нет доступа"                      5 --login bob   --password 12345  --action read    --resource A.B   --volume 10
check "несуществующий ресурс"            6 --login alice --password qwerty --action read    --resource A.Z   --volume 10
check "некорректный формат"              7 --login alice --password qwerty --action read    --resource A.B.C --volume abc
check "превышение объема"                8 --login alice --password qwerty --action read    --resource A.B.C --volume 21
check "неверный запуск (без аргументов)" 1

# Проверка кода 9: несуществующий каталог БД
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

set +e
ACCESS_DB_PATH="$tmp_dir/missing_subdir/test.db" java -jar app.jar --login alice --password qwerty --action read --resource A.B.C --volume 10 >/dev/null 2>&1
code_conn=$?
set -e
total=$((total + 1))
if [ "$code_conn" -eq 9 ]; then
    echo "OK   [ошибка подключения к БД] ожидался 9, получен $code_conn"
    passed=$((passed + 1))
else
    echo "FAIL [ошибка подключения к БД] ожидался 9, получен $code_conn"
fi

# Проверка кода 10: пустая БД без таблиц
empty_db="$tmp_dir/empty.db"
: > "$empty_db"
set +e
ACCESS_DB_PATH="$empty_db" java -jar app.jar --login alice --password qwerty --action read --resource A.B.C --volume 10 >/dev/null 2>&1
code_sql=$?
set -e
total=$((total + 1))
if [ "$code_sql" -eq 10 ]; then
    echo "OK   [ошибка SQL-запроса] ожидался 10, получен $code_sql"
    passed=$((passed + 1))
else
    echo "FAIL [ошибка SQL-запроса] ожидался 10, получен $code_sql"
fi

echo "Итого: $passed/$total"
[ "$passed" -eq "$total" ]
