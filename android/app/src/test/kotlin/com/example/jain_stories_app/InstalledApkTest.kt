package com.example.jain_stories_app

import java.io.File
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class InstalledApkTest {
    @get:Rule val temporary = TemporaryFolder()

    @Test fun everyPreparationReplacesCachedApkWithCurrentInstalledBytes() {
        val installedA = temporary.newFile("installed-a.apk")
        val bytesA = byteArrayOf(80, 75, 3, 4, 1, 2, 3)
        installedA.writeBytes(bytesA)
        val cache = temporary.newFolder("cache")
        val result = InstalledApk.prepare(installedA.path, null, cache)
        assertEquals("ready", result["status"])
        val copy = File(result.getValue("path"))
        assertEquals(File(cache, "share/Balnadu.apk"), copy)
        assertEquals(installedA.length(), copy.length())
        assertArrayEquals(bytesA, copy.readBytes())

        val installedB = temporary.newFile("installed-b.apk")
        val bytesB = byteArrayOf(80, 75, 3, 4, 9, 8, 7, 6)
        installedB.writeBytes(bytesB)
        val nextResult = InstalledApk.prepare(installedB.path, emptyArray(), cache)
        assertEquals(copy.absolutePath, nextResult["path"])
        assertEquals(installedB.length(), copy.length())
        assertArrayEquals(bytesB, copy.readBytes())
        assertFalse(copy.readBytes().contentEquals(bytesA))
        assertEquals(1, copy.parentFile!!.listFiles()!!.size)
    }

    @Test fun refusesToShareOldCacheWhenDeletionFails() {
        val source = temporary.newFile("source.apk").apply { writeBytes(byteArrayOf(1, 2, 3)) }
        val cache = temporary.newFolder("cache")
        val staleTarget = File(cache, "share/Balnadu.apk")
        assertTrue(staleTarget.mkdirs())
        File(staleTarget, "blocker").writeText("cannot delete nonempty directory")

        assertThrows(IllegalStateException::class.java) { InstalledApk.prepare(source.path, null, cache) }
        assertTrue(staleTarget.isDirectory)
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
