package com.didolive.dido_live

internal class VolumePttKeyState(
    private val holdDurationMillis: Long = 2500,
) {
    private var pressedAt: Long? = null
    private var triggered = false

    fun press(nowMillis: Long, isRepeat: Boolean): Boolean {
        if (isRepeat || pressedAt != null) return false
        pressedAt = nowMillis
        triggered = false
        return true
    }

    fun triggerIfDue(nowMillis: Long): Boolean {
        val start = pressedAt ?: return false
        if (triggered || nowMillis - start < holdDurationMillis) return false
        triggered = true
        return true
    }

    fun release(): Boolean? {
        if (pressedAt == null) return null
        val didTrigger = triggered
        pressedAt = null
        triggered = false
        return didTrigger
    }
}
