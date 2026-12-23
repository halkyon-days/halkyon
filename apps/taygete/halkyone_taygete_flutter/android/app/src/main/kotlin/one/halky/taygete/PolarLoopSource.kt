package one.halky.taygete

import com.polar.sdk.api.PolarBleApi
import com.polar.sdk.api.model.trainingsession.PolarTrainingSessionReference
import java.time.LocalDate
import kotlinx.coroutines.flow.toList

/** [LoopSource] on Polar's SDK, for the band [id] (ADR 0030, D37). */
class PolarLoopSource(private val api: PolarBleApi, private val id: String) : LoopSource {
  override suspend fun startSync() {
    api.sendInitializationAndStartSyncNotifications(id)
  }

  override suspend fun stopSync() {
    api.sendTerminateAndStopSyncNotifications(id)
  }

  override suspend fun summaries(from: LocalDate, to: LocalDate) = api.getDailySummaryData(id, from, to)

  override suspend fun heartRates(from: LocalDate, to: LocalDate) = api.get247HrSamples(id, from, to)

  override suspend fun sleeps(from: LocalDate, to: LocalDate) = api.getSleep(id, from, to)

  override suspend fun recharges(from: LocalDate, to: LocalDate) = api.getNightlyRecharge(id, from, to)

  override suspend fun skinTemperatures(from: LocalDate, to: LocalDate) = api.getSkinTemperature(id, from, to)

  override suspend fun delete(type: PolarBleApi.PolarStoredDataType, until: LocalDate) {
    api.deleteStoredDeviceData(id, type, until)
  }

  override suspend fun sessions() = api.getTrainingSessionReferences(id).toList()

  override suspend fun session(reference: PolarTrainingSessionReference) = api.getTrainingSession(id, reference)

  override suspend fun deleteSession(reference: PolarTrainingSessionReference) {
    api.deleteTrainingSession(id, reference)
  }
}
