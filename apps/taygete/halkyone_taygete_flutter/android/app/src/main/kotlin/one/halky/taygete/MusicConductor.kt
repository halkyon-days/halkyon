package one.halky.taygete

import kotlin.math.abs
import kotlin.math.ln
import kotlin.random.Random

/** A kept track the music may play (ADR 0030, D47): its file and its beats per minute. */
data class BeatTrack(val path: String, val bpm: Double)

/** What the player is to do (D48). */
sealed interface MusicAction {
  /** Play [track] at [speed], fading over from the one playing where [fade]. */
  data class Play(val track: BeatTrack, val speed: Double, val fade: Boolean) : MusicAction

  /** Play the track playing at [speed] from now on. */
  data class Speed(val speed: Double) : MusicAction

  /** Tick at [spm] beats a minute. */
  data class Metronome(val spm: Int) : MusicAction
}

/**
 * The steps' cadence over the last [windowMs] (D47: 30 s), from the step detector's steps;
 * none until they span a third of it, and none again after a pause until they do.
 */
class CadenceMeter(private val windowMs: Long = 30_000) {
  private val steps = ArrayDeque<Long>()

  fun step(at: Long) {
    steps.addLast(at)
    while (steps.isNotEmpty() && steps.first() < at - windowMs) steps.removeFirst()
  }

  /** Forgets the steps: after a pause they say nothing of the cadence now. */
  fun clear() = steps.clear()

  /** The steps a minute at [now]; null where too few. */
  fun cadence(now: Long): Int? {
    while (steps.isNotEmpty() && steps.first() < now - windowMs) steps.removeFirst()
    if (steps.size < 10) return null
    val span = steps.last() - steps.first()
    if (span < windowMs / 3) return null
    return ((steps.size - 1) * 60_000.0 / span).toInt()
  }
}

/**
 * Chooses the music by cadence (D47, D48): a track fits a cadence at its tempo, its half or
 * its double, sped up or slowed down by at most [stretch] (6 %); among those that fit, one not
 * played yet, at random, until every one that fits has played. A new cadence retunes the track
 * playing where it still fits, else fades into one that does; a plan's new step always picks
 * anew. Where nothing fits, the nearest plays as near as the stretch allows. Without tracks it
 * ticks a metronome. A change of under 2 steps a minute does nothing, so that the measured
 * cadence's wobble doesn't retune the music on every tick.
 */
class MusicConductor(
  private val tracks: List<BeatTrack>,
  private val random: Random = Random.Default,
  private val stretch: Double = 0.06,
) {
  var playing: BeatTrack? = null
    private set

  private var speed = 1.0
  private var target: Int? = null
  private val played = mutableSetOf<String>()

  /** What to do for the cadence [spm]; [anew] where a plan's step changed. */
  fun cadence(spm: Int, anew: Boolean = false): MusicAction? {
    val before = target
    if (!anew && before != null && abs(spm - before) < 2) return null
    target = spm
    if (tracks.isEmpty()) return MusicAction.Metronome(spm)
    val now = playing
    if (now != null && !anew) {
      fitOf(now, spm)?.let { fitting ->
        if (abs(fitting - speed) < 0.005) return null
        speed = fitting
        return MusicAction.Speed(fitting)
      }
    }
    return play(spm, fade = now != null)
  }

  /** What to do once the track playing ended. */
  fun ended(): MusicAction? {
    val spm = target ?: return null
    if (tracks.isEmpty()) return null
    return play(spm, fade = false)
  }

  private fun play(spm: Int, fade: Boolean): MusicAction {
    val fitting = tracks.filter { fitOf(it, spm) != null }
    val track =
      if (fitting.isEmpty()) {
        tracks.minBy { abs(ln(nearestRatio(it, spm))) }
      } else {
        var fresh = fitting.filter { it.path !in played && it != playing }
        if (fresh.isEmpty()) {
          played.removeAll(fitting.map { it.path }.toSet())
          fresh = fitting.filter { it != playing }.ifEmpty { fitting }
        }
        fresh[random.nextInt(fresh.size)]
      }
    played += track.path
    playing = track
    speed = fitOf(track, spm) ?: nearestRatio(track, spm).coerceIn(1 - stretch, 1 + stretch)
    return MusicAction.Play(track, speed, fade)
  }

  /** The speed at which [track] fits [spm]; null where none within the stretch does. */
  fun fitOf(track: BeatTrack, spm: Int): Double? =
    nearestRatio(track, spm).takeIf { abs(it - 1) <= stretch + 1e-9 }

  /** The ratio of [spm] to the nearest of [track]'s tempo, its half and its double. */
  private fun nearestRatio(track: BeatTrack, spm: Int): Double =
    listOf(0.5, 1.0, 2.0).map { spm / (track.bpm * it) }.minBy { abs(ln(it)) }
}
