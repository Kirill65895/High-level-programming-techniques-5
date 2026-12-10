#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

CLI_VERSION="0.3.6"
CLI_JAR="lib/kotlinx-cli-jvm-${CLI_VERSION}.jar"
CLI_URL="https://repo1.maven.org/maven2/org/jetbrains/kotlinx/kotlinx-cli-jvm/${CLI_VERSION}/kotlinx-cli-jvm-${CLI_VERSION}.jar"

SQLITE_VERSION="3.47.1.0"
SQLITE_JAR="lib/sqlite-jdbc-${SQLITE_VERSION}.jar"
SQLITE_URL="https://repo1.maven.org/maven2/org/xerial/sqlite-jdbc/${SQLITE_VERSION}/sqlite-jdbc-${SQLITE_VERSION}.jar"

mkdir -p lib
if [ ! -f "$CLI_JAR" ]; then
    echo "Скачиваю kotlinx-cli..."
    curl -fL -o "$CLI_JAR" "$CLI_URL"
fi

if [ ! -f "$SQLITE_JAR" ]; then
    echo "Скачиваю sqlite-jdbc..."
    curl -fL -o "$SQLITE_JAR" "$SQLITE_URL"
fi

rm -rf build app.jar
mkdir -p build/deps

SRC_FILES=()
while IFS= read -r -d '' file; do
    if [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* || "${MSYSTEM:-}" == MINGW* ]]; then
        SRC_FILES+=("$(cygpath -w "$file")")
    else
        SRC_FILES+=("$file")
    fi
done < <(find src -name '*.kt' -print0 | sort -z)

if [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* || "${MSYSTEM:-}" == MINGW* ]]; then
    CP_SEP=";"
    CLI_CP="$(cygpath -w "$CLI_JAR")"
    SQLITE_CP="$(cygpath -w "$SQLITE_JAR")"
    OUT_JAR="$(cygpath -w "app.jar")"
else
    CP_SEP=":"
    CLI_CP="$CLI_JAR"
    SQLITE_CP="$SQLITE_JAR"
    OUT_JAR="app.jar"
fi

kotlinc "${SRC_FILES[@]}" -cp "${CLI_CP}${CP_SEP}${SQLITE_CP}" -include-runtime -d "$OUT_JAR"

(cd build/deps && jar xf "../../$CLI_JAR" && jar xf "../../$SQLITE_JAR")
rm -rf build/deps/META-INF
jar uf app.jar -C build/deps .

rm -rf build
echo "Готово: app.jar"