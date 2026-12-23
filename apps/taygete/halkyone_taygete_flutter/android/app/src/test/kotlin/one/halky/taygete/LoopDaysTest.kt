package one.halky.taygete

import com.polar.sdk.api.PolarBleApi
import com.polar.sdk.api.model.PolarSkinTemperatureData
import com.polar.sdk.api.model.PolarSkinTemperatureDataSample
import com.polar.sdk.api.model.PolarSkinTemperatureResult
import com.polar.sdk.api.model.SkinTemperatureMeasurementType
import com.polar.sdk.api.model.SkinTemperatureSensorLocation
import com.polar.sdk.api.model.activity.AutomaticSampleTriggerType
import com.polar.sdk.api.model.activity.Polar247HrSamples
import com.polar.sdk.api.model.activity.Polar247HrSamplesData
import com.polar.sdk.api.model.activity.PolarActiveTime
import com.polar.sdk.api.model.activity.PolarActiveTimeData
import com.polar.sdk.api.model.activity.PolarActivityGoalSummary
import com.polar.sdk.api.model.activity.PolarDailySummaryData
import com.polar.sdk.api.model.sleep.PolarNightlyRechargeData
import com.polar.sdk.api.model.sleep.PolarSleepAnalysisResult
import com.polar.sdk.api.model.sleep.PolarSleepData
import com.polar.sdk.api.model.sleep.SleepCycle
import com.polar.sdk.api.model.sleep.SleepRating
import com.polar.sdk.api.model.sleep.SleepSkinTemperatureResult
import com.polar.sdk.api.model.sleep.SleepWakePhase
import com.polar.sdk.api.model.sleep.SleepWakeState
import com.polar.sdk.api.model.trainingsession.PolarExercise
import com.polar.sdk.api.model.trainingsession.PolarTrainingSession
import com.polar.sdk.api.model.trainingsession.PolarTrainingSessionReference
import fi.polar.remote.representation.protobuf.ExerciseSamples
import fi.polar.remote.representation.protobuf.Structures
import fi.polar.remote.representation.protobuf.Training
import fi.polar.remote.representation.protobuf.TrainingSession
import fi.polar.remote.representation.protobuf.Types
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.ZoneOffset
import java.time.ZonedDateTime
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

// The Loop's days and nights as the app takes them (ADR 0030, D37), and what
// a read deletes on the band (D38): only what the app kept, never today.
class LoopDaysTest {
  private val today = LocalDate.of(2026, 10, 28)
  private val yesterday = today.minusDays(1)

  private fun time(minutes: Int) = PolarActiveTime(minutes / 60, minutes % 60, 0, 0)

  private val summary =
    PolarDailySummaryData(
      yesterday,
      420,
      120,
      1500,
      9876,
      PolarActivityGoalSummary(100f, 87.5f, time(0), time(0), time(0)),
      PolarActiveTimeData(
        yesterday,
        time(30),
        time(450),
        time(600),
        time(180),
        time(40),
        time(20),
        time(10),
        time(5),
      ),
      7012.5f,
      null,
      null,
    )

  private val heart =
    Polar247HrSamplesData(
      yesterday,
      listOf(
        Polar247HrSamples(LocalTime.of(0, 10), listOf(58, 57, 59), AutomaticSampleTriggerType.TRIGGER_TYPE_TIMED),
        Polar247HrSamples(LocalTime.of(17, 30, 5), listOf(141), AutomaticSampleTriggerType.TRIGGER_TYPE_HIGH_ACTIVITY),
      ),
    )

  private val zone = ZoneOffset.ofHours(1)

  private val sleep =
    PolarSleepData(
      today,
      PolarSleepAnalysisResult(
        ZonedDateTime.of(2026, 10, 27, 23, 15, 0, 0, zone),
        ZonedDateTime.of(2026, 10, 28, 7, 5, 0, 0, zone),
        null,
        480,
        listOf(SleepWakePhase(0, SleepWakeState.WAKE), SleepWakePhase(600, SleepWakeState.NONREM12)),
        emptyList(),
        null,
        null,
        null,
        SleepRating.SLEPT_SOMEWHAT_WELL,
        "A1",
        false,
        listOf(SleepCycle(600, 1.5f)),
        today,
        null,
        SleepSkinTemperatureResult(today, 33.4f, -0.2f),
      ),
    )

  private val recharge =
    PolarNightlyRechargeData(
      LocalDateTime.of(2026, 10, 28, 7, 30),
      null,
      2.5f,
      4,
      1,
      5,
      null,
      1050,
      48,
      3800,
      1000,
      60,
      45,
      8,
      3700,
      200,
      null,
      null,
      null,
      today,
    )

