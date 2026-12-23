package one.halky.taygete

import com.polar.sdk.api.model.CheckFirmwareUpdateStatus
import com.polar.sdk.api.model.FirmwareUpdateStatus
import fi.polar.remote.representation.protobuf.Device

/**
 * The Loop's firmware for the app (ADR 0030, D10, D40): what Polar's
 * firmware service is asked with, as the SDK reads it from the band's
 * `/DEVICE.BPB`, and how an update goes, as plain values.
 */
object LoopFirmware {
  /** The band's file holding its firmware's version and hardware code. */
  const val DEVICE_FILE = "/DEVICE.BPB"

  /** [device] (the band's `/DEVICE.BPB`) with Polar's [uuid] of the band, as the relay asks with them. */
  fun infoOf(device: ByteArray, uuid: String): Map<String, Any?> {
    val info = Device.PbDeviceInfo.parseFrom(device)
    val version = info.deviceVersion
    return mapOf(
      "uuid" to uuid,
      "version" to "${version.major}.${version.minor}.${version.patch}",
      "hardwareCode" to info.hardwareCode,
    )
  }

  /** The version Polar offers; null where it offers none. Throws where the check failed. */
  fun offeredOf(status: CheckFirmwareUpdateStatus): String? =
    when (status) {
      is CheckFirmwareUpdateStatus.CheckFwUpdateAvailable -> status.version
      is CheckFirmwareUpdateStatus.CheckFwUpdateNotAvailable -> null
      is CheckFirmwareUpdateStatus.CheckFwUpdateFailed -> throw IllegalStateException(status.details)
    }

  /** How far an update is, as the app shows it: `fetching`, `preparing`, `writing`, `finalizing`, `done`, `none`, or `failed`. */
  fun stageOf(status: FirmwareUpdateStatus): String =
    when (status) {
      is FirmwareUpdateStatus.FetchingFwUpdatePackage -> "fetching"
      is FirmwareUpdateStatus.PreparingDeviceForFwUpdate -> "preparing"
      is FirmwareUpdateStatus.WritingFwUpdatePackage -> "writing"
      is FirmwareUpdateStatus.FinalizingFwUpdate -> "finalizing"
      is FirmwareUpdateStatus.FwUpdateCompletedSuccessfully -> "done"
      is FirmwareUpdateStatus.FwUpdateNotAvailable -> "none"
      is FirmwareUpdateStatus.FwUpdateFailed -> "failed"
    }
}
