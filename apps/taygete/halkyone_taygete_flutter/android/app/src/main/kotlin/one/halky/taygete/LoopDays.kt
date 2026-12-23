package one.halky.taygete

import com.polar.sdk.api.PolarBleApi
import com.polar.sdk.api.model.PolarSkinTemperatureData
import com.polar.sdk.api.model.activity.Polar247HrSamplesData
import com.polar.sdk.api.model.activity.PolarActiveTime
import com.polar.sdk.api.model.activity.PolarDailySummaryData
import com.polar.sdk.api.model.sleep.PolarNightlyRechargeData
import com.polar.sdk.api.model.sleep.PolarSleepData
import com.polar.sdk.api.model.trainingsession.PolarExercise
import com.polar.sdk.api.model.trainingsession.PolarTrainingSession
import com.polar.sdk.api.model.trainingsession.PolarTrainingSessionReference
import fi.polar.remote.representation.protobuf.Types
import java.time.LocalDateTime
import java.time.ZoneOffset
import java.time.LocalDate
import java.time.format.DateTimeFormatter

/** What a read of the Loop asks of the band, one call after the other (Polar's sync guideline). */
interface LoopSource {
  /** Readies the band: it writes what it holds in memory to its files. */
  suspend fun startSync()

  suspend fun stopSync()

  suspend fun summaries(from: LocalDate, to: LocalDate): List<PolarDailySummaryData>

  suspend fun heartRates(from: LocalDate, to: LocalDate): List<Polar247HrSamplesData>

  suspend fun sleeps(from: LocalDate, to: LocalDate): List<PolarSleepData>

  suspend fun recharges(from: LocalDate, to: LocalDate): List<PolarNightlyRechargeData>

  suspend fun skinTemperatures(from: LocalDate, to: LocalDate): List<PolarSkinTemperatureData>

  suspend fun delete(type: PolarBleApi.PolarStoredDataType, until: LocalDate)

  /** Every training session the band holds (D39): few, as kept ones go. */
  suspend fun sessions(): List<PolarTrainingSessionReference>

  suspend fun session(reference: PolarTrainingSessionReference): PolarTrainingSession

  suspend fun deleteSession(reference: PolarTrainingSessionReference)
}

/**
 * The Loop's days and nights (ADR 0030, D37, D38): a read from a date to
 * today, as plain values for the app (a line of the person's file each, or a
 * method channel's answer), after which what the app has kept is deleted on
 * the band, never today.
 */
object LoopDays {
  /** What the band deletes of a day kept, type by type (D38). */
  val deletedTypes =
    listOf(
      PolarBleApi.PolarStoredDataType.ACTIVITY,
      PolarBleApi.PolarStoredDataType.DAILY_SUMMARY,
      PolarBleApi.PolarStoredDataType.AUTO_SAMPLE,
      PolarBleApi.PolarStoredDataType.SLEEP,
      PolarBleApi.PolarStoredDataType.SLEEP_SCORE,
      PolarBleApi.PolarStoredDataType.NIGHTLY_RECOVERY,
      PolarBleApi.PolarStoredDataType.SKIN_TEMP,
      PolarBleApi.PolarStoredDataType.SKIN_CONTACT_CHANGES,
    )