  private val skin =
    PolarSkinTemperatureData(
      today,
      PolarSkinTemperatureResult(
        "A1",
        SkinTemperatureSensorLocation.values().first(),
        SkinTemperatureMeasurementType.values().first(),
        listOf(PolarSkinTemperatureDataSample(0, 33.1f), PolarSkinTemperatureDataSample(60000, 33.3f)),
      ),
    )

  private fun duration(seconds: Int) = Types.PbDuration.newBuilder().setHours(seconds / 3600).setMinutes(seconds / 60 % 60).setSeconds(seconds % 60).buildPartial()

  private fun reference(date: LocalDate, path: String) = PolarTrainingSessionReference(date, path, emptyList(), emptyList(), 0)

  /** A session the band detected: 45 minutes from 17:30 at +01:00, heart rate every second. */
  private fun session(reference: PolarTrainingSessionReference): PolarTrainingSession {
    val start =
      Types.PbLocalDateTime.newBuilder()
        .setDate(Types.PbDate.newBuilder().setYear(reference.date.year).setMonth(reference.date.monthValue).setDay(reference.date.dayOfMonth))
        .setTime(Types.PbTime.newBuilder().setHour(17).setMinute(30).setSeconds(0).setMillis(0))
        .setTimeZoneOffset(60)
        .buildPartial()
    val base =
      Training.PbExerciseBase.newBuilder()
        .setStart(start)
        .setDuration(duration(45 * 60))
        .setSport(Structures.PbSportIdentifier.newBuilder().setValue(16))
        .setCalories(380)
        .buildPartial()
    val samples =
      ExerciseSamples.PbExerciseSamples.newBuilder()
        .setRecordingInterval(duration(1))
        .addAllHeartRateSamples(listOf(0, 120, 135))
        .buildPartial()
    val exercise = PolarExercise(0, "${reference.path}/00", emptyList(), base, null, null, samples, null, emptyMap())
    return PolarTrainingSession(reference, TrainingSession.PbTrainingSession.newBuilder().buildPartial(), listOf(exercise))
  }

  private inner class FakeBand(val held: List<PolarTrainingSessionReference> = emptyList()) : LoopSource {
    val calls = mutableListOf<String>()

    override suspend fun startSync() {
      calls += "start"
    }

    override suspend fun stopSync() {
      calls += "stop"
    }

    override suspend fun summaries(from: LocalDate, to: LocalDate) = listOf(summary).also { calls += "summaries $from $to" }

    override suspend fun heartRates(from: LocalDate, to: LocalDate) = listOf(heart).also { calls += "heart" }

    override suspend fun sleeps(from: LocalDate, to: LocalDate) = listOf(sleep).also { calls += "sleep" }

    override suspend fun recharges(from: LocalDate, to: LocalDate) = listOf(recharge).also { calls += "recharge" }

    override suspend fun skinTemperatures(from: LocalDate, to: LocalDate) = listOf(skin).also { calls += "skin" }

    override suspend fun delete(type: PolarBleApi.PolarStoredDataType, until: LocalDate) {
      calls += "delete $type $until"
    }

    override suspend fun sessions() = held

    override suspend fun session(reference: PolarTrainingSessionReference): PolarTrainingSession =
      this@LoopDaysTest.session(reference).also { calls += "session ${reference.path}" }

    override suspend fun deleteSession(reference: PolarTrainingSessionReference) {
      calls += "deleteSession ${reference.path}"
    }
  }

  @Test
  fun `a read says when it was and what it covers, framed by the sync calls`() {
    val band = FakeBand()
    val lines = runBlocking { LoopDays.read(band, yesterday, today, keptUntil = null) }

    assertEquals(mapOf("kind" to "read", "on" to "2026-10-28", "from" to "2026-10-27", "to" to "2026-10-28"), lines.first())
    assertEquals(listOf("summary", "heart", "sleep", "recharge", "skin"), lines.drop(1).map { it["kind"] })
    assertEquals("start", band.calls.first())
    assertEquals("summaries 2026-10-27 2026-10-28", band.calls[1])
    assertEquals("stop", band.calls.last())
    assertTrue("nothing kept, nothing deleted", band.calls.none { it.startsWith("delete") })
  }

  @Test
  fun `the day's summary keeps its figures and its time in each class in seconds`() {
    val line = LoopDays.summaryOf(summary)

    assertEquals("2026-10-27", line["date"])
    assertEquals(9876, line["steps"])
    assertEquals(7012.5f, line["metres"])
    assertEquals(420, line["activityCalories"])
    assertEquals(87.5f, line["achieved"])
    @Suppress("UNCHECKED_CAST")
    val times = line["times"] as Map<String, Int?>
    assertEquals(450 * 60, times["sleep"])
    assertEquals(5 * 60, times["intermittentVigorous"])
  }

