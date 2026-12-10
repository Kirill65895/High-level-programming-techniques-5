package infrastructure.jdbc

import domain.Action
import domain.SqlExecutionException
import domain.UserRecord
import repository.PermissionRepository
import repository.ResourceRepository
import repository.UserRepository
import java.sql.SQLException

class JdbcUserRepository(
    private val connectionProvider: DbConnectionProvider
) : UserRepository {

    override fun findByUsername(username: String): UserRecord? {
        val sql = "SELECT id, username, salt, password_hash FROM users WHERE username = ?"
        return try {
            connectionProvider.openConnection().use { conn ->
                conn.prepareStatement(sql).use { stmt ->
                    stmt.setString(1, username)
                    stmt.executeQuery().use { rs ->
                        if (rs.next()) {
                            UserRecord(
                                id = rs.getLong("id"),
                                username = rs.getString("username"),
                                salt = rs.getString("salt"),
                                passwordHash = rs.getString("password_hash")
                            )
                        } else {
                            null
                        }
                    }
                }
            }
        } catch (e: SQLException) {
            throw SqlExecutionException(e)
        }
    }
}

class JdbcResourceRepository(
    private val connectionProvider: DbConnectionProvider
) : ResourceRepository {

    override fun findMaxVolumeByPath(path: String): Int? {
        val sql = "SELECT max_volume FROM resources WHERE path = ?"
        return try {
            connectionProvider.openConnection().use { conn ->
                conn.prepareStatement(sql).use { stmt ->
                    stmt.setString(1, path)
                    stmt.executeQuery().use { rs ->
                        if (rs.next()) rs.getInt("max_volume") else null
                    }
                }
            }
        } catch (e: SQLException) {
            throw SqlExecutionException(e)
        }
    }
}

class JdbcPermissionRepository(
    private val connectionProvider: DbConnectionProvider
) : PermissionRepository {

    override fun hasInheritedPermission(
        userId: Long,
        resourcePaths: List<String>,
        action: Action
    ): Boolean {
        if (resourcePaths.isEmpty()) return false

        val placeholders = resourcePaths.joinToString(", ") { "?" }
        val sql = """
            SELECT 1
            FROM permissions p
            JOIN resources r ON r.id = p.resource_id
            WHERE p.user_id = ?
              AND p.action = ?
              AND r.path IN ($placeholders)
            LIMIT 1
        """.trimIndent()

        return try {
            connectionProvider.openConnection().use { conn ->
                conn.prepareStatement(sql).use { stmt ->
                    stmt.setLong(1, userId)
                    stmt.setString(2, action.flag)
                    resourcePaths.forEachIndexed { idx, path ->
                        stmt.setString(3 + idx, path)
                    }
                    stmt.executeQuery().use { rs -> rs.next() }
                }
            }
        } catch (e: SQLException) {
            throw SqlExecutionException(e)
        }
    }
}
