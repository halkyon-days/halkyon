package one.halky.taygete

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch
import java.io.Writer
import kotlin.math.roundToLong
import org.json.JSONObject

// The recording's side of the system (ADR 0030, D13, D16, D18, D19): a
// foreground service, started from the open app, that takes GPS fixes from
// Android's LocationManager (no Play services) and steps from the step
// detector and the air's pressure from the barometer (D49), reads the heart-rate strap and the rower where the person chose
// them (D26 to D28), and the Loop's heart rate where no strap gives one (D41),
// pauses by itself, and appends each sample as a line to the
// recording file, flushed every few seconds, so a recording survives the app
// and is found cut off if the process doesn't. Each line goes to the app as
// well while it listens; the app works out the totals and tells the service
// what its notification shows (a notice, as JSON, in the app's language).

/** Records a workout into its file, in the foreground. */
class RecorderService : Service(), LocationListener, SensorEventListener {
  companion object {
    private const val ACTION_START = "one.halky.taygete.recorder.START"
    private const val ACTION_PAUSE = "one.halky.taygete.recorder.PAUSE"
    private const val ACTION_RESUME = "one.halky.taygete.recorder.RESUME"
    private const val EXTRA_PATH = "path"
    private const val EXTRA_ACTIVITY = "activity"
    private const val EXTRA_AUTO_PAUSE = "autoPause"
    private const val EXTRA_NOTICE = "notice"
    private const val EXTRA_STRAP = "strap"
    private const val EXTRA_ROWER = "rower"
    private const val EXTRA_LOOP = "loop"
    private const val EXTRA_PLAN = "plan"
    private const val EXTRA_ROUTE = "route"
    private const val EXTRA_MUSIC = "music"
    private const val EXTRA_ANNOUNCE = "announce"
    private const val EXTRA_SPEED_SENSOR = "speedSensor"
    private const val EXTRA_POWER_METER = "powerMeter"
    private const val EXTRA_WHEEL_MM = "wheelMm"
    private const val CHANNEL = "recording"
    private const val NOTIFICATION_ID = 5301
    private const val FLUSH_EVERY_MS = 5_000L

    /** Hands each line written to the app; null while no app listens. */
    @Volatile var lines: ((String) -> Unit)? = null

    /** The service while it records. */
    @Volatile private var running: RecorderService? = null

    /** Whether a recording runs. */
    fun isRecording(): Boolean = running != null

    /**
     * Starts recording [activity] into the file at [path], pausing by itself
     * by [autoPause] (null: never), with the strap at [strap], the rower
     * at [rower] and the Loop [loop] (null: none), its notification as
     * [notice] says, running [plan] (JSON) and following the route in the
     * file at [route] (D45; null: none of either), playing the music the
     * file at [music] says (D47, D48; null: none), announcing each distance
     * passed in the words of [announce] (JSON, D49; null: never), with the
     * bike's speed and cadence sensor at [speedSensor] and its power meter at
     * [powerMeter] (D49; null: none), its wheel [wheelMm] round.
     */
    fun start(
      context: Context,
      path: String,
      activity: String,
      autoPause: String?,
      notice: String,
      strap: String?,
      rower: String?,
      loop: String?,
      plan: String?,
      route: String?,
      music: String?,
      announce: String?,
      speedSensor: String?,
      powerMeter: String?,
      wheelMm: Int?,
    ) {
      ContextCompat.startForegroundService(
        context,
        Intent(context, RecorderService::class.java)
          .setAction(ACTION_START)
          .putExtra(EXTRA_PATH, path)
          .putExtra(EXTRA_ACTIVITY, activity)
          .putExtra(EXTRA_AUTO_PAUSE, autoPause)
          .putExtra(EXTRA_NOTICE, notice)
          .putExtra(EXTRA_STRAP, strap)
          .putExtra(EXTRA_ROWER, rower)
          .putExtra(EXTRA_LOOP, loop)
          .putExtra(EXTRA_PLAN, plan)
          .putExtra(EXTRA_ROUTE, route)
          .putExtra(EXTRA_MUSIC, music)
          .putExtra(EXTRA_ANNOUNCE, announce)
          .putExtra(EXTRA_SPEED_SENSOR, speedSensor)
          .putExtra(EXTRA_POWER_METER, powerMeter)
          .putExtra(EXTRA_WHEEL_MM, wheelMm ?: 0),
      )
    }

    /** Pauses, or goes on, by hand. */
    fun pause() = running?.byHand(paused = true)

    fun resume() = running?.byHand(paused = false)

    /** The person tapped Lap: the plan's step ends (D42). */
    fun lap() = running?.lapNow()

    /** Ends the recording: its last line written, the file closed, the service gone. */
    fun stop() = running?.finish()

    /** Shows [notice] (JSON) in the recording's notification. */
    fun show(notice: String) = running?.present(JSONObject(notice))

    /**
     * Every line of the file so far, then each new one as it is written.
     * Called before the service has begun (the app listens as soon as it
     * asked for the start, D65), it hands nothing: the header and every line
     * after come through [lines], as [write] hands each one.
     */
    fun replay(to: (String) -> Unit) {
      running?.let { service ->
        service.writer?.flush()
        runCatching { File(service.path).forEachLine(action = to) }
      }
    }
  }

