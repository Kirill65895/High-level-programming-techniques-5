package domain

object Code {
    const val OK = 0
    const val HELP = 1
    const val WRONG_PASSWORD = 2
    const val WRONG_LOGIN = 3
    const val UNKNOWN_ACTION = 4
    const val NO_ACCESS = 5
    const val NO_RESOURCE = 6
    const val BAD_FORMAT = 7
    const val VOLUME_EXCEEDED = 8
    const val DB_CONNECTION_ERROR = 9
    const val SQL_QUERY_ERROR = 10
}

enum class Action(val flag: String) {
    READ("read"),
    WRITE("write"),
    EXECUTE("execute");

    companion object {
        fun parse(s: String): Action? = entries.firstOrNull { it.flag == s }
    }
}

data class UserRecord(
    val id: Long,
    val username: String,
    val salt: String,
    val passwordHash: String
)

class DbConnectionException(cause: Throwable) : RuntimeException(cause)
class SqlExecutionException(cause: Throwable) : RuntimeException(cause)
