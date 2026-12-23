package one.halky.taygete

import java.util.UUID

/** A CSC Measurement's fields; each null where the flags leave it out. */
data class Csc(val wheelRevolutions: Long?, val wheelTime: Int?, val crankRevolutions: Int?, val crankTime: Int?)

/**
 * The Cycling Speed and Cadence Service's measurement (Bluetooth SIG's CSCS 1.0,
 * characteristic 0x2A5B), as a bike's speed and cadence sensor notifies it (ADR 0030, D49):
 * the wheel's cumulative revolutions (32 bits) and the last event's time, the crank's (16 bits)
 * and its time, in 1/1024 s.
 */
object CscMeasurement {
  val SERVICE: UUID = UUID.fromString("00001816-0000-1000-8000-00805f9b34fb")
  val CHARACTERISTIC: UUID = UUID.fromString("00002a5b-0000-1000-8000-00805f9b34fb")

  fun of(value: ByteArray): Csc? {
    if (value.isEmpty()) return null
    val flags = value[0].toInt() and 0xFF
    val wheel = flags and 0x01 != 0
    val crank = flags and 0x02 != 0
    if (value.size < 1 + (if (wheel) 6 else 0) + (if (crank) 4 else 0)) return null
    var at = 1
    var wheelRevolutions: Long? = null
    var wheelTime: Int? = null
    if (wheel) {
      wheelRevolutions = value.uint32(at)
      wheelTime = value.uint16(at + 4)
      at += 6
    }
    return Csc(wheelRevolutions, wheelTime, if (crank) value.uint16(at) else null, if (crank) value.uint16(at + 2) else null)
  }
}

/** A Cycling Power Measurement's watts and its crank's revolutions and time, where it has them. */
data class CyclingPower(val watts: Int, val crankRevolutions: Int?, val crankTime: Int?)

/**
 * The Cycling Power Service's measurement (Bluetooth SIG's CPS 1.1, characteristic 0x2A63), as a
 * power meter notifies it (D49): its flags (16 bits), the instantaneous power (signed), then the
 * pedal power balance, the accumulated torque and the wheel's revolutions where the flags say,
 * which come before the crank's revolutions and time (1/1024 s); the rest is left aside.
 */
object PowerMeasurement {
  val SERVICE: UUID = UUID.fromString("00001818-0000-1000-8000-00805f9b34fb")
  val CHARACTERISTIC: UUID = UUID.fromString("00002a63-0000-1000-8000-00805f9b34fb")

  fun of(value: ByteArray): CyclingPower? {
    if (value.size < 4) return null
    val flags = value.uint16(0)
    val watts = value.uint16(2).toShort().toInt()
    var at = 4
    if (flags and 0x01 != 0) at += 1
    if (flags and 0x04 != 0) at += 2
    if (flags and 0x10 != 0) at += 6
    if (flags and 0x20 == 0 || value.size < at + 4) return CyclingPower(watts, null, null)
    return CyclingPower(watts, value.uint16(at), value.uint16(at + 2))
  }
}

/**
 * The crank's cadence, in turns a minute, from its cumulative revolutions and last event's time
 * (16 bits each, 1/1024 s) as a sensor or a power meter sends them: one new for each new event,
 * 0 once no new revolution came for [coastMs], none otherwise. An event over 64 s after the last,
 * past what the time can span before it wraps, or one past [MAX_RPM], a count reset, starts afresh
 * from its frame.
 */
class CrankCadence(private val coastMs: Long = 3_000) {
  private var last: Pair<Int, Int>? = null
  private var lastNewAt = 0L
  private var coasting = false

  fun add(at: Long, revolutions: Int, time: Int): Int? {
    val before = last
    last = revolutions to time
    if (before == null) {
      lastNewAt = at
      return null
    }
    val turns = (revolutions - before.first) and 0xFFFF
    val ticks = (time - before.second) and 0xFFFF
    if (turns == 0 || ticks == 0) {
      if (!coasting && at - lastNewAt >= coastMs) {
        coasting = true
        return 0
      }
      return null
    }
    val since = at - lastNewAt
    lastNewAt = at
    val rpm = (turns * 60 * 1024.0 / ticks).toInt()
    if (since >= SPAN_MS || rpm > MAX_RPM) return null
    coasting = false
    return rpm
  }

  private companion object {
    /** What the 16-bit time spans in 1/1024 s before it wraps. */
    const val SPAN_MS = 65_536 * 1000L / 1024

    /** More than any rider turns: a sensor that reset its count, gone back to 0. */
    const val MAX_RPM = 250
  }
}

/**
 * The wheel's revolutions counted from the first frame on; none until they grew. A count gone
 * down is a sensor that reset it (asleep, a new battery, paired anew), counting on from 0 as a
 * rower's console does (`Counted`): its 32 bits roll over only after some 9 million km.
 */
class WheelCount {
  private var last: Long? = null
  private var total = 0L

  fun add(revolutions: Long): Long? {
    val before = last
    last = revolutions
    if (before == null) return null
    val grown = if (revolutions < before) revolutions else revolutions - before
    if (grown == 0L) return null
    total += grown
    return total
  }
}

/**
 * The wheel's speed (ADR 0030, D51), in metres a second, from its
 * revolutions, each over at least half a second since the last, by its [mm]
 * round; null for the first frame, those too soon after one, and the one its
 * count reset at (as [WheelCount] has it), when within the span unknown.
 */
class WheelSpeed(private val mm: Int) {
  private var lastRevolutions: Long? = null
  private var lastAt = 0L

  fun add(at: Long, revolutions: Long): Double? {
    val before = lastRevolutions
    if (before != null && at - lastAt < MIN_SPAN_MS) return null
    lastRevolutions = revolutions
    val span = at - lastAt
    lastAt = at
    if (before == null || span <= 0 || revolutions < before) return null
    return (revolutions - before) * mm / 1000.0 / (span / 1000.0)
  }

  private companion object {
    const val MIN_SPAN_MS = 500L
  }
}

private fun ByteArray.uint16(at: Int): Int = (this[at].toInt() and 0xFF) or ((this[at + 1].toInt() and 0xFF) shl 8)

private fun ByteArray.uint32(at: Int): Long = uint16(at).toLong() or (uint16(at + 2).toLong() shl 16)