  private lateinit var path: String
  private var writer: Writer? = null
  private var autoPause: AutoPause? = null
  private var pausedByHand = false
  private var notice: JSONObject? = null
  private var wakeLock: PowerManager.WakeLock? = null
  private var strap: NotifyLink? = null
  private var rower: NotifyLink? = null

  /** The bike's sensors (D49): the wheel counted, the crank's cadence, and whether the sensor gives it. */
  private var speedSensor: NotifyLink? = null
  private var powerMeter: NotifyLink? = null
  private val wheel = WheelCount()
  private var wheelSpeed: WheelSpeed? = null
  private val crank = CrankCadence()
  private val powerCrank = CrankCadence()
  private var sensorCranks = false

  /** The Loop read for its heart rate (D41), and whether the strap sends meanwhile. */
  private var loopId: String? = null
  private var loopReading: Job? = null
  private var strapSends = false
  private val scope: CoroutineScope = MainScope()

  /** The interval plan it runs (D42), what it is measured by, its cues and words. */
  private var plan: PlanRunner? = null
  private var planSteps: List<RunStep> = emptyList()
  private var planWords: JSONObject? = null
  private var cues: Cues? = null
  private val measures = PlanMeasures()

  /**
   * Its music (D47, D48): what chooses it, the cadence measured, the player; the cadence the
   * plan's step asks for, else the person's usual one until steps say better.
   */
  private var conductor: MusicConductor? = null
  private val cadence = CadenceMeter()
  private var music: MusicPlayer? = null
  private var stepCadence: Int? = null
  private var usualCadence = 165
  private var lastMusicAt = 0L

  /** The barometer's readings, averaged every 5 s (D49). */
  private val pressure = PressureAverage()

  /** What tells each distance passed (D49), and its words. */
  private var announcer: Announcer? = null
  private var announceWords: AnnounceWords? = null

  /** The route it follows (D45) and its words. */
  private var guide: RouteGuide? = null
  private var guideWords: JSONObject? = null

  /** The rower's strokes and metres, from its first frame on (D28). */
  private val strokes = Counted()
  private val metres = Counted()
  private val handler = Handler(Looper.getMainLooper())
  private var lastFlush = 0L

