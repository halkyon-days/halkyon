package one.halky.taygete

import com.polar.sdk.api.model.CheckFirmwareUpdateStatus
import com.polar.sdk.api.model.FirmwareUpdateStatus
import fi.polar.remote.representation.protobuf.Device
import fi.polar.remote.representation.protobuf.Structures
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

// The Loop's firmware (ADR 0030, D10, D40): what the relay asks Polar with,
// as the SDK reads it from the band, and an update's stages.
class LoopFirmwareTest {
  @Test
  fun `the band's file gives its version and hardware code, with Polar's UUID of it`() {
    val device =
      Device.PbDeviceInfo.newBuilder()
        .setDeviceVersion(Structures.PbVersion.newBuilder().setMajor(3).setMinor(0).setPatch(12))
        .setHardwareCode("00123456.01")
        .setModelName("Polar Loop")
        .buildPartial()
        .toByteArray()

    assertEquals(
      mapOf("uuid" to "uuid-of-A1", "version" to "3.0.12", "hardwareCode" to "00123456.01"),
      LoopFirmware.infoOf(device, "uuid-of-A1"),
    )
  }

  @Test
  fun `a check names the version offered, or none`() {
    assertEquals("3.1.2", LoopFirmware.offeredOf(CheckFirmwareUpdateStatus.CheckFwUpdateAvailable("3.1.2")))
    assertNull(LoopFirmware.offeredOf(CheckFirmwareUpdateStatus.CheckFwUpdateNotAvailable("")))
  }

  @Test
  fun `an update's stages are named for the app`() {
    assertEquals("writing", LoopFirmware.stageOf(FirmwareUpdateStatus.WritingFwUpdatePackage("50 %")))
    assertEquals("done", LoopFirmware.stageOf(FirmwareUpdateStatus.FwUpdateCompletedSuccessfully("")))
  }
}
