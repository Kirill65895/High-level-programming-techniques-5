#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DB_PATH="${1:-${ACCESS_DB_PATH:-$PROJECT_ROOT/data/access.db}}"

mkdir -p "$(dirname "$DB_PATH")"

if command -v sqlite3 >/dev/null 2>&1; then
    sqlite3 "$DB_PATH" < "$SCRIPT_DIR/init.sql"
    sqlite3 "$DB_PATH" < "$SCRIPT_DIR/fill.sql"
    exit 0
fi

SQLITE_JAR="$(ls "$PROJECT_ROOT"/lib/sqlite-jdbc-*.jar 2>/dev/null | head -n 1 || true)"
if [ -z "$SQLITE_JAR" ]; then
    echo "Ошибка: не найдена утилита sqlite3 и отсутствует драйвер sqlite-jdbc в lib/. Сначала запустите ./build.sh." >&2
    exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/DbInitRunner.kt" <<'EOF'
import java.io.File
import java.sql.DriverManager

fun executeSqlFile(dbUrl: String, sqlFile: File) {
    val rawSql = sqlFile.readText(Charsets.UTF_8)
    val cleaned = rawSql.lineSequence()
        .map { line -> line.substringBefore("--") }
        .joinToString("\n")

    val statements = cleaned.split(';')
        .map { it.trim() }
        .filter { it.isNotEmpty() }

    DriverManager.getConnection(dbUrl).use { conn ->
        conn.createStatement().use { stmt ->
            for (sql in statements) {
                stmt.execute(sql)
            }
        }
    }
}

fun main(args: Array<String>) {
    require(args.size == 3) { "Usage: DbInitRunner <dbFilePath> <initSqlPath> <fillSqlPath>" }
    val dbFile = File(args[0]).absoluteFile
    val dbUrl = "jdbc:sqlite:${dbFile.absolutePath}"
    executeSqlFile(dbUrl, File(args[1]))
    executeSqlFile(dbUrl, File(args[2]))
}
EOF

to_native_path() {
    if [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* || "${MSYSTEM:-}" == MINGW* ]]; then
        cygpath -w "$1"
    else
        printf '%s' "$1"
    fi
}

RUNNER_JAR="$TMP_DIR/runner.jar"
RUNNER_KT_WIN="$(to_native_path "$TMP_DIR/DbInitRunner.kt")"
RUNNER_JAR_WIN="$(to_native_path "$RUNNER_JAR")"
SQLITE_JAR_WIN="$(to_native_path "$SQLITE_JAR")"
DB_WIN="$(to_native_path "$DB_PATH")"
INIT_SQL_WIN="$(to_native_path "$SCRIPT_DIR/init.sql")"
FILL_SQL_WIN="$(to_native_path "$SCRIPT_DIR/fill.sql")"

if [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* || "${MSYSTEM:-}" == MINGW* ]]; then
    CP_SEP=";"
else
    CP_SEP=":"
fi

kotlinc "$RUNNER_KT_WIN" -cp "$SQLITE_JAR_WIN" -include-runtime -d "$RUNNER_JAR_WIN"
java -cp "${RUNNER_JAR_WIN}${CP_SEP}${SQLITE_JAR_WIN}" DbInitRunnerKt "$DB_WIN" "$INIT_SQL_WIN" "$FILL_SQL_WIN"