  @Test
  fun `the day's heart rate keeps each measurement's start, kind and samples`() {
    @Suppress("UNCHECKED_CAST")
    val runs = LoopDays.heartOf(heart)["runs"] as List<Map<String, Any?>>

    assertEquals(mapOf("at" to 600, "trigger" to "timed", "bpm" to listOf(58, 57, 59)), runs[0])
    assertEquals(17 * 3600 + 30 * 60 + 5, runs[1]["at"])
    assertEquals("high_activity", runs[1]["trigger"])
  }

  @Test
  fun `a night counts for the day it ended, with its times, phases and skin`() {
    val line = LoopDays.sleepOf(sleep)!!

    assertEquals("2026-10-28", line["date"])
    assertEquals("2026-10-27T23:15+01:00", line["start"])
    assertEquals(listOf(listOf(0, "wake"), listOf(600, "nonrem12")), line["phases"])
    assertEquals("somewhat_well", line["rating"])
    assertEquals(33.4f, line["skinCelsius"])
  }

  @Test
  fun `Nightly Recharge and skin temperature keep their figures`() {
    val recharge = LoopDays.rechargeOf(recharge)!!
    assertEquals("2026-10-28", recharge["date"])
    assertEquals(4, recharge["recovery"])
    assertEquals(48, recharge["rmssd"])

    val skin = LoopDays.skinOf(skin)!!
    assertEquals(listOf(listOf(0L, 33.1f), listOf(60000L, 33.3f)), skin["samples"])
  }

  @Test
  fun `what the app kept is deleted after the read, type by type`() {
    val band = FakeBand()
    runBlocking { LoopDays.read(band, today, today, keptUntil = yesterday) }

    val deleted = band.calls.filter { it.startsWith("delete") }
    assertEquals(LoopDays.deletedTypes.map { "delete $it 2026-10-27" }, deleted)
    assertTrue(band.calls.indexOf("skin") < band.calls.indexOf(deleted.first()))
  }

  @Test
  fun `today is never deleted, whatever the app says it kept`() {
    val band = FakeBand()
    runBlocking { LoopDays.read(band, today, today, keptUntil = today) }

    assertTrue(band.calls.filter { it.startsWith("delete") }.all { it.endsWith("2026-10-27") })
  }

  @Test
  fun `the sync is stopped even when the band fails`() {
    val band =
      object : LoopSource by FakeBand() {
        val calls = mutableListOf<String>()

        override suspend fun stopSync() {
          calls += "stop"
        }

        override suspend fun heartRates(from: LocalDate, to: LocalDate): List<Polar247HrSamplesData> =
          throw IllegalStateException("gone")
      }
    runCatching { runBlocking { LoopDays.read(band, today, today, keptUntil = yesterday) } }

    assertEquals(listOf("stop"), band.calls)
  }

  @Test
  fun `lines are written as JSON`() {
    assertEquals(
      """{"kind":"read","n":[1,2.5,null,true],"s":"a\"b"}""",
      JsonText.of(mapOf("kind" to "read", "n" to listOf(1, 2.5, null, true), "s" to "a\"b")),
    )
  }

  @Test
  fun `a session the band recorded is a line of its own, its start with the band's offset`() {
    val line = LoopDays.sessionsOf(session(reference(yesterday, "/U/0/20261027/E/173000"))).single()

    assertEquals("session", line["kind"])
    assertEquals("2026-10-27", line["date"])
    assertEquals("/U/0/20261027/E/173000#0", line["id"])
    assertEquals("2026-10-27T17:30+01:00", line["start"])
    assertEquals(2700.0, line["seconds"])
    assertEquals(16L, line["sport"])
    assertEquals(380, line["calories"])
    assertEquals(1.0, line["interval"])
    assertEquals(listOf(0, 120, 135), line["heart"])
  }

  @Test
  fun `sessions from the read's first day are read, those kept deleted, never today's`() {
    val kept = reference(yesterday.minusDays(1), "/kept")
    val new = reference(yesterday, "/new")
    val now = reference(today, "/today")
    val band = FakeBand(listOf(kept, new, now))

    val lines = runBlocking { LoopDays.read(band, yesterday, today, keptUntil = yesterday) }

    assertEquals(listOf("/new#0", "/today#0"), lines.filter { it["kind"] == "session" }.map { it["id"] })
    assertEquals(listOf("deleteSession /kept", "deleteSession /new"), band.calls.filter { it.startsWith("deleteSession") })
  }
}