  private val ticker =
    object : Runnable {
      override fun run() {
        val now = System.currentTimeMillis()
        autoPause?.tick(now)?.let { paused -> mark(paused, auto = true, at = now) }
        plan?.let { runner ->
          cue(runner.tick(now, isPaused(), measures.metres) { kind -> measures.measure(kind, now) }, now)
        }
        announcer?.tick(now, isPaused(), measures.metres)?.let { passed ->
          val bpm = measures.measure("heartRate", now)?.toInt()
          announceWords?.let { words -> cues?.announce(words.say(passed, bpm)) }
        }
        // The measured cadence moves the music every 5 s at most.
        if (now - lastMusicAt >= 5_000) followCadence(now, anew = false)
        if (now - lastFlush >= FLUSH_EVERY_MS) {
          writer?.flush()
          lastFlush = now
        }
        handler.postDelayed(this, 1_000)
      }
    }

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    when (intent?.action) {
      ACTION_START -> if (running == null) begin(intent)
      ACTION_PAUSE -> byHand(paused = true)
      ACTION_RESUME -> byHand(paused = false)
    }
    return START_NOT_STICKY
  }

  override fun onDestroy() {
    if (running === this) finish()
    super.onDestroy()
  }

  @SuppressLint("MissingPermission") // Each listener is asked for only where its permission is granted.
  private fun begin(intent: Intent) {
    path = intent.getStringExtra(EXTRA_PATH) ?: return stopSelf()
    val activity = intent.getStringExtra(EXTRA_ACTIVITY) ?: return stopSelf()
    // No GPS indoors, whatever location allows.
    val indoors = activity == "indoorRowing" || activity == "indoorCycling"
    val located = !indoors && granted(Manifest.permission.ACCESS_FINE_LOCATION)
    val counted =
      Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || granted(Manifest.permission.ACTIVITY_RECOGNITION)
    // The strap and the rower where they were chosen and connecting is
    // allowed (Android 12 on asks; before, scanning's location stands for it).
    val connects =
      Build.VERSION.SDK_INT < Build.VERSION_CODES.S || granted(Manifest.permission.BLUETOOTH_CONNECT)
    val strapAt = intent.getStringExtra(EXTRA_STRAP)?.takeIf { connects }
    val rowerAt = intent.getStringExtra(EXTRA_ROWER)?.takeIf { connects }
    val loopAt = intent.getStringExtra(EXTRA_LOOP)?.takeIf { connects }
    val speedSensorAt = intent.getStringExtra(EXTRA_SPEED_SENSOR)?.takeIf { connects }
    val powerMeterAt = intent.getStringExtra(EXTRA_POWER_METER)?.takeIf { connects }
    val autoPauseBy = intent.getStringExtra(EXTRA_AUTO_PAUSE)
    // Steps on foot whatever pauses it: they are the workout's cadence and
    // what its music follows (D48).
    val onFoot = activity == "running" || activity == "walking" || activity == "hiking"
    val stepping = (autoPauseBy == "steps" || onFoot) && counted
    notice = intent.getStringExtra(EXTRA_NOTICE)?.let(::JSONObject)
    channel(notice?.optString("channelName"))
    // In the foreground first: Android allows a few seconds for it.
    ServiceCompat.startForeground(
      this,
      NOTIFICATION_ID,
      notification(),
      types(
        located,
        // A ride indoors may have no GPS, steps or device (D66); the app
        // asked for the permission that allows this type.
        stepping || (activity == "indoorCycling" && counted),
        linked = listOf(strapAt, rowerAt, loopAt, speedSensorAt, powerMeterAt).any { it != null },
      ),
    )
    val now = System.currentTimeMillis()
    writer = File(path).apply { parentFile?.mkdirs() }.bufferedWriter()
    running = this
    // Through write, as every line: an app that listened before the service
    // began gets the header too, which it reads everything after by (D65).
    write("taygete-recording 1 $activity $now")
    val detects =
      getSystemService(SensorManager::class.java).getDefaultSensor(Sensor.TYPE_STEP_DETECTOR) != null
    autoPause =
      when (autoPauseBy) {
        // Steps where they may be counted and the phone has a step detector,
        // GPS speed where not (D19, D65).
        "steps" -> AutoPause(if (counted && detects) AutoPause.Signal.STEPS else AutoPause.Signal.FOOT_SPEED)
        "bike" -> AutoPause(AutoPause.Signal.BIKE_SPEED)
        "strokes" -> AutoPause(AutoPause.Signal.STROKES)
        else -> null
      }
    if (located) {
      getSystemService(LocationManager::class.java)
        .requestLocationUpdates(LocationManager.GPS_PROVIDER, 1_000L, 0f, this, Looper.getMainLooper())
    }
    // The air's pressure where the phone has a barometer: the elevation
    // GPS gives poorly (D49).
    if (located) {
      getSystemService(SensorManager::class.java).let { sensors ->
        sensors.getDefaultSensor(Sensor.TYPE_PRESSURE)?.let {
          sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_NORMAL)
        }
      }
    }
    if (stepping) {
      getSystemService(SensorManager::class.java).let { sensors ->
        sensors.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)?.let {
          sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_NORMAL)
        }
      }
    }
    // The ticker and the file need the processor with the screen off, as a
    // rower without GPS gives nothing else to wake it.
    wakeLock =
      getSystemService(PowerManager::class.java)
        .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Taygete:recording")
        .apply { acquire(12 * 60 * 60 * 1_000L) }
    strapAt?.let { address ->
      strap =
        NotifyLink(
          this,
          address,
          HeartRateMeasurement.SERVICE,
          HeartRateMeasurement.CHARACTERISTIC,
          handler,
          onState = { state ->
            strapSends = state == "connected"
            write("strap ${System.currentTimeMillis()} $state")
          },
          onValue = { value ->
            HeartRateMeasurement.bpmOf(value)?.let { bpm -> heart(System.currentTimeMillis(), bpm) }
          },
        ).also { it.open() }
    }
    rowerAt?.let { address ->
      rower =
        NotifyLink(
          this,
          address,
          RowerData.SERVICE,
          RowerData.CHARACTERISTIC,
          handler,
          onState = { state -> write("rower ${System.currentTimeMillis()} $state") },
          onValue = { value -> RowerData.of(value)?.let(::rowed) },
        ).also { it.open() }
    }
    speedSensorAt?.let { address ->
      // What the app works the wheel's distance out by (D49).
      intent.getIntExtra(EXTRA_WHEEL_MM, 0).takeIf { it > 0 }?.let { mm ->
        write("wheelsize $now $mm")
        // And auto-pause by it (D51), and the plan's distance where GPS falls short.
        wheelSpeed = WheelSpeed(mm)
        measures.wheelMm = mm
      }
      speedSensor =
        NotifyLink(
          this,
          address,
          CscMeasurement.SERVICE,
          CscMeasurement.CHARACTERISTIC,
          handler,
          onState = { state -> write("csc ${System.currentTimeMillis()} $state") },
          onValue = { value -> CscMeasurement.of(value)?.let(::sensed) },
        ).also { it.open() }
    }
    powerMeterAt?.let { address ->
      powerMeter =
        NotifyLink(
          this,
          address,
          PowerMeasurement.SERVICE,
          PowerMeasurement.CHARACTERISTIC,
          handler,
          onState = { state -> write("power ${System.currentTimeMillis()} $state") },
          onValue = { value -> PowerMeasurement.of(value)?.let(::powered) },
        ).also { it.open() }
    }
    loopAt?.let(::readLoop)
    intent.getStringExtra(EXTRA_PLAN)?.let { runPlan(JSONObject(it), now) }
    intent.getStringExtra(EXTRA_ROUTE)?.let { at ->
      runCatching { JSONObject(File(at).readText()) }.getOrNull()?.let { followRoute(it, now) }
    }
    intent.getStringExtra(EXTRA_MUSIC)?.let { at ->
      runCatching { JSONObject(File(at).readText()) }.getOrNull()?.let { playMusic(it, now) }
    }
    intent.getStringExtra(EXTRA_ANNOUNCE)?.let { announce(JSONObject(it), now) }
    lastFlush = now
    handler.postDelayed(ticker, 1_000)
  }

  /**
   * Runs the plan [json] holds (D42): `plan`, its content as the app keeps
   * it, written into the file; `steps`, each with its end, its target in
   * bpm rather than zones and what is said; `say`, the words for off target
   * and done; `locale`, the app's language.
   */
  private fun runPlan(json: JSONObject, now: Long) {
    json.optJSONObject("plan")?.let { write("plan $now $it") }
    val steps = json.optJSONArray("steps") ?: return
    planSteps =
      (0 until steps.length()).map { i ->
        val step = steps.getJSONObject(i)
        RunStep(
          seconds = step.optInt("seconds").takeIf { it > 0 },
          metres = step.optInt("metres").takeIf { it > 0 },
          target =
            step.optJSONObject("target")?.let {
              RunTarget(it.getString("kind"), it.getDouble("low"), it.getDouble("high"))
            },
          say = step.optString("say"),
          cadence = step.optInt("cadence").takeIf { it > 0 },
        )
      }
    planWords = json.optJSONObject("say")
    cuesIn(json.optString("locale"))
    plan = PlanRunner(planSteps, offTargetCues = json.optBoolean("offTargetCues", true)).also {
      cue(it.start(now, measures.metres), now)
    }
  }

  /**
   * Plays the music [json] says (D47, D48): `tracks`, each with its `path` and `bpm`, chosen by
   * cadence; none, a metronome at it; `cadence`, the person's usual one, until a plan's step or
   * the steps measured say another.
   */
  private fun playMusic(json: JSONObject, now: Long) {
    val tracks = json.optJSONArray("tracks")
    val beats =
      (0 until (tracks?.length() ?: 0)).mapNotNull { i ->
        val track = tracks!!.getJSONObject(i)
        BeatTrack(track.getString("path"), track.getDouble("bpm")).takeIf { File(it.path).exists() }
      }
    usualCadence = json.optInt("cadence", usualCadence)
    val chooser = MusicConductor(beats)
    conductor = chooser
    music =
      MusicPlayer(this) { chooser.ended()?.let { music?.act(it) } }.also { player ->
        chooser.cadence(stepCadence ?: usualCadence)?.let(player::act)
      }
    lastMusicAt = now
  }

  /** Announces each distance passed in the words [json] holds (D49, `recorderAnnouncementsOf`). */
  private fun announce(json: JSONObject, now: Long) {
    val words = AnnounceWords.of(json)
    announceWords = words
    cuesIn(json.optString("locale"))
    announcer = Announcer(words.every, start = now)
  }

  /** The cadence the music follows now: the step's, else the steps', else the usual one. */
  private fun followCadence(now: Long, anew: Boolean) {
    val chooser = conductor ?: return
    val spm = stepCadence ?: cadence.cadence(now) ?: usualCadence
    chooser.cadence(spm, anew)?.let { music?.act(it) }
    lastMusicAt = now
  }

  /** The cues, in the app's language [locale], made once for the plan and the route. */
  private fun cuesIn(locale: String) {
    if (cues == null) cues = Cues(this, locale.takeIf { it.isNotEmpty() })
  }

  /**
   * Follows the route [json] holds (D45): `route`, its payload as the app
   * keeps it (base64), written into the file; `points`, its latitudes and
   * longitudes in turn; `turns`, each with its point's index and what is
   * said; `lead`, how far before a turn it is told; `say`, the words off
   * the route (`off`, with `{metres}` and `{direction}`, one of the eight
   * `directions` from north on), back on it and at its end; `locale`.
   */
  private fun followRoute(json: JSONObject, now: Long) {
    json.optString("route").takeIf { it.isNotEmpty() }?.let { write("route $now $it") }
    val points = json.optJSONArray("points") ?: return
    val count = points.length() / 2
    val turns = json.optJSONArray("turns")
    guideWords = json.optJSONObject("say")
    cuesIn(json.optString("locale"))
    guide =
      RouteGuide(
        lats = DoubleArray(count) { points.getDouble(it * 2) },
        lons = DoubleArray(count) { points.getDouble(it * 2 + 1) },
        turns =
          (0 until (turns?.length() ?: 0)).map { i ->
            val turn = turns!!.getJSONObject(i)
            GuideTurn(turn.getInt("index"), turn.optString("say"))
          },
        leadMetres = json.optInt("lead", 50),
      )
    writer?.flush()
  }

  /** Writes what following the route gave and gives its cues. */
  private fun guided(events: List<GuideEvent>, at: Long) {
    val guide = guide ?: return
    val words = guideWords
    for (event in events) {
      when (event) {
        is GuideEvent.Next -> write("guide $at next ${event.index}")
        is GuideEvent.Turn -> {
          write("guide $at turn ${event.index}")
          cues?.turn(guide.say(event.index))
        }
        is GuideEvent.OffRoute -> {
          write("guide $at off ${event.metres} ${event.bearing}")
          val directions = words?.optJSONArray("directions")
          val direction = directions?.optString(((event.bearing + 22) / 45) % 8).orEmpty()
          cues?.offRoute(
            words?.optString("off").orEmpty()
              .replace("{metres}", event.metres.toString())
              .replace("{direction}", direction),
          )
        }
        GuideEvent.Rejoined -> {
          write("guide $at on")
          cues?.rejoined(words?.optString("on").orEmpty())
        }
        GuideEvent.Arrived -> {
          write("guide $at arrived")
          cues?.turn(words?.optString("arrived").orEmpty())
        }
      }
    }
  }

  private fun lapNow() {
    val runner = plan ?: return
    cue(runner.lap(measures.metres), System.currentTimeMillis())
  }

  /** Writes what the plan did and gives its cues. */
  private fun cue(events: List<PlanEvent>, at: Long) {
    for (event in events) {
      when (event) {
        is PlanEvent.Started -> {
          write("step $at ${event.index}")
          cues?.change(planSteps[event.index].say)
          stepCadence = planSteps[event.index].cadence
          followCadence(at, anew = true)
        }
        is PlanEvent.Countdown -> cues?.countdown()
        is PlanEvent.OffTarget ->
          cues?.offTarget(planWords?.optString(if (event.harder) "harder" else "easier").orEmpty())
        PlanEvent.Done -> {
          stepCadence = null
          write("step $at done")
          cues?.change(planWords?.optString("done").orEmpty())
        }
      }
    }
    if (events.any { it is PlanEvent.Started || it == PlanEvent.Done }) writer?.flush()
  }

  private fun isPaused(): Boolean = pausedByHand || autoPause?.paused == true

  /** A heart rate, written and measured. */
  private fun heart(at: Long, bpm: Int) {
    write("h $at $bpm")
    measures.heart(at, bpm)
  }

  /**
   * Reads the Loop [id]'s heart rate through Polar's SDK, held for the
   * recording so that the band stays connected with the app gone (D41); a
   * rate is kept only while no strap sends.
   */
  private fun readLoop(id: String) {
    val api = PolarSdk.hold(this, this)
    PolarSdk.reads(id, now = true)
    loopId = id
    loopReading =
      scope.launch {
        if (PolarSdk.connectedName(id) == null) {
          runCatching { api.connectToDevice(id) }
        }
        LoopHeart(
          stream = { api.startHrStreaming(id) },
          onState = { state -> write("loop ${System.currentTimeMillis()} $state") },
          onBpm = { bpm -> if (!strapSends) heart(System.currentTimeMillis(), bpm) },
        ).run()
      }
  }

  /**
   * The foreground service's types: location with GPS, health with the step
   * detector or on a ride indoors, connectedDevice with the strap or the rower
   * (Android 14 on asks).
   */
  private fun types(located: Boolean, stepping: Boolean, linked: Boolean): Int {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return 0
    var types = 0
    if (located) types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
    if (linked) types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
    if (stepping && Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
      types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH
    }
    return types
  }

  /**
   * A frame of the rower's (D28): its totals counted from its first frame
   * (a console reset to zero mid-row counting on from there), a line of what
   * it carries, a new stroke for auto-pause, and its heart rate where no
   * strap gives one. A frame of a reading split in two keeps the totals the
   * other half brought.
   */
  private fun rowed(data: RowerData) {
    val at = System.currentTimeMillis()
    data.strokes?.let { raw ->
      val stroked = strokes.add(raw)
      if (stroked && !pausedByHand) {
        autoPause?.stroke(at)?.let { paused -> mark(paused, auto = true, at = at) }
      }
    }
    data.metres?.let { metres.add(it) }
    fun field(value: Any?) = value?.toString() ?: "-"
    write("r $at ${field(data.strokeRate)} ${field(strokes.total)} ${field(metres.total)} ${field(data.watts)}")
    if (strap == null && loopId == null) data.bpm?.let { heart(at, it) }
    measures.rowed(at, metres.total, data.strokeRate, data.watts)
  }

  /**
   * A frame of the speed and cadence sensor's (D49): the wheel's revolutions since its first,
   * as they grow, and the crank's cadence as each new turn says it.
   */
  private fun sensed(csc: Csc) {
    val at = System.currentTimeMillis()
    csc.wheelRevolutions?.let { revolutions ->
      wheel.add(revolutions)?.let {
        write("w $at $it")
        measures.wheeled(at, it)
      }
      // Auto-pause by the wheel while it sends (D51).
      wheelSpeed?.add(at, revolutions)?.let { metresPerSecond ->
        autoPause?.wheel(at, metresPerSecond)?.let { paused -> mark(paused, auto = true, at = at) }
      }
    }
    if (csc.crankRevolutions != null && csc.crankTime != null) {
      sensorCranks = true
      crank.add(at, csc.crankRevolutions, csc.crankTime)?.let { write("c $at $it") }
    }
  }

  /** A frame of the power meter's (D49): its watts, and its crank's cadence where no sensor gives one. */
  private fun powered(power: CyclingPower) {
    val at = System.currentTimeMillis()
    write("pw $at ${power.watts.coerceAtLeast(0)}")
    if (!sensorCranks && power.crankRevolutions != null && power.crankTime != null) {
      powerCrank.add(at, power.crankRevolutions, power.crankTime)?.let { write("c $at $it") }
    }
    measures.powered(at, power.watts)
  }

  /** A console's running total, counted from the first reading. */
  private class Counted {
    private var last: Int? = null

    /** Null before the first reading. */
    var total: Int? = null
      private set

    /** Takes [raw] in; true where the total grew. */
    fun add(raw: Int): Boolean {
      val before = last
      last = raw
      if (before == null) {
        total = 0
        return false
      }
      val grown = if (raw < before) raw else raw - before
      total = (total ?: 0) + grown
      return grown > 0
    }
  }

  override fun onLocationChanged(location: Location) {
    val at = wallTime(location.elapsedRealtimeNanos)
    val altitude = if (location.hasAltitude()) (location.altitude * 100).roundToLong().toString() else "-"
    val accuracy = if (location.hasAccuracy()) (location.accuracy * 100).roundToLong() else 99_999L
    write(
      "p $at ${(location.latitude * 1e7).roundToLong()} ${(location.longitude * 1e7).roundToLong()} " +
        "$accuracy $altitude",
    )
    measures.fix(at, location.latitude, location.longitude, accuracy)
    if (!isPaused()) guide?.let { guided(it.fix(at, location.latitude, location.longitude, accuracy), at) }
    if (location.hasSpeed() && !pausedByHand) {
      autoPause?.speed(at, location.speed.toDouble())?.let { paused -> mark(paused, auto = true, at = at) }
    }
  }

  override fun onSensorChanged(event: SensorEvent) {
    if (event.sensor.type == Sensor.TYPE_PRESSURE) {
      val at = wallTime(event.timestamp)
      pressure.add(at, event.values[0])?.let { decipascals -> write("b $at $decipascals") }
      return
    }
    if (event.sensor.type != Sensor.TYPE_STEP_DETECTOR) return
    val at = wallTime(event.timestamp)
    write("s $at")
    cadence.step(at)
    autoPause?.step(at)?.let { paused -> mark(paused, auto = true, at = at) }
  }

  override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

  /** Paused, or gone on, by hand. */
  private fun byHand(paused: Boolean) {
    if (running !== this) return
    val pausedNow = pausedByHand || autoPause?.paused == true
    if (paused == pausedNow) return
    val now = System.currentTimeMillis()
    pausedByHand = paused
    autoPause?.byHand(paused, now)
    // The music waits for the person, not for a light's red (auto-pause).
    if (paused) music?.pause() else music?.resume()
    mark(paused, auto = false, at = now)
  }

  /** Writes a pause or its end, and shows it at once, the app there or not. */
  private fun mark(paused: Boolean, auto: Boolean, at: Long) {
    measures.pause(paused)
    cadence.clear()
    write("${if (paused) "pause" else "resume"} $at ${if (auto) "auto" else "manual"}")
    writer?.flush()
    repost()
  }

  private fun write(line: String) {
    val writer = writer ?: return
    writer.append(line).append('\n')
    lines?.invoke(line)
  }

  /** Ends the recording, once. */
  private fun finish() {
    if (running !== this) return
    running = null
    handler.removeCallbacks(ticker)
    getSystemService(LocationManager::class.java).removeUpdates(this)
    getSystemService(SensorManager::class.java).unregisterListener(this)
    strap?.close()
    strap = null
    rower?.close()
    rower = null
    speedSensor?.close()
    speedSensor = null
    powerMeter?.close()
    powerMeter = null
    loopReading?.cancel()
    loopReading = null
    plan = null
    guide = null
    announcer = null
    cues?.close()
    cues = null
    music?.close()
    music = null
    conductor = null
    loopId?.let { PolarSdk.reads(it, now = false) }
    if (loopId != null) PolarSdk.release(this)
    loopId = null
    write("end ${System.currentTimeMillis()}")
    writer?.close()
    writer = null
    wakeLock?.takeIf { it.isHeld }?.release()
    ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
    stopSelf()
  }

  private fun present(json: JSONObject) {
    notice = json
    repost()
  }

  private fun repost() {
    NotificationManagerCompat.from(this).let {
      if (it.areNotificationsEnabled()) {
        try {
          it.notify(NOTIFICATION_ID, notification())
        } catch (_: SecurityException) {
          // Notifications not allowed: the recording runs on, unseen (D19).
        }
      }
    }
  }

  private fun notification(): android.app.Notification {
    val notice = notice
    val paused = pausedByHand || autoPause?.paused == true
    val builder =
      NotificationCompat.Builder(this, CHANNEL)
        .setSmallIcon(R.drawable.ic_stat_recording)
        .setContentTitle(notice?.optString("title") ?: "Taygete")
        .setOngoing(true)
        .setSilent(true)
        .setOnlyAlertOnce(true)
        .setCategory(NotificationCompat.CATEGORY_WORKOUT)
        .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
        .setContentIntent(openApp())
    notice?.optString("text")?.let(builder::setContentText)
    // The moving time counts on by itself while it moves, the app there or not.
    if (!paused && notice != null && notice.has("movingMs")) {
      builder
        .setUsesChronometer(true)
        .setWhen(notice.getLong("shownAt") - notice.getLong("movingMs"))
        .setShowWhen(true)
    } else {
      builder.setShowWhen(false)
    }
    if (paused) {
      builder.addAction(0, notice?.optString("resume") ?: "Resume", button(ACTION_RESUME))
    } else {
      builder.addAction(0, notice?.optString("pause") ?: "Pause", button(ACTION_PAUSE))
    }
    return builder.build()
  }

  private fun button(action: String): PendingIntent =
    PendingIntent.getService(
      this,
      action.hashCode(),
      Intent(this, RecorderService::class.java).setAction(action),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

  private fun openApp(): PendingIntent? =
    packageManager.getLaunchIntentForPackage(packageName)?.let {
      // Onto the recording's screen, not wherever the app was (D21).
      it.putExtra(RecordingOpenings.EXTRA_OPEN_RECORDING, true)
      PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

  /** The recording's channel, silent, named in the app's language. */
  private fun channel(name: String?) {
    getSystemService(NotificationManager::class.java)
      .createNotificationChannel(
        NotificationChannel(CHANNEL, name ?: "Recording", NotificationManager.IMPORTANCE_LOW)
          .apply { setShowBadge(false) },
      )
  }

  private fun granted(permission: String): Boolean =
    ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED

  /** The wall-clock time, in UTC milliseconds, of an instant on the elapsed-realtime clock. */
  private fun wallTime(elapsedNanos: Long): Long =
    System.currentTimeMillis() - (SystemClock.elapsedRealtimeNanos() - elapsedNanos) / 1_000_000
}
