package domain

import java.security.MessageDigest

object AccessValidator {
    private val resourceRegex = Regex("^[A-Za-z0-9_]{1,20}(\\.[A-Za-z0-9_]{1,20})*$")

    fun isValidResourcePath(resource: String): Boolean = resourceRegex.matches(resource)

    fun parseNonNegativeVolume(volumeRaw: String): Int? {
        val vol = volumeRaw.toIntOrNull() ?: return null
        return if (vol >= 0) vol else null
    }

    fun hashPassword(password: String, salt: String): String {
        val md = MessageDigest.getInstance("SHA-256")
        md.update(salt.toByteArray(Charsets.UTF_8))
        md.update(password.toByteArray(Charsets.UTF_8))
        return md.digest().joinToString("") { "%02x".format(it) }
    }

    fun verifyPassword(password: String, user: UserRecord): Boolean {
        val actual = hashPassword(password, user.salt).toByteArray(Charsets.UTF_8)
        val expected = user.passwordHash.toByteArray(Charsets.UTF_8)
        return MessageDigest.isEqual(actual, expected)
    }

    fun ancestorPaths(resource: String): List<String> {
        val parts = resource.split(".")
        return (1..parts.size).map { i -> parts.take(i).joinToString(".") }
    }
}
