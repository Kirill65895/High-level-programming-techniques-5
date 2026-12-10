package application

import domain.AccessValidator
import domain.Action
import domain.Code
import repository.PermissionRepository
import repository.ResourceRepository
import repository.UserRepository

class CheckAccessUseCase(
    private val userRepository: UserRepository,
    private val resourceRepository: ResourceRepository,
    private val permissionRepository: PermissionRepository
) {
    fun execute(
        login: String,
        password: String,
        actionRaw: String,
        resource: String,
        volumeRaw: String
    ): Int {
        val user = userRepository.findByUsername(login) ?: return Code.WRONG_LOGIN

        if (!AccessValidator.verifyPassword(password, user)) return Code.WRONG_PASSWORD

        val action = Action.parse(actionRaw) ?: return Code.UNKNOWN_ACTION

        if (!AccessValidator.isValidResourcePath(resource)) return Code.BAD_FORMAT
        val volume = AccessValidator.parseNonNegativeVolume(volumeRaw) ?: return Code.BAD_FORMAT

        val maxVolume = resourceRepository.findMaxVolumeByPath(resource) ?: return Code.NO_RESOURCE

        val pathsToCheck = AccessValidator.ancestorPaths(resource)
        if (!permissionRepository.hasInheritedPermission(user.id, pathsToCheck, action)) {
            return Code.NO_ACCESS
        }

        if (volume > maxVolume) return Code.VOLUME_EXCEEDED

        return Code.OK
    }
}
