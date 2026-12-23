package one.halky.taygete

import com.polar.sdk.api.model.PolarFirstTimeUseConfig
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneOffset
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

// A Loop's first-time use from the app's figures (ADR 0030, D34): Polar's
// names for the app's, and nothing sent that the SDK would refuse.
class LoopSetupTest {
  // Fractions of a second and an offset, as the phone's clock gives them.
  private val now = ZonedDateTime.of(2026, 10, 28, 18, 30, 0, 792_484_000, ZoneOffset.ofHours(1))

  private val figures =
    mapOf<String, Any?>(
      "sex" to "female",
      "birthDate" to "1990-04-02",
      "heightCm" to 172,
      "weightKg" to 64.5,
      "restingHeartRate" to 58,
      "maxHeartRate" to 186,
      "vo2Max" to 42,
      "trainingBackground" to "semiPro",
      "typicalDay" to "mostlyStanding",
      "sleepGoalMinutes" to 480,
    )

  @Test
  fun `the app's figures become Polar's`() {
    val config = LoopSetup.configOf(figures, now)

    assertEquals(PolarFirstTimeUseConfig.Gender.FEMALE, config.gender)
    assertEquals(LocalDate.of(1990, 4, 2), config.birthDate)
    assertEquals(172f, config.height)
    assertEquals(64.5f, config.weight)
    assertEquals(58, config.restingHeartRate)
    assertEquals(186, config.maxHeartRate)
    assertEquals(42, config.vo2Max)
    assertEquals(50, config.trainingBackground)
    assertEquals(PolarFirstTimeUseConfig.TypicalDay.MOSTLY_STANDING, config.typicalDay)
    assertEquals(480, config.sleepGoalMinutes)
    // UTC to the second, as doFirstTimeUse parses it (SDK 8.3.0): it refused
    // the offset and the fractions, and v0.1.0 never set a band up.
    assertEquals("2026-10-28T17:30:00Z", config.deviceTime)
    LocalDateTime.parse(config.deviceTime, DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.ENGLISH))
  }

  @Test
  fun `each of the six training backgrounds is one the SDK takes`() {
    for ((name, value) in LoopSetup.trainingBackgrounds) {
      val config = LoopSetup.configOf(figures + ("trainingBackground" to name), now)
      assertEquals(value, config.trainingBackground)
    }
    assertEquals(6, LoopSetup.trainingBackgrounds.size)
  }

  @Test
  fun `a figure missing is refused`() {
    for (key in figures.keys) {
      assertThrows(key, IllegalArgumentException::class.java) {
        LoopSetup.configOf(figures - key, now)
      }
    }
  }

  @Test
  fun `a figure out of Polar's range is refused`() {
    for ((key, value) in listOf("heightCm" to 250, "restingHeartRate" to 15, "sleepGoalMinutes" to 720)) {
      assertThrows(key, IllegalArgumentException::class.java) {
        LoopSetup.configOf(figures + (key to value), now)
      }
    }
  }

  @Test
  fun `only a Loop is taken for one`() {
    assertTrue(LoopSetup.isLoop("Polar Loop 1A2B3C4D"))
    assertTrue(LoopSetup.isLoop("POLAR LOOP"))
    assertFalse(LoopSetup.isLoop("Polar 360 1A2B3C4D"))
    assertFalse(LoopSetup.isLoop("Polar H10 1A2B3C4D"))
    assertFalse(LoopSetup.isLoop(null))
  }
}
