package one.halky.taygete

import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.CyclingPedalingCadenceRecord
import androidx.health.connect.client.records.DistanceRecord
import androidx.health.connect.client.records.ExerciseSegment
import androidx.health.connect.client.records.ExerciseSessionRecord
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.PowerRecord
import androidx.health.connect.client.records.StepsCadenceRecord
import java.io.File
import java.time.Instant
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class HealthRecordsTest {
  private val start = 1_761_634_800_000L

  private fun session(vararg extra: Pair<String, Any?>): Map<String, Any?> =
    mapOf(
      "kind" to "session",
      "id" to "w1",
      "version" to 3,
      "start" to start,
      "end" to start + 1_800_000,
      "activity" to "running",
      "title" to "Morning run",
    ) + extra

  @Test
  fun `a session carries its type, title, client ID and version`() {
    val record = HealthRecords.recordsOf(listOf(session()), withRoute = true).single() as ExerciseSessionRecord

    assertEquals(ExerciseSessionRecord.EXERCISE_TYPE_RUNNING, record.exerciseType)
    assertEquals("Morning run", record.title)
    assertEquals("w1", record.metadata.clientRecordId)
    assertEquals(3L, record.metadata.clientRecordVersion)
    assertEquals(Instant.ofEpochMilli(start), record.startTime)
  }

  @Test
  fun `pauses become pause segments, kept within the session and apart`() {
    val record =
      HealthRecords.recordsOf(
        listOf(
          session(
            "pauses" to
              listOf(
                listOf(start - 1_000, start + 60_000),
                listOf(start + 50_000, start + 120_000),
                listOf(start + 1_700_000, start + 2_000_000),
              ),
          ),
        ),
        withRoute = true,
      ).single() as ExerciseSessionRecord

    assertEquals(
      listOf(
        start to start + 60_000,
        start + 60_000 to start + 120_000,
        start + 1_700_000 to start + 1_800_000,
      ),
      record.segments.map { it.startTime.toEpochMilli() to it.endTime.toEpochMilli() },
    )
    assertTrue(record.segments.all { it.segmentType == ExerciseSegment.EXERCISE_SEGMENT_TYPE_PAUSE })
  }

  @Test
  fun `the route goes with the session only where its permission is granted`() {
    val route = listOf(listOf(start + 1_000, 525_200_000, 134_050_000, 3_400, 500))

    val with = HealthRecords.recordsOf(listOf(session("route" to route)), withRoute = true).single() as ExerciseSessionRecord
    val without = HealthRecords.recordsOf(listOf(session("route" to route)), withRoute = false).single() as ExerciseSessionRecord

    val location = with.exerciseRouteResult.let { it as androidx.health.connect.client.records.ExerciseRouteResult.Data }.exerciseRoute.route.single()
    assertEquals(52.52, location.latitude, 1e-9)
    assertEquals(13.405, location.longitude, 1e-9)
    assertEquals(34.0, location.altitude!!.inMeters, 1e-9)
    assertEquals(5.0, location.horizontalAccuracy!!.inMeters, 1e-9)
    assertTrue(without.exerciseRouteResult !is androidx.health.connect.client.records.ExerciseRouteResult.Data)
  }

  @Test
  fun `samples Health Connect would refuse are left out, and a record without any`() {
    val records =
      HealthRecords.recordsOf(
        listOf(
          mapOf(
            "kind" to "heartRate", "id" to "w1/heartRate/0", "version" to 1, "start" to start, "end" to start + 2_000,
            "samples" to listOf(listOf(start, 0), listOf(start + 1_000, 140), listOf(start + 2_000, 400)),
          ),
          mapOf(
            "kind" to "power", "id" to "w1/power/0", "version" to 1, "start" to start, "end" to start,
            "samples" to listOf(listOf(start, -5)),
          ),
        ),
        withRoute = true,
      )

    val heart = records.single() as HeartRateRecord
    assertEquals(listOf(140L), heart.samples.map { it.beatsPerMinute })
  }

  @Test
  fun `a single sample's record still ends after it starts`() {
    val record =
      HealthRecords.recordsOf(
        listOf(
          mapOf(
            "kind" to "power", "id" to "w1/power/0", "version" to 1, "start" to start, "end" to start,
            "samples" to listOf(listOf(start, 180)),
          ),
        ),
        withRoute = true,
      ).single() as PowerRecord

    assertTrue(record.endTime.isAfter(record.startTime))
    assertEquals(180.0, record.samples.single().power.inWatts, 1e-9)
  }

  @Test
  fun `totals carry their metres`() {
    val record =
      HealthRecords.recordsOf(
        listOf(mapOf("kind" to "distance", "id" to "w1/distance", "version" to 1, "start" to start, "end" to start + 60_000, "metres" to 5_120)),
        withRoute = true,
      ).single() as DistanceRecord

    assertEquals(5_120.0, record.distance.inMeters, 1e-9)
  }

  @Test
  fun `other apps' exercise types map onto Taygete's activities, or none`() {
    assertEquals("running", HealthRecords.activityOf(ExerciseSessionRecord.EXERCISE_TYPE_RUNNING_TREADMILL))
    assertEquals("cycling", HealthRecords.activityOf(ExerciseSessionRecord.EXERCISE_TYPE_BIKING))
    assertEquals("indoorCycling", HealthRecords.activityOf(ExerciseSessionRecord.EXERCISE_TYPE_BIKING_STATIONARY))
    assertEquals("indoorRowing", HealthRecords.activityOf(ExerciseSessionRecord.EXERCISE_TYPE_ROWING_MACHINE))
    assertNull(HealthRecords.activityOf(ExerciseSessionRecord.EXERCISE_TYPE_YOGA))
    for (activity in listOf("running", "walking", "hiking", "cycling", "indoorCycling", "indoorRowing")) {
      assertEquals(activity, HealthRecords.activityOf(HealthRecords.exerciseOf(activity)))
    }
  }

  @Test
  fun `a ride's pedalling and a run's steps go as cadence samples (D51)`() {
    val records =
      HealthRecords.recordsOf(
        listOf(
          mapOf(
            "kind" to "pedalling", "id" to "w1/pedalling/0", "version" to 1, "start" to start, "end" to start + 1_000,
            "samples" to listOf(listOf(start, 88), listOf(start + 1_000, -1)),
          ),
          mapOf(
            "kind" to "stepsCadence", "id" to "w1/stepsCadence/0", "version" to 1, "start" to start, "end" to start,
            "samples" to listOf(listOf(start, 172)),
          ),
        ),
        withRoute = true,
      )

    val pedalling = records[0] as CyclingPedalingCadenceRecord
    assertEquals(listOf(88.0), pedalling.samples.map { it.revolutionsPerMinute })
    assertEquals("w1/pedalling/0", pedalling.metadata.clientRecordId)
    assertEquals(listOf(172.0), (records[1] as StepsCadenceRecord).samples.map { it.rate })
  }

  @Test
  fun `records Health Connect hasn't allowed are left out`() {
    val records =
      HealthRecords.recordsOf(
        listOf(
          session(),
          mapOf(
            "kind" to "pedalling", "id" to "w1/pedalling/0", "version" to 1, "start" to start, "end" to start,
            "samples" to listOf(listOf(start, 88)),
          ),
        ),
        withRoute = true,
      ) { it !is CyclingPedalingCadenceRecord }

    assertTrue(records.single() is ExerciseSessionRecord)
  }

  @Test
  fun `the manifest declares the write permission of every kind written`() {
    val manifest = File("src/main/AndroidManifest.xml").readText()
    for ((kind, type) in HealthRecords.kinds) {
      val permission = HealthPermission.getWritePermission(type)
      assertTrue("$kind needs $permission", "android:name=\"$permission\"" in manifest)
    }
  }
}
