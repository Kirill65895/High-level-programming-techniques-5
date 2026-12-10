package repository

import domain.Action
import domain.UserRecord

interface UserRepository {
    fun findByUsername(username: String): UserRecord?
}

interface ResourceRepository {
    fun findMaxVolumeByPath(path: String): Int?
}

interface PermissionRepository {
    fun hasInheritedPermission(userId: Long, resourcePaths: List<String>, action: Action): Boolean
}
