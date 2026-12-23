package one.halky.taygete

import androidx.health.connect.client.records.CyclingPedalingCadenceRecord
import androidx.health.connect.client.records.DistanceRecord
import androidx.health.connect.client.records.ElevationGainedRecord
import androidx.health.connect.client.records.ExerciseRoute
import androidx.health.connect.client.records.ExerciseRouteResult
import androidx.health.connect.client.records.ExerciseSegment
import androidx.health.connect.client.records.ExerciseSessionRecord
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.PowerRecord
import androidx.health.connect.client.records.Record
import androidx.health.connect.client.records.SpeedRecord
import androidx.health.connect.client.records.StepsCadenceRecord
import androidx.health.connect.client.records.metadata.Device
import androidx.health.connect.client.records.metadata.Metadata
import androidx.health.connect.client.units.Length
import androidx.health.connect.client.units.Power
import androidx.health.connect.client.units.Velocity
import java.time.Instant
import java.time.ZoneId
import java.time.ZoneOffset
import kotlin.reflect.KClass

/**
 * Health Connect's records as the app's channel speaks them (ADR 0030, D30,
 * D31): the app builds what is written, in plain maps and lists, times in
 * UTC milliseconds, positions in 1e-7 degrees, lengths in centimetres; this
 * turns them into records, and the sessions other apps wrote back into maps.
 */
object HealthRecords {
  /** Each kind of record the app writes, by its name on the channel. */
  val kinds: Map<String, KClass<out Record>> =
    mapOf(
      "session" to ExerciseSessionRecord::class,
      "heartRate" to HeartRateRecord::class,
      "speed" to SpeedRecord::class,
      "power" to PowerRecord::class,
      "pedalling" to CyclingPedalingCadenceRecord::class,
      "stepsCadence" to StepsCadenceRecord::class,
      "distance" to DistanceRecord::class,
      "elevation" to ElevationGainedRecord::class,
    )

  /** Health Connect's exercise type for one of Taygete's activities. */
  fun exerciseOf(activity: String): Int =
    when (activity) {
      "running" -> ExerciseSessionRecord.EXERCISE_TYPE_RUNNING
      "walking" -> ExerciseSessionRecord.EXERCISE_TYPE_WALKING
      "hiking" -> ExerciseSessionRecord.EXERCISE_TYPE_HIKING
      "cycling" -> ExerciseSessionRecord.EXERCISE_TYPE_BIKING
      "indoorCycling" -> ExerciseSessionRecord.EXERCISE_TYPE_BIKING_STATIONARY
      "indoorRowing" -> ExerciseSessionRecord.EXERCISE_TYPE_ROWING_MACHINE
      "strength" -> ExerciseSessionRecord.EXERCISE_TYPE_STRENGTH_TRAINING
      else -> ExerciseSessionRecord.EXERCISE_TYPE_OTHER_WORKOUT
    }

  /**
   * Taygete's activity for another app's exercise type; null for one Taygete
   * doesn't record, which isn't brought in. A treadmill's run is a run, a
   * stationary bike's ride a ride indoors (D66).
   */
  fun activityOf(exercise: Int): String? =
    when (exercise) {
      ExerciseSessionRecord.EXERCISE_TYPE_RUNNING,
      ExerciseSessionRecord.EXERCISE_TYPE_RUNNING_TREADMILL,
      -> "running"
      ExerciseSessionRecord.EXERCISE_TYPE_WALKING -> "walking"
      ExerciseSessionRecord.EXERCISE_TYPE_HIKING -> "hiking"
      ExerciseSessionRecord.EXERCISE_TYPE_BIKING -> "cycling"
      ExerciseSessionRecord.EXERCISE_TYPE_BIKING_STATIONARY -> "indoorCycling"
      ExerciseSessionRecord.EXERCISE_TYPE_ROWING_MACHINE -> "indoorRowing"
      else -> null
    }

  /**
   * The records [written] describes, each a map with its `kind`, `id` (the
   * client record ID), `version`, `start` and `end`; a session without its
   * route where [withRoute] is false (its permission refused). Samples
   * Health Connect would refuse (a heart rate beyond 1 to 300, say) are
   * left out rather than failing the whole workout.
   */
  /**
   * [written] as Health Connect's records, the session's route [withRoute]
   * alone, and only those [allowed] (ADR 0030, D51: the cadences' permissions
   * may be missing where writing was switched on before them).
   */
  fun recordsOf(
    written: List<Map<String, Any?>>,
    withRoute: Boolean,
    allowed: (Record) -> Boolean = { true },
  ): List<Record> = written.mapNotNull { recordOf(it, withRoute) }.filter(allowed)

