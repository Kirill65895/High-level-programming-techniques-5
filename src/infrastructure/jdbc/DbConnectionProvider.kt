package infrastructure.jdbc

import domain.DbConnectionException
import java.io.File
import java.sql.Connection
import java.sql.DriverManager
import java.sql.SQLException

class DbConnectionProvider(private val dbPath: String) {
    init {
        try {
            Class.forName("org.sqlite.JDBC")
        } catch (_: ClassNotFoundException) {
            // DriverManager также загружает драйвер через ServiceLoader
        }
    }

    fun openConnection(): Connection {
        val file = File(dbPath)
        val parent = file.parentFile
        if (parent != null && !parent.exists()) {
            throw DbConnectionException(IllegalStateException("Каталог базы данных не существует: ${parent.absolutePath}"))
        }
        if (file.exists() && file.isDirectory) {
            throw DbConnectionException(IllegalStateException("Путь базы данных указывает на каталог: ${file.absolutePath}"))
        }

        val url = "jdbc:sqlite:${file.absolutePath}"
        return try {
            DriverManager.getConnection(url).apply {
                createStatement().use { stmt ->
                    stmt.execute("PRAGMA foreign_keys = ON")
                }
            }
        } catch (e: SQLException) {
            throw DbConnectionException(e)
        }
    }
}