  /**
   * Reads the days from [from] to [today] off [source], a `read` line first
   * (when and what), then deletes on the band what the app kept up to
   * [keptUntil], which never reaches today.
   */
  suspend fun read(
    source: LoopSource,
    from: LocalDate,
    today: LocalDate,
    keptUntil: LocalDate?,
  ): List<Map<String, Any?>> {
    val lines = mutableListOf<Map<String, Any?>>(
      mapOf("kind" to "read", "on" to dateOf(today), "from" to dateOf(from), "to" to dateOf(today)),
    )
    source.startSync()
    try {
      if (!from.isAfter(today)) {
        source.summaries(from, today).mapTo(lines, ::summaryOf)
        source.heartRates(from, today).mapTo(lines, ::heartOf)
        source.sleeps(from, today).mapNotNullTo(lines, ::sleepOf)
        source.recharges(from, today).mapNotNullTo(lines, ::rechargeOf)
        source.skinTemperatures(from, today).mapNotNullTo(lines, ::skinOf)
      }
      val until = keptUntil?.let { minOf(it, today.minusDays(1)) }
      // Every session the band holds is listed, those from [from] on read,
      // those up to [keptUntil] deleted below, as the days are (D39).
      val sessions = source.sessions()
      for (reference in sessions) {
        if (!reference.date.isBefore(from) && !reference.date.isAfter(today)) {
          lines += sessionsOf(source.session(reference))
        }
      }
      if (until != null) {
        for (type in deletedTypes) source.delete(type, until)
        for (reference in sessions) {
          if (!reference.date.isAfter(until)) source.deleteSession(reference)
        }
      }
    } finally {
      source.stopSync()
    }
    return lines
  }

  fun summaryOf(day: PolarDailySummaryData): Map<String, Any?> {
    val times = day.activityClassTimes
    return mapOf(
      "kind" to "summary",
      "date" to day.date?.let(::dateOf),
      "steps" to day.steps,
      "metres" to day.activityDistance,
      "activityCalories" to day.activityCalories,
      "trainingCalories" to day.trainingCalories,
      "bmrCalories" to day.bmrCalories,
      "goal" to day.activityGoalSummary?.activityGoal,
      "achieved" to day.activityGoalSummary?.achievedActivity,
      "times" to
        times?.let {
          mapOf(
            "nonWear" to secondsOf(it.timeNonWear),
            "sleep" to secondsOf(it.timeSleep),
            "sedentary" to secondsOf(it.timeSedentary),
            "light" to secondsOf(it.timeLightActivity),
            "continuousModerate" to secondsOf(it.timeContinuousModerateActivity),
            "intermittentModerate" to secondsOf(it.timeIntermittentModerateActivity),
            "continuousVigorous" to secondsOf(it.timeContinuousVigorousActivity),
            "intermittentVigorous" to secondsOf(it.timeIntermittentVigorousActivity),
          )
        },
    )
  }

  /** A day's 24/7 heart rate: each measurement's start (seconds into the band's day), its kind and its samples. */
  fun heartOf(day: Polar247HrSamplesData): Map<String, Any?> =
    mapOf(
      "kind" to "heart",
      "date" to dateOf(day.date),
      "runs" to
        day.samples.map { run ->
          mapOf(
            "at" to run.startTime.toSecondOfDay(),
            "trigger" to run.triggerType.name.removePrefix("TRIGGER_TYPE_").lowercase(),
            "bpm" to run.hrSamples,
          )
        },
    )

  fun sleepOf(night: PolarSleepData): Map<String, Any?>? {
    val result = night.result ?: return null
    return mapOf(
      "kind" to "sleep",
      "date" to dateOf(result.sleepResultDate ?: night.date ?: return null),
      "start" to result.sleepStartTime?.toOffsetDateTime()?.toString(),
      "end" to result.sleepEndTime?.toOffsetDateTime()?.toString(),
      "goalMinutes" to result.sleepGoalMinutes,
      "phases" to result.sleepWakePhases?.map { listOf(it.secondsFromSleepStart, it.state.name.lowercase()) },
      "cycles" to result.sleepCycles?.map { listOf(it.secondsFromSleepStart, it.sleepDepthStart) },
      "rating" to result.userSleepRating?.name?.removePrefix("SLEPT_")?.lowercase(),
      "batteryRanOut" to result.batteryRanOut,
      "skinCelsius" to result.sleepSkinTemperatureResult?.sleepSkinTemperatureCelsius,
      "skinDeviation" to result.sleepSkinTemperatureResult?.deviationFromBaseLine,
    )
  }

