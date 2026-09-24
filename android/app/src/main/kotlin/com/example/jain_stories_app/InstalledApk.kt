package com.example.jain_stories_app

import java.io.File

/** Internal helper; paths come only from our ApplicationInfo, never channel arguments. */
internal object InstalledApk {
    fun prepare(sourceDir: String?, splits: Array<String>?, cacheDir: File): Map<String, String> {
        if (!splits.isNullOrEmpty()) return mapOf("status" to "split")
        val source = sourceDir?.let(::File)
        check(source != null && source.isFile && source.length() > 0) { "APK unavailable" }
        val directory = File(cacheDir, "share")
        check(directory.isDirectory || directory.mkdirs()) { "Cache unavailable" }
        val target = File(directory, "Balnadu.apk")
        check(!target.exists() || target.delete()) { "Cached APK unavailable" }
        try {
            source.copyTo(target)
        } catch (error: Exception) {
            target.delete()
            throw error
        }
        return mapOf("status" to "ready", "path" to target.absolutePath)
    }
}
