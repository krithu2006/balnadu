package com.example.jain_stories_app

import java.io.File
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class InstalledApkTest {
    @get:Rule val temporary = TemporaryFolder()

    @Test fun copiesInstalledBytesAndReplacesOneCacheFile() {
        val source = temporary.newFile("base.apk")
        val bytes = byteArrayOf(80, 75, 3, 4, 1, 2, 3)
        source.writeBytes(bytes)
        val cache = temporary.newFolder("cache")
        val result = InstalledApk.prepare(source.path, null, cache)
        assertEquals("ready", result["status"])
        val copy = File(result.getValue("path"))
        assertEquals(File(cache, "share/Balnadu.apk"), copy)
        assertArrayEquals(bytes, copy.readBytes())
        assertArrayEquals(bytes, source.readBytes())
        source.writeBytes(byteArrayOf(7, 8))
        InstalledApk.prepare(source.path, emptyArray(), cache)
        assertArrayEquals(source.readBytes(), copy.readBytes())
        assertEquals(1, copy.parentFile!!.listFiles()!!.size)
    }

    @Test fun splitNeverCopiesBase() {
        val cache = temporary.newFolder("cache")
        assertEquals(mapOf("status" to "split"), InstalledApk.prepare("missing/base.apk", arrayOf("split.apk"), cache))
        assertEquals(0, cache.listFiles()!!.size)
    }

    @Test fun missingEmptySourceAndUnwritableCacheFail() {
        val cache = temporary.newFolder("cache")
        for (path in listOf(null, "missing.apk", temporary.newFile("empty.apk").path)) {
            assertThrows(IllegalStateException::class.java) { InstalledApk.prepare(path, null, cache) }
        }
        val source = temporary.newFile("source.apk").apply { writeText("content") }
        val blocked = temporary.newFile("blocked-cache")
        assertThrows(IllegalStateException::class.java) { InstalledApk.prepare(source.path, null, blocked) }
    }
}