  fun rechargeOf(recharge: PolarNightlyRechargeData): Map<String, Any?>? {
    val date = recharge.sleepResultDate ?: return null
    return mapOf(
      "kind" to "recharge",
      "date" to dateOf(date),
      "ansStatus" to recharge.ansStatus,
      "recovery" to recharge.recoveryIndicator,
      "recoverySubLevel" to recharge.recoveryIndicatorSubLevel,
      "ansRate" to recharge.ansRate,
      "rri" to recharge.meanNightlyRecoveryRRI,
      "rmssd" to recharge.meanNightlyRecoveryRMSSD,
      "breathInterval" to recharge.meanNightlyRecoveryRespirationInterval,
      "baselineRri" to recharge.meanBaselineRRI,
      "baselineRriSd" to recharge.sdBaselineRRI,
      "baselineRmssd" to recharge.meanBaselineRMSSD,
      "baselineRmssdSd" to recharge.sdBaselineRMSSD,
      "baselineBreathInterval" to recharge.meanBaselineRespirationInterval,
      "baselineBreathIntervalSd" to recharge.sdBaselineRespirationInterval,
    )
  }

  fun skinOf(skin: PolarSkinTemperatureData): Map<String, Any?>? {
    val date = skin.date ?: return null
    val samples = skin.result?.skinTemperatureList ?: return null
    return mapOf(
      "kind" to "skin",
      "date" to dateOf(date),
      "samples" to samples.map { listOf(it.recordingTimeDeltaMs, it.temperature) },
    )
  }

  /**
   * A training session, one line per exercise (a multisport session has
   * several): its band reference and index as its ID, its start with the
   * band's offset, its length, Polar's sport ID, its figures and its samples
   * at their interval (heart rate in bpm, 0 where none was read; speed in
   * km/h; cadence).
   */
  fun sessionsOf(session: PolarTrainingSession): List<Map<String, Any?>> =
    session.exercises.mapNotNull { exercise -> exerciseOf(session, exercise) }

  private fun exerciseOf(session: PolarTrainingSession, exercise: PolarExercise): Map<String, Any?>? {
    val base = exercise.exerciseSummary
    val summary = session.sessionSummary
    val start = (base?.takeIf { it.hasStart() }?.start ?: summary?.takeIf { it.hasStart() }?.start) ?: return null
    val samples = exercise.samples
    return mapOf(
      "kind" to "session",
      "date" to dateOf(session.reference.date),
      "id" to "${session.reference.path}#${exercise.index}",
      "start" to startOf(start),
      "seconds" to (base?.takeIf { it.hasDuration() }?.duration ?: summary?.duration)?.let(::secondsOf),
      "sport" to (base?.takeIf { it.hasSport() }?.sport ?: summary?.takeIf { it.hasSport() }?.sport)?.value,
      "calories" to base?.takeIf { it.hasCalories() }?.calories,
      "metres" to base?.takeIf { it.hasDistance() }?.distance,
      "ascent" to base?.takeIf { it.hasAscent() }?.ascent,
      "descent" to base?.takeIf { it.hasDescent() }?.descent,
      "interval" to samples?.takeIf { it.hasRecordingInterval() }?.recordingInterval?.let(::secondsOf),
      "heart" to samples?.heartRateSamplesList,
      "speed" to samples?.speedSamplesList,
      "cadence" to samples?.cadenceSamplesList,
    )
  }

  /** The band's local time with its offset, as ISO 8601. */
  fun startOf(time: Types.PbLocalDateTime): String {
    val local =
      LocalDateTime.of(
        time.date.year,
        time.date.month,
        time.date.day,
        time.time.hour,
        time.time.minute,
        time.time.seconds,
        time.time.millis * 1_000_000,
      )
    return local.atOffset(ZoneOffset.ofTotalSeconds(time.timeZoneOffset * 60)).toString()
  }

  private fun secondsOf(duration: Types.PbDuration): Double =
    duration.hours * 3600.0 + duration.minutes * 60 + duration.seconds + duration.millis / 1000.0

  private fun secondsOf(time: PolarActiveTime?): Int? =
    time?.let { it.hours * 3600 + it.minutes * 60 + it.seconds }

  private fun dateOf(date: LocalDate): String = date.format(DateTimeFormatter.ISO_LOCAL_DATE)
}
