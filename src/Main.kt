import application.CheckAccessUseCase
import domain.Code
import domain.DbConnectionException
import domain.SqlExecutionException
import infrastructure.jdbc.DbConnectionProvider
import infrastructure.jdbc.JdbcPermissionRepository
import infrastructure.jdbc.JdbcResourceRepository
import infrastructure.jdbc.JdbcUserRepository
import kotlinx.cli.ArgParser
import kotlinx.cli.ArgType
import java.nio.file.Paths
import kotlin.system.exitProcess

val HELP_TEXT = """
Использование: java -jar app.jar --login <логин> --password <пароль> --action <действие> --resource <путь> --volume <объем>

Аргументы:
  -l, --login     <строка>  Логин пользователя
  -p, --password  <строка>  Пароль пользователя
  -a, --action    <строка>  Действие: read, write или execute
  -r, --resource  <строка>  Путь до ресурса, например A.B.C
                            (имена до 20 символов: a-z, A-Z, 0-9, _; разделитель - точка)
  -v, --volume    <число>   Объем запрашиваемого ресурса (целое неотрицательное число)
  -h, --help                Показать эту справку

Коды ответа:
  0 Успешное выполнение          6 Несуществующий ресурс
  1 Запрошена справка            7 Некорректный формат ресурса или объема
  2 Неверный пароль              8 Превышение максимального объема
  3 Неверный логин               9 Ошибка подключения к базе данных
  4 Неизвестное действие         10 Ошибка SQL-запроса
  5 Нет доступа
""".trimIndent()

private fun defaultDbPath(): String {
    val envPath = System.getenv("ACCESS_DB_PATH")
    if (!envPath.isNullOrBlank()) return envPath
    return Paths.get("data", "access.db").toAbsolutePath().normalize().toString()
}

private fun help(): Int {
    println(HELP_TEXT)
    return Code.HELP
}

fun run(args: Array<String>): Int {
    if (args.any { it == "-h" || it == "--help" }) return help()

    val parser = ArgParser("app")
    val login by parser.option(ArgType.String, "login", "l", "Логин")
    val password by parser.option(ArgType.String, "password", "p", "Пароль")
    val action by parser.option(ArgType.String, "action", "a", "Действие")
    val resource by parser.option(ArgType.String, "resource", "r", "Путь до ресурса")
    val volume by parser.option(ArgType.String, "volume", "v", "Объем")

    try {
        parser.parse(args)
    } catch (_: Throwable) {
        return help()
    }

    val loginV = login ?: return help()
    val passwordV = password ?: return help()
    val actionV = action ?: return help()
    val resourceV = resource ?: return help()
    val volumeV = volume ?: return help()

    return try {
        val provider = DbConnectionProvider(defaultDbPath())
        val useCase = CheckAccessUseCase(
            userRepository = JdbcUserRepository(provider),
            resourceRepository = JdbcResourceRepository(provider),
            permissionRepository = JdbcPermissionRepository(provider)
        )
        useCase.execute(loginV, passwordV, actionV, resourceV, volumeV)
    } catch (_: DbConnectionException) {
        Code.DB_CONNECTION_ERROR
    } catch (_: SqlExecutionException) {
        Code.SQL_QUERY_ERROR
    }
}

fun main(args: Array<String>) {
    exitProcess(run(args))
}
