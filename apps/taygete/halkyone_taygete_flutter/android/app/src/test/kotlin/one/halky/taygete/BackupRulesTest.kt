package one.halky.taygete

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element

/**
 * Nothing of Taygete's leaves the phone by Android's backup or a transfer to
 * another phone (ADR 0030, D53): what the app keeps unsealed (a recording,
 * the Loop's days, the body's figures, the maps along routes) would go
 * there unsealed, and what is sealed comes back from the instance anyway.
 */
class BackupRulesTest {
  private val android = "http://schemas.android.com/apk/res/android"

  private fun parse(path: String) =
    DocumentBuilderFactory.newInstance()
      .apply { isNamespaceAware = true }
      .newDocumentBuilder()
      .parse(File(path))
      .documentElement

  private val application =
    parse("src/main/AndroidManifest.xml").getElementsByTagName("application").item(0) as Element

  @Test
  fun `backup is off, through Android 11 as from 12 on`() {
    assertEquals("false", application.getAttributeNS(android, "allowBackup"))
    assertEquals("false", application.getAttributeNS(android, "fullBackupContent"))
    assertEquals(
      "@xml/data_extraction_rules",
      application.getAttributeNS(android, "dataExtractionRules"),
    )
  }

  @Test
  fun `from Android 12 on, neither a backup nor a transfer takes any of the app's folders`() {
    // allowBackup="false" leaves a transfer to another phone on from
    // Android 12 on: the rules have to exclude it too, folder by folder.
    val rules = parse("src/main/res/xml/data_extraction_rules.xml")
    for (kind in listOf("cloud-backup", "device-transfer")) {
      val section = rules.getElementsByTagName(kind).item(0) as Element?
      assertTrue("$kind is missing", section != null)
      val excluded =
        section!!.getElementsByTagName("exclude").let { list ->
          (0 until list.length)
            .map { list.item(it) as Element }
            .filter { it.getAttribute("path") == "." }
            .map { it.getAttribute("domain") }
            .toSet()
        }
      assertEquals(
        "$kind excludes",
        setOf(
          "root",
          "file",
          "database",
          "sharedpref",
          "external",
          "device_root",
          "device_file",
          "device_database",
          "device_sharedpref",
        ),
        excluded,
      )
      assertEquals("$kind includes nothing", 0, section.getElementsByTagName("include").length)
    }
  }
}
