package one.halky.taygete

import com.polar.sdk.api.model.PolarFirstTimeUseConfig
import java.time.LocalDate
import java.time.ZoneOffset
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale

/**
 * The app's figures for a Loop's first-time use (ADR 0030, D34) as Polar's
 * SDK takes them: the app sends every one, its defaults filled in already;
 * this only maps names and checks what the SDK would refuse.
 */
object LoopSetup {
  /** Polar's six training backgrounds, by the app's names. */
  val trainingBackgrounds =
    mapOf(
      "occasional" to 10,
      "regular" to 20,
      "frequent" to 30,
      "heavy" to 40,
      "semiPro" to 50,
      "pro" to 60,
    )

  /** The device time as Polar's SDK reads it. */
  private val deviceTimeFormat = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.ENGLISH)

  /** Whether a device found under [name] is a Loop. */
  fun isLoop(name: String?): Boolean = name != null && name.trim().startsWith("Polar Loop", ignoreCase = true)

  /** [figures] as the SDK's configuration, the band's clock at [now]; throws IllegalArgumentException where one is missing or out of range. */
  fun configOf(figures: Map<String, Any?>, now: ZonedDateTime): PolarFirstTimeUseConfig {
    fun number(key: String): Number = figures[key] as? Number ?: throw IllegalArgumentException("$key missing")
    return PolarFirstTimeUseConfig(
      gender =
        when (figures["sex"]) {
          "female" -> PolarFirstTimeUseConfig.Gender.FEMALE
          "male" -> PolarFirstTimeUseConfig.Gender.MALE
          else -> throw IllegalArgumentException("sex missing")
        },
      birthDate = LocalDate.parse(figures["birthDate"] as? String ?: throw IllegalArgumentException("birthDate missing")),
      height = number("heightCm").toFloat(),
      weight = number("weightKg").toFloat(),
      maxHeartRate = number("maxHeartRate").toInt(),
      vo2Max = number("vo2Max").toInt(),
      restingHeartRate = number("restingHeartRate").toInt(),
      trainingBackground =
        trainingBackgrounds[figures["trainingBackground"]] ?: throw IllegalArgumentException("trainingBackground missing"),
      // UTC to the second: doFirstTimeUse parses it as yyyy-MM-dd'T'HH:mm:ss'Z'
      // (SDK 8.3.0), refusing an offset and fractions of a second.
      deviceTime = now.withZoneSameInstant(ZoneOffset.UTC).format(deviceTimeFormat),
      typicalDay =
        when (figures["typicalDay"]) {
          "mostlySitting" -> PolarFirstTimeUseConfig.TypicalDay.MOSTLY_SITTING
          "mostlyStanding" -> PolarFirstTimeUseConfig.TypicalDay.MOSTLY_STANDING
          "mostlyMoving" -> PolarFirstTimeUseConfig.TypicalDay.MOSTLY_MOVING
          else -> throw IllegalArgumentException("typicalDay missing")
        },
      sleepGoalMinutes = number("sleepGoalMinutes").toInt(),
    )
  }
}