  private fun recordOf(map: Map<String, Any?>, withRoute: Boolean): Record? {
    val start = instant(map["start"])
    // Health Connect wants an interval's end after its start, a single
    // sample's too.
    val end = maxOf(instant(map["end"]), start.plusMillis(1))
    val metadata =
      Metadata.activelyRecorded(
        Device(type = Device.TYPE_PHONE),
        map["id"] as String,
        (map["version"] as Number).toLong(),
      )
    val samples = (map["samples"] as List<*>?).orEmpty().map { it as List<*> }
    return when (map["kind"]) {
      "session" ->
        ExerciseSessionRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          metadata = metadata,
          exerciseType = exerciseOf(map["activity"] as String),
          title = map["title"] as String?,
          notes = map["notes"] as String?,
          segments = pausesOf(map["pauses"], start, end),
          exerciseRoute = if (withRoute) routeOf(map["route"], start, end) else null,
        )
      "heartRate" ->
        HeartRateRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          samples =
            samples
              .filter { (it[1] as Number).toLong() in 1..300 }
              .map { HeartRateRecord.Sample(instant(it[0]), (it[1] as Number).toLong()) },
          metadata = metadata,
        ).takeIf { it.samples.isNotEmpty() }
      "speed" ->
        SpeedRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          samples =
            samples
              .filter { (it[1] as Number).toDouble() in 0.0..1_000.0 }
              .map {
                SpeedRecord.Sample(instant(it[0]), Velocity.metersPerSecond((it[1] as Number).toDouble()))
              },
          metadata = metadata,
        ).takeIf { it.samples.isNotEmpty() }
      "power" ->
        PowerRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          samples =
            samples
              .filter { (it[1] as Number).toDouble() in 0.0..100_000.0 }
              .map { PowerRecord.Sample(instant(it[0]), Power.watts((it[1] as Number).toDouble())) },
          metadata = metadata,
        ).takeIf { it.samples.isNotEmpty() }
      "pedalling" ->
        CyclingPedalingCadenceRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          samples =
            samples
              .filter { (it[1] as Number).toDouble() in 0.0..10_000.0 }
              .map { CyclingPedalingCadenceRecord.Sample(instant(it[0]), (it[1] as Number).toDouble()) },
          metadata = metadata,
        ).takeIf { it.samples.isNotEmpty() }
      "stepsCadence" ->
        StepsCadenceRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          samples =
            samples
              .filter { (it[1] as Number).toDouble() in 0.0..10_000.0 }
              .map { StepsCadenceRecord.Sample(instant(it[0]), (it[1] as Number).toDouble()) },
          metadata = metadata,
        ).takeIf { it.samples.isNotEmpty() }
      "distance" ->
        DistanceRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          distance = Length.meters((map["metres"] as Number).toDouble()),
          metadata = metadata,
        )
      "elevation" ->
        ElevationGainedRecord(
          startTime = start,
          startZoneOffset = offsetAt(start),
          endTime = end,
          endZoneOffset = offsetAt(end),
          elevation = Length.meters((map["metres"] as Number).toDouble()),
          metadata = metadata,
        )
      else -> null
    }
  }

  /** The pauses `[start, end]` as pause segments, kept within the session and apart. */
  private fun pausesOf(pauses: Any?, start: Instant, end: Instant): List<ExerciseSegment> {
    var after = start
    return (pauses as List<*>?).orEmpty().mapNotNull { pause ->
      val (from, to) = (pause as List<*>).let { instant(it[0]) to instant(it[1]) }
      val first = maxOf(from, after)
      val last = minOf(to, end)
      if (!first.isBefore(last)) {
        null
      } else {
        after = last
        ExerciseSegment(first, last, ExerciseSegment.EXERCISE_SEGMENT_TYPE_PAUSE)
      }
    }
  }

  /** The route `[time, latE7, lonE7, altitudeCm?, accuracyCm?]` within the session; null without one. */
  private fun routeOf(route: Any?, start: Instant, end: Instant): ExerciseRoute? {
    val locations =
      (route as List<*>?).orEmpty().map { it as List<*> }.mapNotNull { fix ->
        val time = instant(fix[0])
        if (time.isBefore(start) || time.isAfter(end)) return@mapNotNull null
        ExerciseRoute.Location(
          time = time,
          latitude = (fix[1] as Number).toDouble() / 1e7,
          longitude = (fix[2] as Number).toDouble() / 1e7,
          altitude = (fix.getOrNull(3) as Number?)?.let { Length.meters(it.toDouble() / 100) },
          horizontalAccuracy = (fix.getOrNull(4) as Number?)?.let { Length.meters(it.toDouble() / 100) },
        )
      }
    return if (locations.isEmpty()) null else ExerciseRoute(locations)
  }

  /**
   * Another app's session as the channel carries it: its record ID, the app
   * it came from and that app's name, its times, Taygete's activity (null:
   * none of Taygete's), its title, notes and pauses, and whether a route is
   * there (`data`), asks consent (`consent`) or isn't (`none`).
   */
  fun sessionOf(record: ExerciseSessionRecord, appName: String?): Map<String, Any?> =
    mapOf(
      "id" to record.metadata.id,
      "app" to record.metadata.dataOrigin.packageName,
      "appName" to appName,
      "start" to record.startTime.toEpochMilli(),
      "end" to record.endTime.toEpochMilli(),
      "activity" to activityOf(record.exerciseType),
      "title" to record.title,
      "notes" to record.notes,
      "pauses" to
        record.segments
          .filter {
            it.segmentType == ExerciseSegment.EXERCISE_SEGMENT_TYPE_PAUSE ||
              it.segmentType == ExerciseSegment.EXERCISE_SEGMENT_TYPE_REST
          }.map { listOf(it.startTime.toEpochMilli(), it.endTime.toEpochMilli()) },
      "route" to
        when (record.exerciseRouteResult) {
          is ExerciseRouteResult.Data -> "data"
          is ExerciseRouteResult.ConsentRequired -> "consent"
          else -> "none"
        },
    )

  /** [route] as the channel carries it, in the units the app writes. */
  fun routeToChannel(route: ExerciseRoute): List<List<Any?>> =
    route.route.map {
      listOf(
        it.time.toEpochMilli(),
        Math.round(it.latitude * 1e7),
        Math.round(it.longitude * 1e7),
        it.altitude?.let { altitude -> Math.round(altitude.inMeters * 100) },
        it.horizontalAccuracy?.let { accuracy -> Math.round(accuracy.inMeters * 100) },
      )
    }

  private fun instant(value: Any?): Instant = Instant.ofEpochMilli((value as Number).toLong())

  private fun offsetAt(time: Instant): ZoneOffset = ZoneId.systemDefault().rules.getOffset(time)
}
